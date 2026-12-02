# Genesis SafeDB MCP (`v0.2.0`)

**纯内网、默认拒绝（Fail-Closed）、带确定性 SHA-256 证据回执的受控只读数据库 MCP 安全网关。**

把公司业务库（MySQL 8 / PostgreSQL 16 / StarRocks）安全接给 **Claude Code / Cursor / Windsurf / Dify** 或内部 AI Agent——**拒绝裸连只读账号拖走工资表、吐出手机号、误发 `DROP / DELETE` 删表**，无需部署 Hadoop、Hive 或 DolphinScheduler，5 分钟 Docker 自托管上线。

---

## 为什么「只读数据库账号」挡不住 AI 泄密？

1. **只读账号照样全库扫表**：普通 `SELECT` 账号能直接查 `payroll_secret`（工资表）或 `SELECT phone, id_card FROM customers` 原样喂给大模型；
2. **无法在语法层防写与防注入**：多语句、注释绕过、锁读（`FOR UPDATE`）、慢查询拖垮主库；
3. **没有不可篡改的查询留痕**：谁、用哪个 AI 客户端、在几点查了什么 SQL、返回了什么结果，事后无账可查。

### SafeDB 五道纵深安全防线（实网对抗 10/10 PASS）

```mermaid
flowchart LR
    A["AI 客户端<br/>Claude Code / Cursor / Dify"] -->|"Bearer gns_pat_...<br/>POST /api/v1/mcp"| B["Genesis SafeDB MCP 网关<br/>(Nginx + Spring Boot)"]
    B --> C["五道防线<br/>G1 PAT限流 → G2 白名单Fail-Closed → G3 AST只读<br/>→ G4 表/列敏感屏蔽 → G5 只读事务 + SHA-256回执"]
    C -->|"setReadOnly(true)<br/>凭据 AES-256-GCM 密文落盘"| D["企业业务库<br/>MySQL 8 / PostgreSQL 16 / StarRocks"]
    C -->|"毫秒级拦截/放行全量审计"| E["safedb_mcp_audit<br/>实时审计流与证据导出"]
```

### 实机攻防截图（隔离合成演练库）

- **偷查未授权工资保密表 → 第 4 道表/列策略闸门 2 ms 红牌拦死（0 字节返回）**：
  ![SafeDB 拦截工资保密表](./assets/safedb-payroll-block.png)
- **合法已支付订单聚合 → G1–G5 五道防线全绿放行 + 64 位 SHA-256 证据回执**：
  ![SafeDB 合法聚合放行](./assets/safedb-legal-pass.png)

---

## 3 条命令 5 分钟盲装上线（国内免代理双架构直拉）

默认拉取阿里云 ACR 华东1 **公开双架构预构建镜像**（`linux/amd64` + `linux/arm64`，免登录、免代理）：

```bash
git clone https://github.com/sparkaochong/genesis-safedb.git
cd genesis-safedb/deploy/safedb
./init-env.sh

# 方式 A：默认 4 容器（连接你自己的 MySQL / PostgreSQL / StarRocks）
docker compose -f docker-compose.safedb.yml up -d

# 方式 B：叠加 MySQL 8 + PostgreSQL 16 双隔离演练库（内置纯只读账号 demo_ro，零风险 5 分钟跑通全套拦截）
docker compose -f docker-compose.safedb.yml \
  -f docker-compose.safedb.demo.yml \
  -f docker-compose.safedb.demo-pg.yml up -d
```

- 启动约 30–60 秒后打开浏览器访问：`http://<你的服务器IP或localhost>:18080`
- 内网需要 HTTPS？一键执行 `./enable-selfsigned-https.sh <内网IP或域名>`
- 详细 4 步接入 Claude Code / Cursor 教程与威胁模型见：
  - [SafeDB-MCP 快速上手指南](./docs/safedb/SafeDB-MCP快速上手指南-20261128.md)
  - [SafeDB-MCP 安全架构与威胁模型](./docs/safedb/SafeDB-MCP安全架构与威胁模型-20261128.md)
  - 自动化 10/10 对抗评测脚本：[tools/eval/safedb_mcp_eval.py](./tools/eval/safedb_mcp_eval.py)

### Claude Code / Cursor 一键接入示例（`.mcp.json`）

```json
{
  "mcpServers": {
    "genesis-safedb": {
      "type": "http",
      "url": "http://localhost:18080/api/v1/mcp",
      "headers": {
        "Authorization": "Bearer gns_pat_YOUR_TOKEN",
        "X-Mcp-Client": "claude-code"
      }
    }
  }
}
```

---

## 社区开源版 vs 商业版边界

| 能力 | SafeDB 社区版（永久免费） | SafeDB Pro / 企业版 | Genesis 灵枢 AI Studio |
|---|---|---|---|
| 许可协议 | Apache-2.0 | 商业离线许可证（零外连） | 商业离线许可证（零外连） |
| 五道防线（AST 只读 / 敏感列屏蔽 / SHA-256 证据 / AES-256-GCM） | 完整可用 | 完整可用 | 完整可用 |
| MySQL 8 + PostgreSQL 16 + StarRocks | 支持 | 支持 | 支持 |
| 已发布白名单策略 / PAT 配额 | 单库 1 策略 / 3 PAT | 扩展多库策略与团队配额 | 多库 + 业务语义层 + DeepAgent |
| 防 1:N JOIN 营收扇出语义编译 & BYOM 图形化向导 | — | — | 内置（模型零抽成） |

详见 [LICENSE](./LICENSE)、[LICENSE-COMMERCIAL.md](./LICENSE-COMMERCIAL.md) 与 [THIRD-PARTY-NOTICES.md](./THIRD-PARTY-NOTICES.md)。

---

## 反馈与交流

欢迎直接提 [GitHub Issue](https://github.com/sparkaochong/genesis-safedb/issues) 反馈盲装体验、数据库方言兼容需求或安全拦截用例，每一条实测反馈都会纳入下一版迭代。
