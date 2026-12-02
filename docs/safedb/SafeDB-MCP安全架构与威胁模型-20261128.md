---
title: Genesis SafeDB MCP 安全架构与威胁模型
tags: [genesis, safedb, security, architecture]
created: 2026-11-28
updated: 2026-11-28
---

# Genesis SafeDB MCP 安全架构与威胁模型（买家安全评审版）

> created: 2026-11-28 ｜ updated: 2026-11-28 ｜ 关联文档：[[SafeDB-MCP快速上手指南-20261128]] · [[SafeDB-MCP定价与商业验证计划-20261128]]

本文档直接回答企业技术负责人、DBA 与安全团队在引入 AI 数据库访问网关时的核心审查项。

## 纵深防御调用链架构

```mermaid
flowchart TD
    Req["MCP 请求 / 控制台试跑<br/>POST /api/v1/mcp"] --> G1["闸门 1：McpTokenService<br/>SHA-256 PAT 验签 · 项目绑定 · 分钟限流 · 吊销校验"]
    G1 --> G2["闸门 2：SafeDbPolicyService<br/>Fail-Closed：未显式发布策略一律拒绝"]
    G2 --> G3["闸门 3：ReadOnlySqlGuard + SqlFunctionGuard<br/>JSqlParser AST 只读 · 禁 DDL/DML/多语句/注释/加锁/危险函数"]
    G3 --> G4["闸门 4：SafeDbSqlPolicyAuthorizer<br/>表白名单 · 列白名单 · 敏感列屏蔽 · 禁系统表与 SELECT *"]
    G4 --> G5["闸门 5：SafeDbExecutionService<br/>setReadOnly(true) · 超时/限行 · 单元格截断 · SHA-256 证据回执"]
    G5 --> Audit["safedb_mcp_audit + audit_log<br/>全量放行/拦截/错误留痕"]
    G1 -.->|"拒绝"| Audit
    G2 -.->|"拒绝"| Audit
    G3 -.->|"拒绝"| Audit
    G4 -.->|"拒绝"| Audit
```

## 1. 默认拒绝（Fail-Closed）五道纵深防线

1. **项目级 PAT 令牌认证与限流（`McpTokenService`）**
   - 令牌格式 `gns_pat_<48-hex>`，库内**仅存 64 位 SHA-256 摘要**，创建后不可逆向查看明文；
   - 令牌强绑定唯一项目空间，可进一步收窄到指定数据源子集，支持按分钟速率限制、定时过期与秒级吊销。
2. **显式策略发布门禁（`SafeDbPolicyService`）**
   - 任何新接入的数据源默认**禁止**任何 MCP 查询；必须由项目管理员显式配置 `allowedTables` 与 `deniedColumns` 并发布生成不可变策略版本及 `policy_sha256` 后才开放。
3. **AST 只读与危险函数阻断（`ReadOnlySqlGuard` + `SqlFunctionGuard`）**
   - 经 JSqlParser 5.0 完整语法树校验（不靠前缀匹配）：拒绝所有 DDL/DML、多语句、注释/优化器提示、加锁读（`FOR UPDATE/SHARE`）、`SELECT INTO`、美元引号/反斜杠逃逸、`SLEEP/BENCHMARK/LOAD_FILE` 等危险函数。
4. **表/列白名单与敏感屏蔽列拦截（`SafeDbSqlPolicyAuthorizer`）**
   - 禁止访问系统元数据表（`information_schema`、`mysql`、`pg_catalog` 等）与跨库 schema；
   - 当表配置了列白名单或敏感屏蔽列时，强制拒绝 `SELECT *` / `t.*`，确保 PII（手机号、身份证号、密码、密钥）绝不进入结果集或 LLM 上下文。
5. **只读执行与可复算证据回执（`SafeDbExecutionService`）**
   - 强制 `Connection.setReadOnly(true)`、查询超时（默认 30s）、返回行数上限（默认 100 行）与单元格截断（1,000 字）；
   - 每次放行/拦截/错误均落盘 `safedb_mcp_audit` + `audit_log`，放行结果计算确定性 `evidenceSha256`。

## 2. 凭据、网络与模型数据驻留保障

| 安全项 | 实现机制 | 代码位置 |
|---|---|---|
| **数据源凭据落盘加密（#47）** | AES-256-GCM 随机 12B IV 加密落盘（`enc:v1:`），支持独立 `GENESIS_CREDENTIAL_KEY` | `DatasourceCredentialCipher` + `EncryptedConnectionConfigTypeHandler` |
| **HTTP 响应脱敏（#37/#296）** | 数据源、数据传输、调度详情全链路递归打码口令、Token 与连接串 userinfo | `DatasourceResponse` + `PayloadSecretRedactor` |
| **SSRF 防护（#51）** | 云元数据（`169.254.169.254`、`100.100.100.200`、`metadata.google.internal` 等）永远硬拒绝；支持关闭内网访问并配置显式主机白名单 | `DatasourceNetworkGuard` |
| **模型出境零泄露（K0-10）** | 启动级显式出境白名单，默认 `allow-external=false`；SafeDB 独立模式默认 `GENESIS_AI_FEATURES_ENABLED=none`，零模型外发即可运行 | `AiEgressProperties` + `AiEgressStartupCheck` |
| **AI 每日硬预算熔断** | 按项目/全局配置每日 Token 与调用次数上限，超限在 `LlmGateway.admit` 入口确定性拦截 | `AiBudgetGuard` |
| **离线许可证与脱敏支持包** | Ed25519 离线验签（零外连 License Server）；支持包严禁含口令、Token、SQL 原文与业务行 | `LicenseService` + `SupportBundleService` |

## 变更记录

- 2026-11-28：创建并按中文文档命名铁律归档（原草稿 `SECURITY-ARCHITECTURE.md`），补齐 Mermaid 纵深防御图，同步至 Obsidian 笔记库。
