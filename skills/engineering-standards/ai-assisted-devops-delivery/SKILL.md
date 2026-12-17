---
name: ai-assisted-devops-delivery
description: >-
  AI 辅助轻量级特性泳道与多环境（SIT/UAT/PROD）GitOps 持续交付工程规范。涵盖无服务网格环境下的
  Feature-Driven 跨仓库多泳道验证、Shared SIT 基础设施边界、Main 驱动 UAT 主干集成、不可变
  Release Manifest 晋级、向后兼容滚动升级、质量门禁与 AI 可观测性诊断指南。当涉及多环境流水线、
  特性泳道、GitOps 编排、UAT 验证或 PROD 滚动升级时激活。
---

# AI-Assisted Feature-Driven GitOps 交付规范

在**无服务网格（No Service Mesh）**与**无复杂微服务框架**的前提下，基于 Kubernetes/K3s 原生能力、声明式 GitOps、独立 Caddy/Ingress 动态反向代理与 GitHub Actions，构建低成本、高可靠、可追溯的多环境持续交付体系。

> 与本仓库 [`feature-lane-release-workflow`](../feature-lane-release-workflow/SKILL.md) 及 [`multi-environment-delivery-and-release`](../multi-environment-delivery-and-release/SKILL.md) 协同使用：本文重点规范**双交付清单（Feature Manifest / Release Manifest）**、**11 步端到端状态流转**与**无服务网格下的分级轻量化工程门禁**。

核心交付主线：
> **SIT 验证特性变更 $\rightarrow$ UAT 验证主干整体 $\rightarrow$ PROD 发布已验收版本**

---

## 核心原则与架构红线

> [!IMPORTANT]
> 1. **规范约束目标，实现交由现场**：规范只定义阶段、清单格式、门禁条件与安全边界，不预设侵入性硬编码；具体技术实现由 Code Agent 结合本地环境与现有任务判定。
> 2. **Build Once, Promote Many 语义**：SIT 测试的是 PR 候选构件；合入 Main 后的构建产物方可作为准生产与生产构件。晋级 PROD 的必须是 UAT 验证合规的固定 Digest 组合，严禁使用动态 `latest`。
> 3. **AI 辅助不替代确定性门禁**：AI 用于变更评审、测试报告异常归因和日志诊断；合并批准、测试放行与生产发布必须基于确定性的自动化代码门禁与 GitOps 状态收敛。
> 4. **生产零触碰与向后兼容**：非生产演练严禁触碰 PROD；生产滚动升级必须确保数据库与 API 具备新旧短期向后兼容能力。

---

## 一、 环境职责与发布来源矩阵

| 环境名称 | 定位与核心职责 | 命名空间/基础设施形态 | 发布触发来源 | 资源生命周期 |
| :--- | :--- | :--- | :--- | :--- |
| **Shared SIT** | SIT 横向公共底座，为特性泳道提供网络、公共依赖与网关接入 | 持久常驻命名空间（如 `platform-ingress`） | 基础设施 GitOps 仓库 | 常驻运行，不承担业务集成与测试基线职责 |
| **Feature SIT** | 独立特性泳道，执行多仓库 PR 组合验证、独立数据初始化与自动化测试 | 临时动态命名空间（`feature-<id>-sit`） | Feature Manifest + PR 候选构建 | 测试完成并归档证据后及时释放（宿主机保留） |
| **UAT** | 多特性主干集成、公共基线、全系统验收与端到端回归测试 | 持久运行（推荐 Serverless / 准生产集群） | 最新 `main` 分支构建 | 持久保存，持续收敛至 Main |
| **PROD** | 生产环境，执行受控滚动升级、健康检查与异常回滚 | 正式生产集群 / 生产隔离环境 | UAT 验证通过的固定 Release Manifest | 持久运行，高可用保障 |

### 核心分工说明
- **Shared SIT 与 Feature SIT 关系**：Shared SIT 是支撑 Feature SIT 的横向基础设施底座，不是与 Feature SIT 并列的业务验证阶段。
- **UAT 双轨逻辑状态**：
  - `UAT Current`：始终自动跟踪最新 `main` 分支构建，验证持续集成健康度；
  - `UAT Verified`：经过完整多特性集成与业务回归验收后，打上不可变 Tag 并生成固定 `Release Manifest`。

---

## 二、 两个交付清单契约 (Two Manifests)

### 1. Feature Manifest（特性交付清单）
记录单个功能特性的 PR 构件组合与验证记录：
```yaml
apiVersion: delivery.ops/v1
kind: FeatureManifest
metadata:
  feature_id: "FEAT-202610-001"
  created_at: "2026-10-27T10:00:00Z"
spec:
  pr_references:
    - repo: "<org>/auth-service"
      pr_number: 128
      commit_sha: "8d1b09a6"
    - repo: "<org>/billing-service"
      pr_number: 95
      commit_sha: "77557d79"
  candidate_images:
    auth: "ghcr.io/<org>/auth-service:pr-128@sha256:97a58ebe..."
    billing: "ghcr.io/<org>/billing-service:pr-95@sha256:9a9a3b83..."
  database:
    init_required: true
    schema_sha: "2026102501"
status:
  sit_namespace: "feature-202610-001-sit"
  sit_verification: "PASSED"
  audit_receipt_url: "artifacts/FEAT-202610-001/receipt.json"
```

