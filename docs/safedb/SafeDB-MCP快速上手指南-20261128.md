---
title: Genesis SafeDB MCP 快速上手指南
tags: [genesis, safedb, mcp, quickstart]
created: 2026-11-28
updated: 2026-11-28
---

# Genesis SafeDB MCP 快速上手指南（5 分钟自托管上线）

> created: 2026-11-28 ｜ updated: 2026-11-28 ｜ 关联文档：[[SafeDB-MCP安全架构与威胁模型-20261128]] · [[SafeDB-MCP定价与商业验证计划-20261128]]

Genesis SafeDB MCP 是一款**数据不出域、默认拒绝（Fail-Closed）、带确定性 SHA-256 证据回执**的受控只读数据库 MCP 安全网关。
让 Claude Code、Cursor、Windsurf、Dify 或企业内部 Agent 安全查询现有 MySQL / PostgreSQL / StarRocks 数据库，**无需部署 Hadoop、Hive、DolphinScheduler 或 Apache Atlas**。

## 架构与 5 分钟接入流程

```mermaid
flowchart LR
    A["AI 客户端<br/>Claude Code / Cursor / Dify"] -->|"Bearer gns_pat_...<br/>POST /api/v1/mcp"| B["Genesis SafeDB MCP 网关<br/>(Nginx + Spring Boot)"]
    B --> C["五道纵深安全闸门<br/>PAT 限流 → 已发布白名单 → AST 只读 → 敏感列屏蔽 → 超时限行"]
    C -->|"只读连接 setReadOnly(true)<br/>凭据 AES-256-GCM 密文落盘"| D["企业现有业务库<br/>MySQL / PostgreSQL / StarRocks"]
    C -->|"落盘审计 + SHA-256 证据回执"| E["safedb_mcp_audit<br/>审计台账与导出"]
```

## 1. 5 分钟一键启动（仅需 Docker）

```bash
cd deploy/safedb
./init-env.sh
# 默认拉取阿里云 ACR 公开双架构预构建镜像（linux/amd64 + linux/arm64，国内免代理直拉）：
docker compose -f docker-compose.safedb.yml up -d

# 可选：手头没有测试库或想先零风险演练？叠加隔离演练库（MySQL 8 / PostgreSQL 16 均内置只读账号 demo_ro）：
# docker compose -f docker-compose.safedb.yml -f docker-compose.safedb.demo.yml up -d
# docker compose -f docker-compose.safedb.yml -f docker-compose.safedb.demo.yml -f docker-compose.safedb.demo-pg.yml up -d

# 可选：内网自签 HTTPS 一键启用（Caddy/OpenSSL 生成自签证书）：
# ./enable-selfsigned-https.sh

# 若在完整源码仓库中本地编译镜像：
# docker compose -f docker-compose.safedb.yml -f docker-compose.safedb.build.yml up -d --build
```

> `./init-env.sh` 会以 `chmod 600` 自动生成高强度纯十六进制随机密钥写入 `.env`（不在终端回显明文），并默认拒绝覆盖已存在的 `.env` 以防误删 `GENESIS_CREDENTIAL_KEY`。如习惯手工配置，也可 `cp .env.safedb.example .env` 后替换全部 `CHANGE_ME`。
> 若启用了可选演练库（`docker-compose.safedb.demo.yml`），在控制台「数据源管理」填主机 `safedb-demo-db`、端口 `3306`、库名 `safedb_demo`、用户 `demo_ro`、密码取本地 `.env` 的 `SAFEDB_DEMO_DB_PASSWORD`，即可直接用合成表 `orders`/`customers`（敏感列 `phone`/`id_card`）及非白名单表 `payroll_secret` 完整演练拦截与 SHA-256 证据链。

等待健康检查通过（约 30–60 秒）后访问：`http://localhost:18080`

- 使用 `.env` 中的 `admin` 账号登录，或直接点击 **注册**（SafeDB 自助模式免短信注册，并自动为你分配个人默认安全空间）。
- 首次登录后建议立即修改管理员初始密码并移除 `.env` 中的 `GENESIS_BOOTSTRAP_ADMIN_PASSWORD` 行（移除后可正常重启，不影响后续 `docker compose up -d`）。

