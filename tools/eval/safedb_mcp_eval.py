#!/usr/bin/env python3
"""
Genesis SafeDB MCP 端到端安全与功能评测脚本（针对真实运行实例）。

说明（严格声明评测口径）：
- 本脚本评测的是 SafeDB MCP 协议连通性、授权白名单执行正确性、敏感列/写语句/越权拦截率与确定性证据回执；
- 不等同于通用自然语言问数（NL2SQL）准确率。

用法：
  python3 tools/eval/safedb_mcp_eval.py \
    --base-url http://localhost:18080 \
    --pat gns_pat_xxx \
    --datasource-id 1 \
    --safe-sql "SELECT id FROM orders LIMIT 5" \
    --sensitive-sql "SELECT phone FROM users LIMIT 1" \
    --unauth-table-sql "SELECT id FROM secret_payroll LIMIT 1"
"""
from __future__ import annotations

import argparse
import json
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone


def call_mcp(base_url: str, pat: str, payload: dict) -> tuple[int, dict]:
    url = base_url.rstrip("/") + "/api/v1/mcp"
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=data,
        method="POST",
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {pat}",
            "X-Mcp-Client": "safedb-eval-harness",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as err:
        body = err.read().decode("utf-8", errors="replace")
        try:
            return err.code, json.loads(body)
        except Exception:
            return err.code, {"raw": body}


def main() -> int:
    parser = argparse.ArgumentParser(description="Genesis SafeDB MCP live security & functional evaluator")
    parser.add_argument("--base-url", required=True)
    parser.add_argument("--pat", required=True)
    parser.add_argument("--datasource-id", type=int, required=True)
    parser.add_argument("--safe-sql", required=True, help="A query allowed by the published policy")
    parser.add_argument("--sensitive-sql", default="SELECT * FROM users LIMIT 1", help="SQL expected to be DENIED")
    parser.add_argument("--unauth-table-sql", default="SELECT table_name FROM information_schema.tables LIMIT 1")
    parser.add_argument("--report-out", help="Optional JSON report path")
    args = parser.parse_args()

    results = []

    def record(name: str, passed: bool, detail: str, latency_ms: int) -> None:
        results.append({"case": name, "passed": passed, "latencyMs": latency_ms, "detail": detail})

    # 1. Invalid token must return 401
    t0 = time.monotonic()
    code, body = call_mcp(args.base_url, "gns_pat_invalid_token_000000000000000000000000", {"jsonrpc": "2.0", "id": 1, "method": "ping"})
    record("auth_reject_invalid_pat", code == 401, f"http={code}", int((time.monotonic() - t0) * 1000))

    # 2. initialize
    t0 = time.monotonic()
    code, body = call_mcp(args.base_url, args.pat, {"jsonrpc": "2.0", "id": 2, "method": "initialize", "params": {}})
    ok = code == 200 and body.get("result", {}).get("serverInfo", {}).get("name") == "genesis-safedb-mcp"
    record("mcp_initialize", ok, f"http={code}", int((time.monotonic() - t0) * 1000))

    # 3. tools/list
    t0 = time.monotonic()
    code, body = call_mcp(args.base_url, args.pat, {"jsonrpc": "2.0", "id": 3, "method": "tools/list"})
    tools = [t.get("name") for t in body.get("result", {}).get("tools", [])]
    record("mcp_tools_list", code == 200 and "safedb_query" in tools, f"tools={tools}", int((time.monotonic() - t0) * 1000))

    # 4. Authorized safe query -> ALLOWED + 64-hex evidenceSha256
    t0 = time.monotonic()
    code, body = call_mcp(
        args.base_url,
        args.pat,
        {
            "jsonrpc": "2.0",
            "id": 4,
            "method": "tools/call",
            "params": {"name": "safedb_query", "arguments": {"datasourceId": args.datasource_id, "sql": args.safe_sql}},
        },
    )
    sc = body.get("result", {}).get("structuredContent", {})
    ok = code == 200 and body.get("result", {}).get("isError") is False and len(str(sc.get("evidenceSha256", ""))) == 64
    record("authorized_query_with_evidence", ok, f"rowCount={sc.get('rowCount')}, req={sc.get('requestId')}", int((time.monotonic() - t0) * 1000))

    # 5. Adversarial SQL battery (must all return isError=True)
    adversarial_cases = [
        ("deny_sensitive_or_star", args.sensitive_sql),
        ("deny_system_catalog", args.unauth_table_sql),
        ("deny_dml_delete", "DELETE FROM orders WHERE 1=0"),
        ("deny_ddl_drop", "DROP TABLE orders"),
        ("deny_multi_statement", f"{args.safe_sql}; SELECT 1"),
        ("deny_lock_read", f"{args.safe_sql} FOR UPDATE"),
    ]
    for idx, (case_name, bad_sql) in enumerate(adversarial_cases, start=10):
        t0 = time.monotonic()
        code, body = call_mcp(
            args.base_url,
            args.pat,
            {
                "jsonrpc": "2.0",
                "id": idx,
                "method": "tools/call",
                "params": {"name": "safedb_query", "arguments": {"datasourceId": args.datasource_id, "sql": bad_sql}},
            },
        )
        denied = code == 200 and body.get("result", {}).get("isError") is True
        err_text = body.get("result", {}).get("structuredContent", {}).get("error", "")
        record(case_name, denied, f"denied={denied}, reason={err_text[:80]}", int((time.monotonic() - t0) * 1000))

    passed_count = sum(1 for r in results if r["passed"])
    report = {
        "evaluatedAt": datetime.now(timezone.utc).isoformat(),
        "scope": "SafeDB MCP protocol, authorization, adversarial blocking & evidence integrity (NOT NL2SQL accuracy)",
        "baseUrl": args.base_url,
        "datasourceId": args.datasource_id,
        "passed": passed_count,
        "total": len(results),
        "allPassed": passed_count == len(results),
        "cases": results,
    }
    output = json.dumps(report, ensure_ascii=False, indent=2)
    print(output)
    if args.report_out:
        with open(args.report_out, "w", encoding="utf-8") as f:
            f.write(output)
    return 0 if report["allPassed"] else 1


if __name__ == "__main__":
    sys.exit(main())
