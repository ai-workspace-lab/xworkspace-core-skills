# 工程规范与交付标准（Engineering Standards）

> **作者亲身实践·深度总结·实战验证的核心工程资产**

本目录当前收录 **22 项工程规范**。其中既有规范按各自证据状态维护；新增的 Agent Team Harness 是待运行验收的协作设计，不因纳入目录而宣称生产验证通过。

所有标准以 [`harness-workflow`](../skills/engineering-standards/harness-workflow/SKILL.md) 为研发主控总线，实现「工程闭环 × 小步快跑」。

---

## 22 项工程规范全景表

| 规范名称 | 解决的实战痛点与核心机制 | 规范入口 |
|---|---|---|
| **Agent Harness 工作流** | **研发主控总线**：定义「工程闭环 × 小步快跑」核心循环，统一驱动自测、代码审查、CI/CD 与多环境发布，是串联各项工程标准的唯一入口 | [`skills/engineering-standards/harness-workflow/SKILL.md`](../skills/engineering-standards/harness-workflow/SKILL.md) |
| **Agent Team Harness** | **团队协作控制契约（待运行验收）**：把权威任务源、工程闭环、单写入者/租约/交接、运维门禁与脱敏归档串联；不替代既有工程或运维规范 | [`skills/engineering-standards/agent-team-harness/SKILL.md`](../skills/engineering-standards/agent-team-harness/SKILL.md) |
| **Issue/PR 溯源与需求事实源** | **根治口头派活**：需求以 Issue 为唯一事实源，建立 `Issue → 分支 → commit → PR → CI → 部署 → Tag` 完整且可证伪的追溯链，禁止脱离 Issue 自主开工 | [`skills/engineering-standards/issue-pr-traceability-standard/SKILL.md`](../skills/engineering-standards/issue-pr-traceability-standard/SKILL.md) |
| **工程开发规范** | **代码分支纪律**：分支命名矩阵、主干保护、PR 合并策略、不可变 Release Tag 规则，以及代码中不慎误提密钥时的标准化紧急撤回流程 | [`skills/engineering-standards/project-development-standard/SKILL.md`](../skills/engineering-standards/project-development-standard/SKILL.md) |
| **功能泳道发布工作流** | 功能关联多仓库 PR，按所选模型完成 PR→SIT→门禁合并→独立 UAT，或明确要求的合并前 UAT；固定候选与组合验证；新增设计尚无运行验收 | [`feature-lane-release-workflow`](../skills/engineering-standards/feature-lane-release-workflow/SKILL.md) |
| **CI/CD 工作流规约** | **消灭流水线假绿**：CI 构建与 CD 部署严格解耦、流水线脚本外置可复用、最小权限 GitHub OIDC 互信、不可变制品签名与假绿防治门禁 | [`skills/engineering-standards/ci-cd-workflow-spec/SKILL.md`](../skills/engineering-standards/ci-cd-workflow-spec/SKILL.md) |
| **四边界执行归属迁移** | **消灭跨仓代码乱窜**：清晰划定 Toolkit、GitOps、IaC 与 Playbooks 四大代码仓的职责红线，提供「新增实现→切换调用→双向验证→清理旧副本」的安全迁移方法 | [`skills/engineering-standards/execution-ownership-migration/SKILL.md`](../skills/engineering-standards/execution-ownership-migration/SKILL.md) |
| **多环境交付与发布** | **杜绝环境混淆与越权**：严格定义 SIT / UAT / Prod 多环境渐进交付路由规则，通过 GitHub OIDC → HashiCorp Vault 实现凭证与权限物理隔离 | [`skills/engineering-standards/multi-environment-delivery-and-release/SKILL.md`](../skills/engineering-standards/multi-environment-delivery-and-release/SKILL.md) |
| **可重复代际升级验收** | **跨版本升级不翻车**：锁定升级版本候选，以阶段 0–7 规范执行新环境部署、单向数据对齐、真实业务回归与显式双向切换门禁 | [`skills/engineering-standards/generation-upgrade-acceptance/SKILL.md`](../skills/engineering-standards/generation-upgrade-acceptance/SKILL.md) |
| **IaC 规约（iac_modules）** | **基础设施规范落地**：拓扑 YAML 驱动配置、Terraform Backend State 严格按环境隔离、保持 HCL 纯声明并与 CMDB 解耦 | [`skills/engineering-standards/infrastructure-as-code-spec/SKILL.md`](../skills/engineering-standards/infrastructure-as-code-spec/SKILL.md) |
| **Config-as-Code 规约（playbooks）** | **主机配置零污染**：Ansible 剧本规范，强制 Vault-first 凭证零落盘、剧本幂等性设计与直接消费上游 IaC 产出 | [`skills/engineering-standards/config-as-code-spec/SKILL.md`](../skills/engineering-standards/config-as-code-spec/SKILL.md) |
| **GitOps 唯一资源事实源** | **多云协同唯一源**：GitOps matrix 驱动 Hybrid、Selfhost、Serverless 部署，严格按 provider/account/state 隔离，禁止运行时 matrix 回退 | [`skills/engineering-standards/gitops-canonical-resource-delivery/SKILL.md`](../skills/engineering-standards/gitops-canonical-resource-delivery/SKILL.md) |
| **AI 代理协作标准** | **人机协作底线保障**：AI Agent 团队的执行纪律与权限边界，工作区脏检查、越权拦截、错误自检与破坏性操作熔断 | [`skills/engineering-standards/ai-agent-collaboration-standard/SKILL.md`](../skills/engineering-standards/ai-agent-collaboration-standard/SKILL.md) |
| **应用商店与初创扶持官网规范** | **踩坑血泪经验沉淀**：满足 Google（Startups / Play / Android）、Apple、Microsoft 真实性审核的官网设计、域名边界与部署后 post-check 自动化自检清单 | [`skills/engineering-standards/store-and-startup-homepage-spec/SKILL.md`](../skills/engineering-standards/store-and-startup-homepage-spec/SKILL.md) |
| **零信任网络 Overlay 交付规约** | **云边协同安全互联**：XConnect Zero/Accounts、Gateway、One 客户端跨云网络互联、WireGuard-over-TLS 与鉴权审计 | [`skills/engineering-standards/zero-trust-overlay-delivery/SKILL.md`](../skills/engineering-standards/zero-trust-overlay-delivery/SKILL.md) |
| **GEO / SEO 全面审计与优化规范** | **自然搜索与 AI 引用可见性**：10 步顾问式审计 SOP（爬取索引/AI 爬虫放行/内链/模板内优化/PSI/JSON-LD/E-E-A-T/Top 10/ChatSEO），附只读线上探针脚本与 Next.js/边缘代理修复映射 | [`skills/engineering-standards/geo-seo-audit/SKILL.md`](../skills/engineering-standards/geo-seo-audit/SKILL.md) |
| **非核心服务双形态拆分与 Fluxgate 混合调度** | **边缘降本与零内存冷备**：非核心微服务从 IAM 剥离，Edge Worker Free（`weight 100`）+ Go 冷备（`replicas: 0`）协同 Traefik v3 `TraefikService` failover，含 Vault KV 边界与 JWKS 离线验签 | [`skills/engineering-standards/dual-form-fluxgate-split-delivery/SKILL.md`](../skills/engineering-standards/dual-form-fluxgate-split-delivery/SKILL.md) |
| **AI 辅助 Feature-Driven GitOps 交付** | **无服务网格轻量多环境交付**：Shared SIT / Feature SIT / 双轨 UAT（Current & Verified）/ PROD 不可变 `ReleaseManifest` 晋级与 11 步生命周期门禁 | [`skills/engineering-standards/ai-assisted-devops-delivery/SKILL.md`](../skills/engineering-standards/ai-assisted-devops-delivery/SKILL.md) |
| **AI Aggregator 架构规范与安全交付** | **多账号池解耦网关**：Caddy 双层认证 + New API 路由映射 + CPA 单层池化 + Vault KV/tmpfs/单写者 CAS + Serverless 演进架构 | [`skills/engineering-standards/ai-aggregator-delivery/SKILL.md`](../skills/engineering-standards/ai-aggregator-delivery/SKILL.md) |
| **XWorkmate Workspace 与三级记忆交付** | **L1/L2/L3 记忆与工作区聚合**：QMD + PostgreSQL/pgvector + L3 存储四层拆分（IaC/GitOps/Playbook/Shell），凭据零落盘、不进日志与端口冲突规避 | [`skills/engineering-standards/xworkmate-workspace-delivery/SKILL.md`](../skills/engineering-standards/xworkmate-workspace-delivery/SKILL.md) |
| **事务邮件投递双平面规范** | **凭据平面与 DNS 平面交汇**：Vault → Secret Manager → STARTTLS 与 GitOps DNS 对账器（apex TXT 保护、单 SPF 合一、空 DKIM 跳过）顺序门禁 | [`skills/engineering-standards/xworkmate-email-delivery/SKILL.md`](../skills/engineering-standards/xworkmate-email-delivery/SKILL.md) |
| **多云隔离自托管代际交付规范** | **阶段 A–G 多云孤立代际切换**：只读盘点、IaC State 按池隔离、单向账号/订阅幂等迁移、`Caddy -> Xray Unix socket` 多架构滚动、Doco-CD 手工验收与事后流水线对齐 | [`skills/engineering-standards/selfhost-multicloud-isolated-delivery/SKILL.md`](../skills/engineering-standards/selfhost-multicloud-isolated-delivery/SKILL.md) |

---

## 落地执行原则

1. **通用模板规范定制**：`project-development-standard`、`multi-environment-delivery-and-release` 与 `ci-cd-workflow-spec` 落地到具体仓库时，须按仓库实际的分支模型、CI gate 名称与 Vault role 命名替换占位符，严禁生搬硬套。
2. **门禁前置**：所有代码合并、发布与架构迁移，必须先经由 `harness-workflow` 定义的代码质量门禁与可证伪测试验证。
