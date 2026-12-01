---
name: ai-aggregator-delivery
description: >-
  AI Aggregator（Caddy + New API + CPA/CLIProxyAPI + CodeAgent CLI）架构规范、选型对比（vs Sub2API）、
  最小资源容量规划、账号隔离矩阵与安全交付指南。涵盖部署模式（独立/嵌入）、单实例单账号模型、Caddy 双层认证、
  模型稳定别名与原生协议保留、Vault KV 凭据路径与 CAS 回写、GitOps 与 Ansible 对账约束、上线校验与排障检查。
  当涉及 AI Aggregator、New API、Sub2API、CPA 部署、资源评估或账号矩阵配置时激活。
---

# AI Aggregator 架构规范与安全交付运维指南

涵盖 Caddy 网关、New API 调度分发、CPA（CLIProxyAPI）协议适配与 CodeAgent CLI 账号执行层的全链路架构标准、技术选型裁决与落地规范。

---

## 核心架构原则：元数据与凭据分离

> [!IMPORTANT]
> **绝对准则：账号矩阵元数据在 Git，账号认证材料在 Vault！**
> GitOps 仓库仅声明拓扑、节点引用、账号别名与端口；严禁任何 Token、API Key、OAuth bundle 或明文凭据进入 Git、CI Artifact、日志或 systemd unit。

```
 [ 客户端 (IDE / SDK / 终端工具) ]
           │
           │ HTTPS (:443) / IP 白名单 / 设备级 Key (sk-device-xxx)
           ▼
   [ Caddy 网关 (:443) ]
           │
           │ 127.0.0.1 内部转发 (API 直通 Bearer / Console 叠加 Basic Auth)
           ▼
  [ New API (:3000) ] ── (Token 校验 / 模型稳定映射 / 统一日志 / SQLite 状态)
           │
           │ 私网 / 加密隧道 / 本机 loopback (禁止公网暴露)
           ├── CPA Codex 逻辑 Channel (:8317)       ── tmpfs 认证 ──► OpenAI / Codex 账号池 (A/B/C)
           ├── CPA Claude Code 逻辑 Channel (:8318) ── tmpfs 认证 ──► Anthropic / Claude 账号池 (A/B)
           └── CPA Grok 逻辑 Channel (:8319)        ── tmpfs 认证 ──► xAI / Grok 账号池 (A/B)
```

---

## 一、技术选型全景对比：Sub2API vs CPA + New API

| 维度 | New API (独立) | Sub2API | CPA + New API (三件套) |
| :--- | :--- | :--- | :--- |
| **核心定位** | 通用 LLM API Gateway | 订阅账号池 + 垂直网关一体机 | 账号/OAuth 适配器 + 通用 API Gateway |
| **架构范式** | 单层网关 | **单体一体化** (All-in-One) | **分层解耦** (Adapter + Gateway) |
| **网络调用链路** | 客户端 → New API → 上游 | 客户端 → Sub2API → 上游 (少 1 跳) | 客户端 → New API → CPA → 上游 |
| **订阅账号池化** | ⭐⭐⭐ (需借助 Channel/第三方) | ⭐⭐⭐⭐⭐ (原生设计核心) | ⭐⭐⭐⭐ (由 CPA 账号池承载) |
| **Sticky Session / 429 调度** | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ (原生智能调度与熔断) | ⭐⭐⭐⭐ (依赖 CPA 内部策略) |
| **多 Provider / API 接入** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ (任意扩展 Adapter/API) |
| **模型协议完整度** | ⭐⭐⭐⭐⭐ (Chat/Responses/Messages) | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ (完整保留上游协议特性) |
| **运维与故障定位** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ (单组件极简) | ⭐⭐⭐ (分层排查，需厘清各层边界) |
| **长期演进弹性** | ⭐⭐⭐⭐ | ⭐⭐⭐ (强耦合订阅池逻辑) | ⭐⭐⭐⭐⭐ (随时平滑替换 CPA 或接入外部 API) |

### 选型裁决建议
1. **个人 / 小团队自用订阅资源整合**: **Sub2API > CPA + New API**。Domain Model 高度契合，链路更短，运维开销极低。
2. **长期演化 / 多来源统一 AI 基础设施**: **CPA + New API > Sub2API**。关注点分离，Adapter（CPA）与 Gateway（New API）清晰解耦，后续可无缝接入自建模型、外部商用 API 或更换适配器。
3. **纯商用 API Key 汇聚与转售**: **New API 单独使用**，无需引入 CPA 或 Sub2API。