## 2. 4 步完成 Claude Code / Cursor 接入

1. **连接业务库**：进入左侧 **数据源管理**，添加 MySQL 8 / PostgreSQL 16 只读数据源（凭据自动 AES-256-GCM 加密落盘，云元数据 SSRF 自动阻断）。
2. **发布表/列白名单策略**：进入 **SafeDB MCP → 表/列白名单策略**，配置允许查询的表与字段、填写敏感屏蔽列（如 `phone`, `id_card`, `password`），点击 **DBA 只读脚本** 可一键生成最小权限 `CREATE USER` / `GRANT SELECT` SQL，再点击 **发布**。
3. **签发 PAT 并复制配置**：进入 **MCP 令牌 (PAT)** 签发 `gns_pat_...` 令牌（明文仅展示一次），回到 **快速接入与总览** 一键复制 JSON 贴入 Claude Code（`.mcp.json`）或 Cursor MCP 配置：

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

4. **验证首条带证据查询**：在控制台 **受控查询试跑** 或 Claude Code 中执行只读 SQL，确认合法查询返回行与 64 位 SHA-256 证据回执、敏感列与 DDL/DML 均被拦截并记入 **审计与证据**。

## 3. MCP 开放的工具清单（全部只读、全量留痕）

| 工具名 | 作用 | 安全保证 |
|---|---|---|
| `safedb_list_datasources` | 列出当前 PAT 有权访问且已发布策略的数据源 | 不返回口令/连接串；未发布策略源不可见 |
| `safedb_list_tables` | 列出策略白名单允许的表与列授权模式 | 策略外物理表完全不可见，不泄露存在性 |
| `safedb_describe_table` | 查看单表允许列元数据 | 自动隐藏敏感屏蔽列与未授权列 |
| `safedb_query` | 执行单条 `SELECT / WITH / EXPLAIN SELECT` | AST 语法只读 + 危险函数拦截 + 表/列白名单 + 敏感列阻断 + 超时/限行 + SHA-256 证据 |
| `safedb_get_audit_receipt` | 按 `requestId` 检索查询审计与证据哈希 | 仅限同项目空间复查 |

## 4. 升级、备份与回滚

- **备份元数据库**：`docker exec genesis-safedb-mysql mysqldump -u root -p"$SAFEDB_MYSQL_ROOT_PASSWORD" genesis_safedb > safedb-backup-$(date +%F).sql`
- **版本升级**：更新 `.env` 中 `SAFEDB_SERVER_IMAGE` / `SAFEDB_WEB_IMAGE` 标签并执行 `docker compose -f docker-compose.safedb.yml up -d`（Flyway 自动顺序迁移）。
- **务必妥善备份 `.env` 中的 `GENESIS_CREDENTIAL_KEY`**，否则迁移后无法解密已存数据源口令。

## 变更记录

- 2026-11-28：新增可选零风险演练业务库编排（`docker-compose.safedb.demo.yml` + `demo-init.sql`，数据库级纯只读账号 `demo_ro`），支持外部工程师无自有测试库时 5 分钟跑通完整拦截与证据链。
- 2026-11-28：默认预构建镜像源切换至阿里云 ACR 公开双架构仓库（`linux/amd64` + `linux/arm64`，国内免代理匿名拉取），新增 `tools/safedb-publish-images.sh`。
- 2026-11-28：新增 `./init-env.sh` 一键随机密钥初始化，拆分预构建拉取（`docker-compose.safedb.yml`）与源码构建覆盖（`docker-compose.safedb.build.yml`），修复移除 `GENESIS_BOOTSTRAP_ADMIN_PASSWORD` 后重启兼容。
- 2026-11-28：创建并按中文文档命名铁律归档（原草稿 `QUICKSTART.md`），补齐 Mermaid 接入架构图与 4 步接入说明，同步至 Obsidian 笔记库。
