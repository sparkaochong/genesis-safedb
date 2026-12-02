# Genesis 第三方开源组件合规声明与商用边界清单（Third-Party Notices）

> 创建日期：2026-11-30 ｜ 维护机制：每次构建商业发行镜像前，执行 `bash tools/check-third-party-licenses.sh` 自动复核依赖许可边界。

---

## 1. 核心开源组件许可矩阵

| 类别 | 组件 | 许可证 | 使用方式 | 闭源商用合规结论与强制要求 |
|---|---|---|---|---|
| 后端框架 | Spring Boot 3.x / Spring Security / MyBatis-Plus | Apache-2.0 | 库依赖 | 商用友好，保留版权声明即可 |
| SQL AST 解析 | JSqlParser | Dual: LGPL-2.1 OR Apache-2.0 | 库依赖 | 显式选用 **Apache-2.0**，商用安全 |
| 前端框架 | Vue 3 / Vite / Ant Design Vue / TypeScript / Pinia | MIT | 静态打包 | 商用友好，保留版权声明即可 |
| 智能体编排 | FastAPI / Pydantic / LangGraph / DeepAgents | MIT / Apache-2.0 | 独立 Sidecar | 商用友好，商业镜像须经 Nuitka/Cython 闭源编译 |
| **数据库驱动（高危排雷项）** | **MySQL Connector/J** | **GPL-2.0（含 FOSS 例外）** | JDBC 驱动 | **严禁直接打包进闭源商业 JAR！** 商业发行版必须切换为 **MariaDB Connector/J（LGPL-2.1）**，或通过 `deploy/drivers/` 外挂目录由客户部署期按需加载 |
| 数据库驱动 | PostgreSQL JDBC Driver (`org.postgresql:postgresql`) | BSD-2-Clause | JDBC 驱动 | 商用友好，安全 |
| 缓存服务 | **Redis 7.x / Valkey 8** | Redis 7.4+ 为 RSALv2/SSPL；**Valkey 为 BSD-3-Clause** | 独立容器进程 | 商业私有化镜像推荐默认替换或支持 **Valkey 8（BSD-3-Clause）**，彻底消除大客户法务顾虑 |
| 平台元库 | MySQL 8.0 / PostgreSQL 16 | GPL-2.0 / PostgreSQL License | 独立容器进程 | 作为独立网络进程通过 TCP 协议通信，不构成代码链接衍生作品；亦支持客户对接外部托管库 |
| 调度与 BI 底座 | Apache DolphinScheduler / Apache Superset / Apache StarRocks | Apache-2.0 | 独立容器进程 | 商用友好，完整保留上游 Apache-2.0 NOTICE 文件 |

---

## 2. 禁止引入红线（CI 门禁强制阻断）

以下许可证类型的第三方库或模型权重**严禁打入 Genesis 商业闭源发行包**：
1. **AGPL-3.0**（强传染，网络交互即触发开源义务）；
2. **GPL-2.0 / GPL-3.0 无 Classpath/LGPL 豁免的库级静态链接依赖**；
3. **非商用许可（CC-BY-NC / Research-Only）的模型权重或数据集**。

---

## 3. 自动化复核命令

```bash
bash tools/check-third-party-licenses.sh
```