---

## 二、最小部署资源与容量规划 (Capacity Planning)

### 1. 组件级资源开销基线
| 组件 | CPU 预留 | 内存预留 | 磁盘占用 | 关键说明 |
| :--- | :--- | :--- | :--- | :--- |
| **Caddy** | 0.1–0.3 核 | 30–80 MB | 极少 | 仅做 TLS、IP 白名单与反向代理，开销极低 |
| **New API** | 0.5–1 核 | 150–400 MB | 1–5 GB (SQLite) | v1 单节点使用内置 SQLite，无需外置 DB |
| **单个 CPA 实例** | 0.3–1 核 | 100–300 MB | 100–500 MB | 纯协议适配层开销轻量，OAuth 状态暂存 |
| **CodeAgent CLI** | 0.5–2 核 | 200–800 MB | 1–5 GB (缓存) | 运行时主要资源消耗者（依赖解析、代码索引、缓存） |
| **系统与日志余量**| 1 核 | 1–2 GB | 5–10 GB | 保障 OS 稳定、监控探针与轮转日志安全 |

### 2. 节点规格推荐
- **最低可运行配置 (2 vCPU / 4 GB RAM / 40 GB SSD)**:
  - 承载：Caddy + New API + **1 个 CPA 实例** (如 Codex CLI + GPT 账号)
- **推荐全能配置 (4 vCPU / 8 GB RAM / 80 GB SSD)**:
  - 承载：Caddy + New API + **3 个 CPA 实例** (Codex + Claude Code + Grok)
- **多实例横向扩展规则**:
  - 每增加 1 个 CPA + CodeAgent CLI 实例，追加预留：`+1 vCPU`、`+512 MB 至 1 GB RAM`、`+5 GB SSD`
  - 1 实例: 2C4G | 3 实例: 4C8G | 5–6 实例: 6C12G 或 8C16G

### 3. 资源硬约束与注意事项
1. **构建与运行分离**: 编译 New API 和 CPA 时应在 CI 或 4C8G 以上构建机完成，生产节点仅部署校验过 SHA-256 的原生二进制。
2. **瓶颈定性**: 运行时最消耗资源的是 Agent CLI 的本地缓存、代码解析并发和运行日志，并非 Caddy 或 CPA 本身。
3. **日志与审计**: 禁止在日志中记录 HTTP Request Body 或 `Authorization` Token；日志文件必须配置轮转和最大尺寸硬限制。

---

## 三、部署拓扑与网络安全分层 (Topology & Hardening)

### 1. 宿主机网络边界收敛
宿主机执行 `ss -lntp`，**理想状态仅允许**：
- `0.0.0.0:22` (SSH 受控)
- `0.0.0.0:80` (HTTP 跳转)
- `0.0.0.0:443` (Caddy HTTPS 唯一入口)
- **严禁暴露**: `0.0.0.0:3000` (New API) ❌, `0.0.0.0:8317-8319` (CPA) ❌。必须严格绑定 `127.0.0.1` 或加密私网/WireGuard。

### 2. Caddy 双层认证机制
- **API 路径 (`/v1/*`, `/v1beta/*`)**:
  - 直接反向代理到 New API `:3000`，由 New API 进行 Bearer Key 鉴权。
- **管理后台 (`/`, `/console/*`)**:
  - 在 Caddy 层叠加 **Basic Auth**，然后再反代至 New API 控制台，形成 **Caddy Basic Auth + New API Admin Login** 双层防御。
  - Caddyfile 规范示例：
    ```caddy
    ai.example.com {
        @api path /v1/* /v1beta/*
        handle @api {
            reverse_proxy 127.0.0.1:3000
        }
        handle {
            basic_auth {
                admin $2a$14$xxxxxxxxxxxxxxxxxxxxxxxxxxxx
            }
            reverse_proxy 127.0.0.1:3000
        }
        header {
            Strict-Transport-Security "max-age=31536000"
            X-Content-Type-Options "nosniff"
            X-Frame-Options "DENY"
            Referrer-Policy "no-referrer"
        }
    }
    ```

### 3. CPA Management API 安全关闭
- CPA 默认暴露的 `/v0/management` 必须彻底禁用公网访问：
  ```yaml
  remote-management:
    allow-remote: false
    secret-key: "" # 为空且不配置密码，彻底关闭公开管理接口
  ```
- 账号维护与 OAuth 登录必须通过 SSH 登录节点或建立临时本地端口映射执行，不暴露任何 Web 管理入口。

