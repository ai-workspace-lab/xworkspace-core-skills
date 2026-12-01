---
name: selfhost-multicloud-isolated-delivery
description: >-
  Multi-cloud isolated self-hosted generation delivery specification (control plane + multi-tier edge pools across cloud providers),
  covering read-only inventory, IaC/GitOps state isolation, one-way idempotent account and subscription migration,
  Caddy -> Xray Unix socket multi-arch edge rollout, immutable Doco-CD convergence, end-to-end acceptance,
  and post-acceptance orchestrator pipeline alignment.
---

# 多云隔离自托管代际交付与流水线对齐指南

涵盖从只读盘点（阶段 A）、IaC/GitOps 拓扑构建（阶段 B）、控制面与单向数据迁移（阶段 C）、SSH/Ansible 多云边缘部署（阶段 D）、Doco-CD 手工收敛（阶段 E）、真实验收（阶段 F）到编排流水线事后对齐（阶段 G）的完整操作规范与安全边界。

---

## 核心原则与安全红线

> [!CAUTION]
> **四大不可逾越红线**：
> 1. **先手工验收、后流水线对齐**：阶段 A 至阶段 F 严禁触发任何自动化发布流水线（必须检查 push/PR/tag 自动触发条件，不能仅靠“不调用 `workflow_dispatch`”声称未触发）。
> 2. **严禁触碰存量生产与 Serverless 域**：只允许管理新代际域名合同内的明确记录；不得重置非空新库、不得回写源库、不得删除存量节点。
> 3. **历史基线不等于当前验收**：历史部署记录仅作参考基线，必须重新核对当前主机、镜像 digest、DNS、数据库与资源池。
> 4. **凭据最小化与脱敏**：迁移快照、receipt、extra-vars 权限设为 `0600` 且绝不入 Git；边缘引导脚本 `init.sh` (`0700`) 仅允许保留本节点最小权限 enrollment token，严禁包含 Vault root token、数据库密码或其他节点凭据。

---

## 一、跨仓库职责边界

| 仓库角色 | 核心职责 |
| :--- | :--- |
| **Platform Orchestrator (`platform-ops-toolkit`)** | 编排、配置解析、资源矩阵、验收门禁与自托管编排流水线 (`selfhost-orchestrator.yml`) |
| **IaC Modules (`iac_modules`)** | Terraform 多云主机、网络、防火墙、公网 IP、DNS 与隔离 state |
| **GitOps (`gitops`)** | 目标环境拓扑、资源池类型、固定版本、非敏感配置与 Doco-CD 声明 |
| **Playbooks (`playbooks`)** | 控制面、PostgreSQL、迁移、边缘节点安装与验证 |
| **Control Plane Services (`accounts`, `portal`, `billing-service`)** | 账号迁移工具、有效权益与订阅导入、按池下发凭证、Console 管理面、配额计量账单 |
| **Edge Agent (`edge-agent`)** | Agent、代理配置生成、上游规则同步与指标采集（核对重定向与制品校验和） |
| **Docs / Evidence** | 归档盘点证据、验收回执与交付基线文档 |

---

## 二、目标多云拓扑与混合架构原则

### 1. 控制面 + 分级多云边缘池拓扑
| 角色 | 承载建议 | 资源池 (`pool`) | 域名合同示例 |
| :--- | :--- | :--- | :--- |
| **控制面** | 独立计算实例，承载 Console + Accounts + Billing + 独立 PG + Doco-CD（开启删除保护） | `control-plane` | `console.<domain>` / `accounts.<domain>` / `billing.<domain>` / `postgresql.<domain>` |
| **Shared / Free 池** | 云厂商 A 目标区域共享/轻量实例（核对实际 plan ID 与库存） | `free` | `agent-shared.<domain>` |
| **Plus 池** | 云厂商 B 目标区域专用实例（ARM64/AMD64，持久数据放启动盘） | `plus` | `edge-plus.<domain>` |
| **Team 池** | 云厂商 C 目标区域标准非抢占实例 | `team` | `agent-team.<domain>` |

- **混合架构原则**：允许 ARM64 与 AMD64 混合部署；按主机实际架构选择并校验 Agent、核心代理、exporter、Caddy 制品，应用版本号保持一致。
- **地理标识真实性**：各节点业务区域 tag 与各云真实 `region/zone` 必须如实分开记录，严禁错误标注物理位置。

---

## 三、阶段 A–G 执行清单

