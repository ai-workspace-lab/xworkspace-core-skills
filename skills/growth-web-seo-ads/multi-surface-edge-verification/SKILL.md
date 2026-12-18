---
name: multi-surface-edge-verification
description: >-
  多入口生产发布与双通道验收排障规范：覆盖隔离 worktree 开发、GHCR 不可变镜像 Digest 晋级、GitOps + Flagger Canary 渐进发布、
  Pod 内直连 vs 公网 Nginx / Cloudflare OpenNext Worker 边缘剥离对照定位、DNS-Only 与代理域名诊断边界，以及 curl + 外部扫描器 + CUA 面板三重验收闭环。
---

# 多入口生产发布与双通道边缘验收排障规范

本技能沉淀在混合架构（自建 K3s + Nginx/Ingress + Cloudflare 边缘/OpenNext Worker）中，执行从代码合入到线上验收全链路的标准化验证与快速排障方法，避免“源站已上线但公网/扫描器仍 404 或丢响应头”的隐蔽故障。

---

## 一、标准不可变发布闭环（Worktree → GHCR Digest → GitOps Canary）

1. **隔离开发与合并**：
   - 严禁在存在未提交改动的主检出目录直接修改；始终从最新 `origin/main` 切出干净 `git worktree` 开发并跑通 `typecheck`、单测与构建。
   - PR 全部 CI 变绿后使用 `gh pr merge <PR> --squash --delete-branch` 合并。
2. **不可变 Tag 与 Digest 锁定**：
   - 基于合并后的 `origin/main` 创建并推送 Annotated Release Tag，等待构建流水线完成。
   - 使用 `docker buildx imagetools inspect <image>:<tag>` 获取精确多架构 manifest `@sha256:<digest>`。
3. **GitOps 晋级与 Flagger Canary 观察**：
   - 在干净 GitOps worktree 更新目标环境 `helmrelease.yaml`（同时更新环境变量与镜像字段中的 `tag@sha256:digest`），提 PR 并合并。
   - 在目标集群触发 `flux reconcile source git` → `flux reconcile kustomization` → `flux reconcile helmrelease`，观察 `kubectl get canary` 直至状态由 `Progressing` / `Promoting` 进入 **`Succeeded`**。

---

## 二、双通道对照排障法（源站 Pod 直连 vs 公网入口）

当公网探针或外部诊断工具（如 `isitagentready.com`、Cloudflare Diagnostics）报错，但 Canary 已显示 `Succeeded` 时，**第一时间做双通道对照**：

### 1. 通道 A：源站 Pod 内直连（验证应用代码本身）
在 K3s 主 Pod 内直接请求 `http://127.0.0.1:<port>` 并注入 `x-forwarded-host`：
```bash
kubectl exec -n <namespace> <primary-pod> -- node -e '
  (async () => {
    for (const host of ["example.com", "www.platform.example"]) {
      const r = await fetch("http://127.0.0.1:3000/", {
        headers: { "x-forwarded-host": host, "accept": "text/markdown" }
      });
      console.log(host, r.status, r.headers.get("content-type"), "vary=", r.headers.get("vary"), "link=", r.headers.get("link"));
    }
  })();
'
```
- **若 Pod 内返回 `200 text/markdown` + 完整 `Link` / `Vary` 头，但公网返回 `text/html` 且缺失 `Link`**：证明应用代码无误，问题出在**边缘反代/缓存层**（例如 Nginx 对 `/` 开启了未区分 `Accept` 的代理缓存，或静态缓存/改写剥离了 `Link` 响应头）。

### 2. 通道 B：公网 HTTP 响应头与 DNS 归属探测
```bash
dig +short <host> A
curl -sSI "https://<host>/" | grep -iE "^(HTTP/|server:|x-opennext:|x-frontend-route:|cf-cache-status:|vary:|link:)"
curl -sS -D - -o /dev/null -H "Accept: text/markdown" "https://<host>/" | grep -iE "^(HTTP/|content-type:|vary:|x-markdown-tokens:|content-signal:)"
```

### 3. 三类高频根因速查表

| 实测特征 | 根因定位 | 标准处置方向 |
| :--- | :--- | :--- |
| 公网响应含 `x-opennext: 1` / `x-frontend-route: ssr-public`，新端点全 `404`，而 K3s Pod 内全 `200` | 该域名流量实际由独立的 **Cloudflare OpenNext Worker** 承接，未随 K3s HelmRelease 同步部署 | 触发对应 Serverless / OpenNext Worker 重新部署，或在拓扑确认后统一路由入口 |
| 公网 `server: nginx/...`，`/.well-known/*` 全 `200`，唯独 `/` 对 `Accept: text/markdown` 返回 `text/html` 且无 `Link` 头 | 边缘 Nginx 对根路径 `/` 命中静态/代理缓存，未将 `Accept` 纳入 Cache Key 或剥离了动态响应头 | 在 Nginx 配置 `proxy_cache_bypass` / `Vary: Accept` 与 `Accept` Cache Key，透传 `Link` 头 |
| 子域名未出现在 Cloudflare Diagnostics 主机名下拉列表中（强传 `?hostname=` 自动回退根域） | `dig +short` 显示该子域为 **DNS-Only（灰云）** 直连源站 IP，未经过 Cloudflare 橙云代理 | 使用同源开放扫描 API（`POST https://isitagentready.com/api/scan`）+ 公网 `curl` 完成等效验收；仅在明确需要边缘代理时评估切橙云 |

---

## 三、三重验收闭环（缺一不可）

1. **源站 + 公网 `curl` 矩阵**：覆盖 `/`（默认 HTML 与 `Accept: text/markdown`）、`/robots.txt`、`/sitemap.xml`、`/auth.md` 及全部 `/.well-known/*` 端点。
2. **第三方开放 API 扫描**：`POST https://isitagentready.com/api/scan` 自动化拉取全量 JSON 状态，覆盖 DNS-Only 子域。
3. **可视化面板复核（可选 CUA）**：通过 `cua-driver` 在浏览器打开对应诊断页点击「重新扫描」，核对各层级得分并保留前后对比证据。