---

## 四、多账号池与路由治理最佳实践 (Routing & Governance)

### 1. 单层调度原则（收敛在 CPA）
- **避免双层 Scheduler 混乱**:
  - CPA 原生支持 Codex/Claude/Grok 的多账号轮询与池化管理。
  - **严禁**在 New API 中为每个底层账号建立独立 Channel（会导致两层调度器竞态与重试风暴）。
  - **正确设计**: 账号池由 CPA 全权管理；New API 仅建立 3 个逻辑 Channel：
    - `CPA-Codex` ──► `http://127.0.0.1:8317`
    - `CPA-Claude` ──► `http://127.0.0.1:8318`
    - `CPA-Grok` ──► `http://127.0.0.1:8319`
  - 好处：New API 日志按模型类别清晰可见，耗时与上游状态一目了然，底层账号变更完全内聚于 CPA。

### 2. 模型稳定别名抽象 (Model Mapping)
- 客户端绝不直连具体服务商的易变底层模型名，而是在 New API 建立稳定映射层：
  - 客户端请求 `codex-main` ──► 映射为底层当前最新的 `gpt-5.x`
  - 客户端请求 `claude-main` ──► 映射为底层当前最新的 `claude-3-7-sonnet`
  - 客户端请求 `grok-main` ──► 映射为底层当前最新的 `grok-3`
- 当上游模型迭代时，只需修改 New API / CPA 映射表，所有客户端和 IDE 无需更新任何配置。

### 3. 原生协议全量保留
- **拒绝强行将所有请求压缩为 `/v1/chat/completions`**:
  - 保留 `/v1/responses`：满足 OpenAI/Codex 原生推理、thinking 过程与高级工具调用。
  - 保留 `/v1/messages`：满足 Claude 原生上下文协议与客户端最佳体验。
  - 保留 `/v1/models`：供客户端自动发现能力。

### 4. 设备级 API Key 隔离策略
- 严禁全局共用单一 Master Key。必须按设备和终端独立派发：
  - `sk-macbook-xxxxx` (开发主机)
  - `sk-desktop-xxxxx` (工控/台式机)
  - `sk-opencode-xxxxx` (IDE 插件)
- 单设备密钥泄露或设备丢失时，可在 New API 瞬间单独吊销，无需重置全量客户端。

---

## 五、账号矩阵与 Vault 凭据平面 (Vault Plane)

### 1. GitOps 账号矩阵（非敏感声明）
```yaml
ai_aggregator_accounts:
  - node: edge-node-01.example.com
    instance: codex-gpt-01
    provider: openai
    cli: codex
    model_family: gpt
    listen_port: 8317
    vault_alias: codex-gpt-01

  - node: edge-node-01.example.com
    instance: claude-code-01
    provider: anthropic
    cli: claude-code
    model_family: claude
    listen_port: 8318
    vault_alias: claude-code-01

  - node: edge-node-01.example.com
    instance: grok-01
    provider: xai
    cli: grok
    model_family: grok
    listen_port: 8319
    vault_alias: grok-01
```

### 2. Vault KV v2 路径与内容规范
Vault API: `https://vault.example.com` (KV v2 挂载于 `kv/data/...`)

| 路径规范 | 关键字段说明 | 安全与生命周期 |
| :--- | :--- | :--- |
| `kv/<env>/ai-aggregator/gateway` | `session_secret`, `crypto_secret` | New API 会话加密与敏感字段混淆 |
| `kv/<env>/ai-aggregator/accounts/<alias>` | `oauth_bundle`, `refresh_token`, `expires_at` | 完整认证 JSON；单文件持久化，避免格式损毁 |
| `kv/<env>/ai-aggregator/instances/<id>` | `channel_token` | New API -> CPA 专用的内部通讯凭据 |
| `kv/<env>/ai-aggregator/clients/<client-id>` | `client_token` | 外部客户端接入 Token（白名单 + Token 双校验） |
| `kv/<env>/ai-aggregator/bootstrap` | `bootstrap_admin_password` | 仅首次初始化使用，完成后立即吊销或清空 |

