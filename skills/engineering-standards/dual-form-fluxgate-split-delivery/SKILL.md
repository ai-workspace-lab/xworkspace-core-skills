---
name: dual-form-fluxgate-split-delivery
description: >-
  Web SaaS 非核心业务从核心 IAM 剥离并按「Serverless Edge Worker Free 优先 + Go 冷备（replicas: 0）」双形态交付、
  通过 Ingress 命名空间内独立边缘网关（Fluxgate）协同 Traefik Ingress 进行混合调度的完整工程规范与避坑手册。
  涵盖服务拆分准入判定、双形态仓库骨架、Workers Free（Durable Objects SQLite / KV）、Vault OIDC 最小凭据边界、
  TraefikService ClusterIP failover 约束与 Kubernetes/K3s GitOps 落地清单。当拆分新非核心微服务、接入 Cloudflare Worker
  或扩展 hybrid_proxy 路由时激活。
---

# 非核心服务双形态拆分与 Fluxgate 混合调度交付规范

本 Skill 定义 Web SaaS 非核心业务从核心身份/IAM 单体剥离后的标准化双形态架构：**Edge Worker Free 承载日常 100% 流量，集群内 Go 冷备以 `replicas: 0` 常驻声明实现零日常内存开销与一键应急接管**。

---

## 一、拆分边界与准入决策矩阵

| 业务域分类 | 接入入口 | 运行形态 | 典型服务示例 |
| :--- | :--- | :--- | :--- |
| **核心强一致域 / 反自环通道 / SSE** | `traefik-ingress` **直连**（不经过 Fluxgate） | K3s/K8s Go 常驻 Pod（Flagger Canary） | 核心认证 IAM（登录/OAuth/MFA/JWKS/订阅计费/事务邮件）、主控制台、内容服务、Vault、SSE 事件流、直连源站管理域名 |
| **边缘 / 低频 / 读多写少或局部状态域** | `traefik-ingress -> fluxgate`（`TraefikService` failover） | **CF Worker Free 优先（`weight 100`）+ Go 冷备 Deployment（`replicas: 0`, `weight 0`, `role fallback`）** | 公共配置分发、任务会话编排、轻量 Profile 桥接、读多写少或可边缘缓存的网关接口 |
| **需原生 TCP 长连接 / SMTP 服务** | `traefik-ingress` 直连（或独立 Go 服务） | **纯 Go 微服务（不开 CF Worker）** | 营销/批量邮件服务（强依赖 SMTP 587/465） |

> [!IMPORTANT]
> **核心铁律**：
> 1. **Fluxgate 是增强插件，绝不替代 `traefik-ingress`**：Fluxgate 作为独立 `HelmRelease` 部署于 `<ingress-namespace>`，通过 `TraefikService` (`spec.failover`) 挂载高优先级 `IngressRoute`（如 `priority: 250`）；一旦 Fluxgate 未部署、缩容或返回 `502-504`，Traefik 自动直落源站，`traefik-ingress` 保持 100% 独立工作。
> 2. **Go 冷备默认 `replicas: 0`**：在低内存单机 K3s（如 `4Gi` 无 Swap）上日常零内存占用；仅在 Worker 配额耗尽或应急回切时执行 `kubectl scale --replicas=1` 与 GitOps 调权接管。

---

## 二、安全与凭据红线（Vault KV 严格边界）

1. **Vault KV 只加载敏感凭据**：
   - 边缘平台 API 凭据（如 `kv/data/<env>/serverless/<provider>` 下的 `CLOUDFLARE_ACCOUNT_ID`、`CLOUDFLARE_API_TOKEN`）以及敏感上游鉴权 Token 存入 Vault KV；
   - **流量权重（`100`/`0`、`80`/`20`）、域名路由、限流预算与冷备副本数严禁存入 Vault KV**，统一由 GitOps（`Fluxgatefile` / Helm `ConfigMap` + 5s `ArcSwap` 热重载）声明管理（Fluxgate 解析器硬性拒绝 `{vault.*}` 出现在 `weight` 字段）。
2. **新服务独立最小权限 Vault OIDC 角色**：
   - 在 `<vault-host>` 注册策略与角色 `github-actions-<service>-<env>`（`bound_audiences: ["vault"]`、`bound_claims_type: "glob"`，绑定 `repository`、`ref: ["refs/heads/main"]`、`job_workflow_ref`），仅允许读取所需的 `kv/data/<env>/serverless/<provider>` 与 `kv/metadata/<env>/serverless/<provider>`；
   - 同步向 `<gitops-repo>` 提交 `security/vault/policies/github-actions-<service>-<env>.yaml` 与 `security/vault/roles/github-actions-<service>-<env>.yaml`（纯 YAML，禁止 `.json` 或 `kind: Secret`）。
3. **跨服务离线鉴权**：
   - 拆分后的服务（无论 Go 版还是 CF Worker TS 版）统一拉取 `https://<auth-domain>/.well-known/jwks.json`（集群内 Go 可用 `http://<auth-service>.<app-namespace>.svc.cluster.local:80/.well-known/jwks.json`）做 Ed25519 / RS256 离线验签，不再耦合核心 IAM 用户会话表。

---

## 三、标准双形态微服务仓库模板（`<org>/<service>`）

新建独立仓库时按以下标准目录落地：

