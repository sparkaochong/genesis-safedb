# Genesis Commercial & Open-Core Dual License

Copyright (c) 2026 Genesis Data Platform Authors. All Rights Reserved.

---

## 1. 双轨许可边界（Open-Core Boundary）

本代码仓库承载 **Genesis 智能数据开发治理平台** 全量源码与商业化组件，实行严格的 **Open-Core 双轨许可边界**：

### 1.1 开源社区核心（仅限独立分发的 `SafeDB MCP Community Core`）
- 仅在官方公开发布的独立开源分支/仓库中标记为 `Apache-2.0` 的 **SafeDB MCP 社区只读安全网关核心模块**（单数据源受控只读 AST 守卫、表/列白名单、敏感列屏蔽、基础 MCP 只读端点）适用 **Apache License, Version 2.0**。
- 本仓库根目录下其余全部模块**不适用 MIT 或 Apache-2.0 开源许可**。

### 1.2 闭源商业许可（本仓库其余全部组件）
除上述明确划界的社区核心外，以下组件均属于 **闭源专有商业软件（Proprietary Commercial Software）**，未经著作权人书面签署正式商业许可协议或有效离线 Ed25519 商业许可证（`genesis-license-v2` / `genesis-safedb-v1`）授权，**严禁用于生产商业部署、再分发或二次转售**：

- `genesis-server` 商业治理与全栈平台模块（含 `module/semantic` 业务语义引擎、`module/onedata`、`module/devnode`、`module/catalog`、`module/lineage`、`module/quality`、`module/scheduler`、`module/datastandard`、`module/knowledge`、`module/agent` 及 `LicenseService` 商业门控特性）；
- `genesis-agent`（灵枢 AI DeepAgent 主控、7 大职能子代理、LangGraph 建仓/自愈工作流与提示词资产）；
- `genesis-web` 商业控制台前端（除独立演示样例之外的商业工作台与管理界面）；
- 行业数仓/语义模板包与商业自动化交付脚本。

---

## 2. 商业授权使用限制

获得有效商业许可证的客户（单一法律主体）仅享有约定版本与期限内的**非独占、不可转让、不可转授权的内部私有化使用权**：

1. **禁止反编译与破解**：严禁对闭源编译制品（含混淆/加密 Java 字节码、Nuitka/Cython 编译二进制或 `.so` 扩展库、前端生产包）实施反编译、反汇编、逆向工程，严禁绕过、篡改或移除 Ed25519 离线授权校验与硬件指纹绑定机制。
2. **禁止二次售卖与 SaaS 化转供**：严禁将本软件（无论是否经二次开发或换皮）向任何第三方转售、出租、分许可，或封装为公有云/多租户 SaaS 对外提供商业服务；如需嵌入自有软件对外销售，须另行签署 **ISV OEM 嵌入式授权协议**。
3. **不转让源代码与知识产权**：标准商业订阅与永久使用权买断均**不包含源代码交付与著作权转让**；所有知识产权归著作权人独占所有。
4. **违约责任**：违反上述限制的，授权自动终止，违约方须承担停止侵权、销毁全部副本及赔偿一切直接与间接经济损失（含惩罚性赔偿、律师费与公证取证费）的法律责任。

---

## 3. 第三方开源组件说明

本软件在编译或运行期引用了部分第三方开源组件，其完整协议归属与商业合规边界详见 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。

---

## 4. 商业授权与法务联络

如需申请企业商业授权、ISV OEM 嵌入式合作、第三方源码托管（Escrow）或合规问询，请通过官方商业渠道联络原厂团队。