### 3. 凭据隔离与单写者 CAS 约束
1. **最小权限**: 每个 CPA 实例专属身份只能读取属于其 `accounts/<alias>` 的路径，禁止通配读取全部账号。
2. **运行时存储**: 凭据落地仅允许在 `/run/ai-aggregator/` 等受限 `tmpfs` 内存文件系统中暂存，文件属主 `ai-aggregator`，权限 `0700`；严禁落盘持久目录。
3. **OAuth 刷新单写者**:
   - Vault Agent **不负责**刷新 Provider OAuth。
   - 由 CPA / 独立同步器与提供方握手刷新，并采用 Vault KV CAS (Check-And-Set) 写回新版本。
   - 若发生 CAS 冲突或 Vault 异常，立即告警并冻结，防止以旧覆盖新。
   - 同一 Provider 账号严禁在两个节点同时激活。

---

## 六、四仓库协作与流水线闭环 (Delivery Pipeline)

### 1. 仓库职责与事实源
| 仓库角色 | 典型路径 | 核心职责 |
| :--- | :--- | :--- |
| **ADR / Knowledge 仓库** | `docs/architecture/ai-aggregator-v1-architecture-and-delivery.md` | 架构决策记录 (ADR) 与运行手册事实源 |
| **GitOps 仓库** | `topology/<env>/selfhost/ai-aggregator.yaml` | 非敏感期望状态（默认 `enabled: false`，空白名单防误跑） |
| **Playbooks 仓库** | `deploy-ai-aggregator-v1.yml` / `roles/ai_aggregator_v1` | Ansible 幂等对账、systemd/Caddy 模板渲染与前置检查 |
| **CI/CD Orchestrator 仓库** | `.github/workflows/ai-aggregator-v1.yml`, `validate_ai_aggregator_manifest.py` | 静态检查、OIDC 换权、端到端验证与切流编排 |

### 2. 交付生命周期阶段
```
[ 1. PR 静态校验 ] ──► [ 2. Plan ] ──► [ 3. Preflight 资源探针 ] ──► [ 4. Build 制品校验 ]
        │
        ▼
[ 5. Stage 无密钥渲染 ] ──► [ 6. Bootstrap 临时认证注入 ] ──► [ 7. Activate 服务启动 ]
        │
        ▼
[ 8. Verify 端到端验收 ] ──► [ 9. Cutover 流量切换 ] ──► [ 10. Rollback 回滚预案 ]
```

- **Stage 阶段防呆**: GitOps 未启用 (`enabled: false`)、IP 白名单为空、制品缺少 SHA-256 校验和、或 New API 启动命令未固定 loopback 时，Stage 必须直接阻断。
- **Activate 顺序**: Vault 凭据注入 tmpfs 就绪 ──► CPA 实例启动并健康 ──► New API 启动并绑定 127.0.0.1 ──► Caddy validate 检查通过并 reload。

---

## 七、上线排障与验收清单 (Acceptance Checklist)

- [ ] **网络不可达**: 公网直接访问 `:3000` (New API) 或 `:8317-8319` (CPA) 必须超时或拒绝连接。
- [ ] **白名单有效性**: 非白名单 IP 访问 Caddy `:443` 返回 `403 Forbidden`；伪造 `X-Forwarded-For` 头无效。
- [ ] **Caddy 双层防御**: 访问后台控制台触发 Basic Auth 弹窗；输入正确凭据后方可进入 New API 登录页。
- [ ] **Token 鉴权**: 白名单内 IP 缺少或使用错误 Bearer Token 时返回 `401 Unauthorized`；有效 Token 正常响应。
- [ ] **模型别名与原生协议**: 请求 `codex-main`、`claude-main` 正常路由；`/v1/responses` 与 `/v1/messages` SSE 流式交互与 Tool Calling 验证通过。
- [ ] **单层调度验证**: 模拟多次并发请求，CPA 内部多账号正常轮询，New API 仅感知单一 Channel，日志无调度冲突报错。
- [ ] **故障隔离**: 模拟单个 CPA 进程停止 (`systemctl stop cliproxyapi@codex-gpt-01`)，仅该模型 Channel 返回上游不可用，其余 Provider 与 New API 正常运转。
- [ ] **凭据无盘残留**: 检查持久盘 `/var/lib`、systemd unit、环境文件及日志，确认不存在任何明文 Token / OAuth 凭据。
- [ ] **一键回滚**: 触发回滚指令后，客户端流量迅速切回备用链路，版本和数据状态保持一致。

---

## 八、云原生无服务器（Serverless Multi-Cloud）目标架构

面向非 CPA 节点的云端演进最佳实践：**前端及分发全量 Serverless 化，CPA 保持独立 VPS 账号执行层**。