### 阶段 A：只读盘点与部署合同
1. 核对各云厂商 CLI/API 认证与权限（区分凭据过期 reauth 失败与资源尚未创建）。
2. 只读枚举当前目标环境主机、IP、DNS、Terraform state、Doco-CD 配置、镜像 digest、库表和迁移 checkpoint。
3. 明确并锁定唯一迁移源数据库，严禁误用其他环境（如 Serverless）数据源。
4. 输出拓扑差异（保留 / 复用或 import / 创建 / 仅更新配置）；任何涉及现有运行中服务的 Terraform `replace/delete` 立即停止并报告。
5. 固定各仓库完整 commit SHA、控制面镜像不可变 tag 与 digest，以及边缘组件的 `amd64`/`arm64` 版本与 SHA-256 校验和。

### 阶段 B：补齐 IaC / GitOps
1. 基于标准资源矩阵与多云 Terraform 标准模块建立独立代际拓扑。
2. 同一业务区域下的多池节点必须显式声明各自独立的 `(node, pool, provider)` 身份元组。
3. Terraform state key 必须包含环境、部署标识、provider/account 与 namespace，防止多池共用默认 key 互相覆盖。
4. 自动输出 CMDB 与 Ansible inventory；控制面公网仅开放 80/443 且开启删除保护；PostgreSQL 5432 严禁公网暴露，边缘仅通过控制面 HTTPS 同步。
5. 对已有资源执行安全 `import`；完成 `fmt/validate/plan/apply`，确保二次 `plan` 零漂移。

### 阶段 C：控制面、新库与单向迁移
1. 仅空库允许首次初始化；已导入库仅执行幂等增量迁移与数据比对。
2. 使用账号迁移工具执行单向导入（保留 ID、proxy UUID、密码 hash、MFA、active 状态；不迁旧历史会话；特权管理账号不入边缘代理池）。
3. 通过控制面 API 以规范化唯一标识为幂等 key（dry-run 预览 → apply 应用 → 重复执行幂等校验 → DB 直接比对）导入有效订阅与配额；核对缺失起止日期的边界兼容行为与十进制/二进制计量单位一致性。

### 阶段 D：SSH / Playbook 部署多云边缘
1. 扩展边缘部署与配置刷新 playbook 支持多云 inventory 与多架构（AMD64 + ARM64）。
2. 架构固定为 `Caddy -> Proxy Unix socket`（不额外引入重型网关）：协议服务独立管理，exporter 使用独立 node ID 与 checkpoint，JSON 配置保留格式化缩进。
3. Agent `EntryPoint`、订阅 URI/QR 与控制台 UI 均使用各池真实域名；不同池 client 列表严格互斥，允许并正确判别尚未分配客户的合法空池（如 `clients=0`）。
4. 指定运维账户 home 保留 `0700` 可重跑 `init.sh`，Ansible 执行凭据任务时强制开启 `no_log: true`。

### 阶段 E：GitOps / Doco-CD 手工发布
1. 固定控制面核心镜像的 commit SHA + digest 及不可变 release ref（不触发 GitHub Actions）。
2. 控制面由 Doco-CD 收敛，边缘由 SSH/Ansible 收敛；逐一核对容器实际运行 digest 与控制台 runtime map。

### 阶段 F：真实验收
1. 验证所有合约域名、TLS 证书、实例删除保护、主机监听端口收敛、控制面 `/readyz`、计费原生 schema 版本与控制台 runtime map。
2. 验证迁移后的账号与订阅数量、状态幂等一致，scoped API / Agent revision / 代理 client 列表三方一致。
3. 使用测试凭据验证真实数据面连通性与出口 IP，验证跨池越权拒绝及空池健康状态。
4. 验证计量分钟桶/checkpoint/ledger 独立递增、RBAC 视图隔离、持续负载指标（CPU/steal/内存/吞吐/延迟/丢包）及存量旧环境零变更对比。

### 阶段 G：对齐 `selfhost-orchestrator.yml`
1. 在平台编排工作流中实现独立代际 profile、拓扑驱动的 per-resource `provider/account/region/pool/arch` 解析及多仓库独立 ref 映射。
2. 严格隔离 `plan`、`deploy`、`migration`、`DNS` 阶段，确保常规 `deploy` 不触发库初始化或账号/订阅重导。
3. 先执行 `operation=plan, dns_mode=none` 确认零重建，再执行 `operation=deploy` 收敛，验证二次收敛无主机替换、无数据重复、无 DNS 漂移，并完整记录所有运行 link。