### 2. Release Manifest（版本发布清单）
锁定合并至 `main` 后的不可变生产组合：
```yaml
apiVersion: delivery.ops/v1
kind: ReleaseManifest
metadata:
  release_id: "REL-20261027-V1.2"
  source_main_sha: "f861be448ea495905ec614d82dedc45ab1197149"
spec:
  services:
    auth: "ghcr.io/<org>/auth-service@sha256:97a58ebe..."
    billing: "ghcr.io/<org>/billing-service@sha256:9a9a3b83..."
    portal: "ghcr.io/<org>/portal@sha256:03ffaf01..."
    content: "ghcr.io/<org>/content@sha256:e6d0a790..."
  config_revision: "gitops@adc943b1"
  database_migrations:
    - service: "auth"
      version: "2026102501"
status:
  uat_status: "UAT_VERIFIED"
  prod_rollout_status: "READY"
```

---

## 三、 端到端 11 步生命周期状态流转

```
[1.需求采集 (Feature ID)] ──> [2.跨仓库 PR 挂载] ──> [3.锁定候选构件摘要]
                                                              │
[6.自动测试与审计] <── [5.特性独立 DB Init] <── [4.按需创建轻量 SIT 泳道]
       │
       ▼
[7.合并到 main 分支] ──> [8.UAT 自动发布 (Current)] ──> [9.UAT 业务验收 (Verified)]
                                                              │
[11.归档与资源安全清理] <── [10.PROD 滚动升级与回滚保障] <────┘
```

1. **需求采集**：在 GitHub Issues / Projects 登记，创建全局唯一 `Feature ID`。
2. **多仓库 PR 关联**：相关服务分支统一打上 `feature/<id>` 标签并创建 PR。
3. **固定候选摘要**：CI 构建生成带 SHA 的固定镜像摘要，生成 `Feature Manifest`。
4. **按需拉起轻量 SIT 泳道**：
   - 低风险/单服务/文档变更仅执行本地单元测试与静态检查，跳过完整泳道；
   - 跨服务/数据变更动态拉起 `feature-<id>-sit` 命名空间，由持久网关层挂载泛域名路由。
5. **独立 DB 原生初始化**：支持最新 SQL 迁移，空库初始化，动态分配隔离应用权限与 Runtime Secrets。
6. **自动化测试与只读审计**：端到端集成测试通过，执行非 root PID1 与运行状态审计，沉淀 `receipt.json`。
7. **PR 评审与合并 Main**：门禁全部放行，将代码与配置合入主干。
8. **UAT 自动部署（UAT Current）**：流水线监听 `main` 自动构建部署，环境持续收敛至最新主干。
9. **UAT 业务验收（UAT Verified）**：完成多特性交叉集成、公共基线回归与端到端验收，生成不可变 `Release Manifest`。
10. **PROD 滚动升级**：晋级 `Release Manifest`，K8s 原生 RollingUpdate 逐步替换 Pod，健康探针实时放行。
11. **归档与资源清理**：Feature 凭据全链路归档，安全销毁 SIT 临时命名空间与测试存储卷。

---

## 四、 六项重点工程加固指南

### P0-1: 构件语义严格隔离（Build Once, Promote Many）
- Feature SIT 测试的是 PR 候选构件；合入 `main` 后产生新的主干提交 SHA，必须在 Main CI 中重新生成生产候选构件。
- 只有经过 UAT 验收合规的 Main 构件方可晋级到 PROD，严禁将未合入 PR 的构件直接发往生产。

### P0-2: UAT 环境双轨状态解耦
- 解决多个 PR 频繁合并导致测试环境漂移的问题：
  - `UAT Current` 负责持续部署最新主干代码；
  - `UAT Verified` 记录经过完整测试的确定性快照版本，供生产晋级。

### P0-3: 跨仓库统一 Release Manifest
- 杜绝每个微服务独立使用 `latest` 标签导致的版本组合分裂；
- 统一锁定服务清单、Digest、数据库版本与配置版本，作为唯一的生产上线基线。

### P1-4: Feature SIT 轻量分级
- 避免 SIT 泳道成为沉重的发布瓶颈：
  - 纯文档、前端简单文案或无外部依赖变更走轻量自动化门禁（耗时 < 3 分钟）；
  - 涉及数据库 DDL 变更、多服务 RPC 接口改动的变更才拉起完整独立 Namespace 与 DB。

### P1-5: 生产向后兼容平滑滚动升级
- 数据库变更遵循“新增列/表 $\rightarrow$ 双写兼容 $\rightarrow$ 废弃旧列”的渐进变更原则；
- Kubernetes 部署配置标准 `readinessProbe` 与 `livenessProbe`，确保旧 Pod 在新 Pod 健康后才被下线。

### P1-6: AI 辅助诊断与确定性门禁隔离
- AI 深度参与：PR 变更差异分析、测试报错归因、日志聚类、发布风险预测；
- 确定性控制：合并门禁、健康检查判定、回滚触发由流水线与脚本严格判定。

---

## 五、 实施演进路线（V1 $\rightarrow$ V4）

- **V1 基础闭环**：确立 Feature ID 契约；实现单特性 SIT 临时 Namespace 部署与手动回收；Main 合并触发基础部署。
- **V2 门禁与环境解耦**：落地独立 DB 初始化（`seed.py`）与只读审计；实现 Serverless UAT 自动发布；SIT 泳道按需创建与自动销毁。
- **V3 网关解耦与双清单机制**：彻底将网关代理剥离出业务命名空间至 `platform-ingress`；引入 `Feature Manifest` 与 `Release Manifest` 契约机制。
- **V4 AI 可观测性与智能诊断**：融合 vmagent（Metrics）、Vector（Logs）与 OTel；利用 AI 自动执行 PR 风险分析、SIT 失败归因与发布回滚建议。