### 1. 架构拓扑分工
- **Cloudflare Pages**: 托管"Token 配额分析"交互式控制台（SPA 静态单页应用），全球 CDN 分发，秒级载入，零运维。
- **Cloudflare Workers**: 边缘路由与前置鉴权，负责设备级 Key 格式预检、速率限制（Rate Limiting）及 CORS。
- **GCP Cloud Run**: 容器化运行 New API 统一网关，支持自动缩容至 0 实例（Scale-to-Zero），闲置零计费；原生托管 HTTPS 与 Secret Manager。
- **Supabase Cloud (Free Tier)**: 托管 PostgreSQL，自带连接池（PgBouncer），替代单机 SQLite；内置 RLS 与 REST API，前端控制台可安全直连拉取 Token 配额及用量趋势。
- **独立 VPS / Spot 实例上的 CPA**: 保留作为纯粹的内网上游 Provider Adapter，承载 OAuth 握手、tmpfs 凭据注入与 CAS 回写，对公网完全不可见。

---

## 九、总体架构设计：两平面与双引擎映射

```
                                     [ 用户终端 (IDE / Web / 开发者) ]
                                                    │
                                                    │ HTTPS: https://ai.example.com
                                                    ▼
                     ┌─────────────────────────────────────────────────────────────┐
                     │                 Cloudflare 边缘分流引擎                     │
                     │  - Cloudflare Pages: 托管 "Token 配额分析" 前端 Web 控制台     │
                     │  - Cloudflare Workers: 边缘 API 网关、Key 预检、缓存、速率限制  │
                     └──────────────────────────────┬──────────────────────────────┘
                                                    │ mTLS / 内部签名
                                                    ▼
                     ┌─────────────────────────────────────────────────────────────┐
                     │              GCP Cloud Run (Serverless Gateway)             │
                     │  - 运行 New API (容器化)，支持自动缩容至 0 (Scale to zero)   │
                     │  - 模型稳定别名映射 (codex-main, claude-main, grok-main)    │
                     │  - 协议原生转发 (/v1/responses, /v1/messages, /v1/chat)     │
                     │  - 凭据集成：Cloud Secret Manager / Vault                   │
                     └───────────────┬─────────────────────────────┬───────────────┘
                                     │                             │
                                     │ PostgreSQL 连接池            │ WireGuard / 加密私网隧道
                                     ▼                             ▼
   ┌───────────────────────────────────────────────┐     ┌─────────────────────────────────────┐
   │         Supabase Cloud (Free Tier)            │     │       VPS 账号执行引擎 (CPA)         │
   │  - 托管 PostgreSQL 数据库 (替代本地 SQLite)      │     │  - 必须常驻 VPS (账号执行层)         │
   │  - Token 配额、7 天滚动用量、缓存命中时序分析     │     │  - 1:1:1:1 账号隔离 (单实例单账号)   │
   │  - Row Level Security (RLS) & REST API        │     │  - tmpfs 认证注入 + Vault CAS 刷新  │
   │  - 为 Cloudflare Pages 前端直接提供用量查询   │     │  - CPA 仅内网绑定，对外零暴露        │
   └───────────────────────────────────────────────┘     └─────────────────────────────────────┘
```

- **两平面矩阵**：
  - **声明平面 (GitOps)**：定义拓扑期望状态、节点引用、监听端口、模型别名映射与制品校验和；绝对严禁任何敏感凭据入库。
  - **凭据平面 (Vault)**：托管全部 OAuth 原生 JSON 包、内部通讯令牌、数据库连接串；受控 tmpfs 注入，单写者 CAS 刷新。
- **双引擎映射**：
  - **边缘调度路由引擎**：Cloudflare Pages (前端看板) + Cloudflare Workers (边缘网关) + GCP Cloud Run / VPS Caddy (New API 网关)。
  - **账号适配执行引擎**：VPS / Spot 实例上的 CLIProxyAPI (CPA) + CodeAgent CLI，1:1:1:1 实例隔离。

---

## 十、跨仓库交付验证门禁

任何新增实例或变更路由配置前，必须跨仓库逐项通过以下静态与动态门禁：
1. **CI/CD Orchestrator 校验**：manifest schema、模型别名映射与 SHA-256 制品校验通过。
2. **GitOps 安全审计**：secret scanner（如 gitleaks）零命中，confirm `enabled: false` 防误跑默认值完整。
3. **Playbooks 幂等校验**：Ansible `--syntax-check` 与 `--check` diff 通过，所有凭据任务强制 `no_log: true`。
4. **前端配额看板联动**：配额聚合视图（5h/7d 额度、缓存命中率、模型占比与推理等级）与 RLS 策略联调通过。