```text
<svc>/
├── cmd/<svc>/main.go                     # Go 1.25 冷备服务入口，监听 PORT (默认 8080)
├── internal/...                          # 业务 handler、JWKS 离线验签、可选 PG/内存存储 + 单元测试
├── Dockerfile                            # golang:1.25-bookworm -> gcr.io/distroless/static-debian12:nonroot (CGO_ENABLED=0)
├── workers/<svc>-edge/
│   ├── wrangler.toml                     # compatibility_date = "2025-11-01"，按需声明 Durable Objects SQLite
│   ├── package.json & package-lock.json  # Hono + TypeScript + Vitest/Node test
│   ├── src/index.ts                      # 路由实现 + Web Crypto JWKS 验签 + /healthz & /readyz
│   └── test/                             # 契约与路由单测
└── .github/workflows/ci.yml              # 4-job 流水线: test -> container, worker-ts -> deploy-worker
```

### Cloudflare Workers Free 状态选型指引
- **无状态/只读配置**：使用 Hono + `Cache-Control` / Edge Cache API，无需外部存储。
- **有状态会话 / 租约 / Profile**：优先使用 **Cloudflare Workers Free SQLite Durable Objects**（`wrangler.toml` 配置 `[[durable_objects.bindings]]` + `[[migrations]] new_sqlite_classes = ["..."]`），免去内网 PostgreSQL Tunnel 依赖即可在 Free 配额内稳定运行。
- **必须共享集群 PostgreSQL**：经专用加密隧道（如 `cloudflared` + Hyperdrive）连接，并严格遵守防自环约束（边缘代理/节点引导请求直连 `<direct-origin-domain>`，不经过会触发自环的混合通道）。

---

## 四、GitOps、Flux 与 Traefik + Fluxgate 协同配置规范

### 1. 冷备 Go Deployment（`<gitops-repo>/services/<prod-cluster>/<app-namespace>/`）
- 在冷备工作负载清单（如 `noncore-standby-workloads.yaml`）追加对应 `Deployment` 与 `Service`（`ClusterIP`, `80 -> 8080`）：
  - `replicas: 0`（必须显式设 0）
  - `image`: 必须使用完整 `@sha256:...` 不可变摘要（由 `container` Job 输出）
  - 声明 `/healthz` 与 `/readyz` 探针，非 root 安全上下文（`runAsNonRoot: true`, `drop: ["ALL"]`）

### 2. Fluxgate `Fluxgatefile` 配置约束（`<ingress-namespace>/fluxgate-helmrelease.yaml`）
- **必须保留通配符 `*` 探活站点块**（否则 kubelet Pod IP 探针会因 `Host` 不匹配返回 `404` 引发无限重启）：
  ```caddyfile
  * {
      @probe_health path /healthz
      handle @probe_health {
          respond "ok" 200
      }
  }
  ```
- **ConfigMap 挂载禁设 `subPath`**：必须将 ConfigMap 作为 `/etc/fluxgate` 目录整体挂载，否则 kubelet 原子更新后 Fluxgate 5s `file_watch` 无法感知变更。
- **每个非核心服务使用独立 `hybrid_proxy` 块**：
  - `cf_worker`：`weight 100`、`rewrite_host <worker>.workers.dev`、`header_up X-Forwarded-By fluxgate-hybrid`、`daily_budget 85000`
  - `go_origin`：`weight 0`、`role fallback`、`http://<app-prefix>-<svc>.<app-namespace>.svc.cluster.local:80`

### 3. Traefik v3 `TraefikService` 关键限制（避坑！）
- **`ClusterIP` Service 严禁配置 `spec.failover.service.healthCheck`**：Traefik v3 KubernetesCRD 仅允许对 `ExternalName` Service 配置主动 `healthCheck`；对 `ClusterIP` 配置会导致 `healthCheck allowed only for ExternalName services` 错误并使整条路由回退或 404。Kubernetes 原生 `readinessProbe` 会自动摘除异常 Pod，Traefik `spec.failover` 只需配置 `service`、`fallback` 与 `errors.status: ["502-504"]` 即可。

---

## 五、交付验证清单（四步必检）

1. **GitOps 门禁**：`kubectl kustomize` 渲染零报错；`Validate Release PR`（YAML-only + 密钥扫描）全绿合并。
2. **冷备资源核验**：`kubectl -n <app-namespace> get deploy` 确认冷备服务均呈 `0/0` 状态，节点无多余内存开销。
3. **Fluxgate 与 Traefik 无报错**：`HelmRelease/fluxgate` `Ready=True`；Pod 日志确认 `Hot-reload (file_watch) applied`；`traefik-ingress` 日志无 `Error while building TraefikService`。
4. **公网穿透与直连验证**：
   - 经 `https://<auth-domain>/<noncore-path>` 实测返回预期状态码，且响应头同时存在 **`x-fluxgate-upstream: cf_worker`**（生产端到端走通 `traefik -> fluxgate -> CF Worker`）与 Cloudflare `cf-ray`；
   - 核心接口（如 `/.well-known/jwks.json`）保持直接由 `traefik-ingress -> <auth-service>` 响应（无 `x-fluxgate-upstream` 头）。

---

## 六、已知 CI/CD 构建优化经验
- **多架构 Rust 镜像**：禁止在 GitHub Actions `ubuntu-latest` 下使用 QEMU 跨架构编译 Cargo/OpenSSL；应先在原生 `ubuntu-latest`（`amd64`）与 `ubuntu-24.04-arm`（`arm64`）分别编出二进制 Artifact，再用 `Dockerfile.release`（`FROM --platform=$TARGETPLATFORM ubuntu:24.04`，与 Runner `glibc 2.39` 对齐）拼装多架构镜像，将构建耗时从 40 分钟以上压至 ~1 分钟。
- **GHCR 包可见性**：目标集群若默认匿名拉取公开镜像与 OCI Chart，且组织策略禁止 Public 包，须先在组织 Settings -> Packages 启用 Public 或在集群配置 `imagePullSecrets` / `OCIRepository.spec.secretRef`。
