# Web Agent Readiness 扫描输出报告模板（可自定义域名）

本模板用于将 `curl` 探针、`POST https://isitagentready.com/api/scan` 与可选 Cloudflare Agent Readiness Diagnostics（或同类扫描器）的结果，标准化输出为面向工程与增长团队的 **4 层 21 项全景评估 + 可执行 Sprint 拆解**。

> **使用约定**：将 `<TARGET_DOMAIN>`（如 `example.com` / `www.example.com`）与 `<AUTH_ORIGIN>`（如 `accounts.example.com`）替换为实际待评估域名；所有分数与状态必须基于实时 HTTP 探针或扫描器实测填写，严禁估算或补全未测字段。

---

## 一、Agent Readiness 21 项策略全景与 `<TARGET_DOMAIN>` 现状

> **扫描摘要**：`<TARGET_DOMAIN>`（如存在跳转则注明：`→ 重定向至 https://<CANONICAL_ORIGIN>`） · 总分/分项：`L1 <x>/5` · `L2 <y>/3` · `L3 <z>/8` · `Commerce <w>/5`

### 级别 1 · 快速优化（当前 `<x> / 5` 已完成，高 ROI 必补满）

| # | 策略项 | 当前状态 | 说明与现状分析 |
| :---: | :--- | :---: | :--- |
| 1 | `Markdown Negotiation`（供 Agents 使用的 Markdown） | ✅ / ❌ | `Accept: text/markdown` 实测返回 `text/markdown` 或 `text/html`。边缘自动转换开关通常需高阶 CDN 套餐；可在 Next.js / OpenNext / Worker 源站按 `Accept: text/markdown` 直接返回干净 Markdown + `x-markdown-tokens` + `Vary: Accept`，零套餐门槛通过。 |
| 2 | `robots.txt`（高影响力） | ✅ / ❌ | `/robots.txt` 返回 `200 text/plain`，含 RFC 9309 标准规则与 `Sitemap:` 声明。 |
| 3 | `Sitemap`（高影响力） | ✅ / ❌ | `/sitemap.xml` 返回 `200 application/xml`，`<loc>` 与当前 Canonical Origin 对齐。 |
| 4 | `AI Crawler Rules` | ✅ / ❌ | `robots.txt` 已显式声明并区分主流 AI 爬虫（搜索放行 / 训练或特定 UA 拦截），并与边缘 AI Crawl Control 同步。 |
| 5 | `Content Signals` | ✅ / ❌ | `robots.txt` 与/或 Markdown 响应头已声明 `Content-Signal: ai-train=no, search=yes, ai-input=yes`（或 `search=yes,ai-train=no,use=reference`）。 |

### 级别 2 · 技术基础（当前 `<y> / 3` 已完成，最值得优先落地）

| # | 策略项 | 当前状态 | 目标协议与实施要点 |
| :---: | :--- | :---: | :--- |
| 6 | `API Catalog` | ✅ / ❌ | **RFC 9727**：提供 `/.well-known/api-catalog`（`Content-Type: application/linkset+json`），以当前公开 Origin 为 `anchor` 列出公开 API 的 `service-desc`（OpenAPI/Agent Card）、`service-doc`（文档）与 `status` 端点。 |
| 7 | `Link Headers` | ✅ / ❌ | **RFC 8288**：检查首页 `Link` 响应头是否仅有静态资源 preload；需补充机器发现链接头：`</.well-known/api-catalog>; rel="api-catalog", </llms.txt>; rel="service-doc"; type="text/markdown", </auth.md>; rel="describedby"; type="text/markdown", </.well-known/agent-card.json>; rel="agent-card"` 等，并确保不被 Nginx/CDN 缓存剥离。 |
| 8 | `Auth.md` | ✅ / ❌ | 提供面向 AI Agent 的认证接入说明（`/auth.md`，并在 `llms.txt` / `Link` 头引用），说明如何通过 `<AUTH_ORIGIN>` 获取 OAuth / API Token、速率限制与沙箱端点（**严禁暴露任何凭据或内部接口**）。 |

### 级别 3 · 高级集成（当前 `<z> / 8` 已完成，按架构匹配度精选实施）

| # | 策略项 | 优先级 | 状态 | 协议 / 路径与适用性评估 |
| :---: | :--- | :---: | :---: | :--- |
| 9 | `OAuth Discovery` | `P1（强烈推荐）` | ✅ / ❌ | `/.well-known/oauth-authorization-server` / `/.well-known/openid-configuration`（RFC 8414 / OIDC 1.0），复用或代理 `<AUTH_ORIGIN>` 的 OIDC/OAuth 元数据。 |
| 10 | `OAuth Protected Resource` | `P1（强烈推荐）` | ✅ / ❌ | `/.well-known/oauth-protected-resource`（RFC 9728），声明 `resource`、`authorization_servers` 与公开 `scopes_supported`。 |
| 11 | `A2A Agent Card` | `P1（强烈推荐）` | ✅ / ❌ | `/.well-known/agent-card.json`（含 `supportedInterfaces`，可保留 `/.well-known/agent.json` 兼容别名），对外声明平台能力、技能与鉴权方式。 |
| 12 | `Skills Index` | `P1（强烈推荐）` | ✅ / ❌ | `/.well-known/agent-skills/index.json`（RFC v0.2.0，`$schema`: `discovery/0.2.0/schema.json`，`type`: `skill-md` / `archive`，含 `digest: "sha256:{hex}"`），映射公开技能索引。 |
| 13 | `MCP Server Card` | `P1（强烈推荐）` | ✅ / ❌ | `/.well-known/mcp/server-card.json`（SEP-1649），声明 `serverInfo`、传输协议（如 Streamable HTTP）`endpoint` 与 `capabilities`（`tools`, `resources`, `prompts`）。 |
| 14 | `WebMCP` | `P2（按需评估）` | ✅ / ❌ | 浏览器内工具声明（`navigator.modelContext.registerTool()` + `AbortController`），适合公开控制台工具页（如诊断/计算器），纯静态营销页非刚需。 |
| 15 | `Web Bot Auth` | `P2（按需评估）` | ✅ / ❌ | `/.well-known/http-message-signatures-directory`（JWKS）+ 出站请求 `Signature-Agent` / `Signature-Input`（RFC 9421），仅在站点自身发起出站 Agent 请求需被第三方验签时必需。 |
| 16 | `DNS-AID` | `P2（按需评估）` | ✅ / ❌ | 通过 DNS `_agents` 命名空间发布 ServiceMode `SVCB`/`HTTPS` 记录（含 `alpn`、`keyNNNNN`）并开启 **DNSSEC**，实现零跳发现。 |

### 可选 · 商务（当前 `<w> / 5` 已完成，不扣主评分，按商业化节奏决定）

| # | 策略项 | 状态 | 适用性判断 |
| :---: | :--- | :---: | :--- |
| 17–21 | `ACP`（产品目录）、`AP2 Protocol`（AI 结账）、`MPP`（机器付款）、`UCP`（付费墙）、`x402 Protocol`（HTTP 402 API 按次计费） | ⏭️ / ✅ | 不影响基础 Agent Readiness 主分数。订阅制产品短期可全部跳过；未来若开放 API 按量计费或 Agent 自助下单，**优先评估 `x402 Protocol` + `ACP`**。 |

---

## 二、可执行 Sprint 任务拆解模板（按 ROI 分阶段落地）

- **Sprint 1 · 拉满「级别 1（5/5）+ 级别 2（3/3）」（高 ROI 基线）**：
  1. 源站中间件 `Accept: text/markdown` 内容协商（避开 `/api/**` 与私有后台路径，输出 `Vary: Accept` + `x-markdown-tokens` + `Content-Signal`）；
  2. 公开 HTML 响应追加 RFC 8288 `Link` 发现头（与原有 preload 合并而不覆盖，并核查 Nginx/CDN 不剥离）；
  3. 发布 `/.well-known/api-catalog`（RFC 9727 `application/linkset+json`）；
  4. 发布 `/auth.md`（公开认证与限流说明，零凭据泄露）。
- **Sprint 2 · 落地「级别 3 高价值 5 项（P1）」（能力与身份发现）**：
  1. `/.well-known/oauth-authorization-server` + `/.well-known/openid-configuration` + `/.well-known/oauth-protected-resource`；
  2. `/.well-known/agent-card.json`（含 `supportedInterfaces` + 可选 `agent.json` 别名）；
  3. `/.well-known/agent-skills/index.json`（RFC v0.2.0 + `sha256` `digest`）；
  4. `/.well-known/mcp/server-card.json`（SEP-1649）。
- **Sprint 3 · 边缘与扩展项（P2 / Optional，按需开启）**：
  1. `DNS-AID`（`_agents` `SVCB` + DNSSEC）、`Web Bot Auth`（JWKS 目录 + RFC 9421 签名）、`WebMCP`（交互工具页注册 `navigator.modelContext`）；
  2. 商务协议按商业化节奏评估 `x402` + `ACP`。
- **发布与双通道验收闸门**：
  - 合并前检查框架路由/边缘 Worker 边界（如 OpenNext `ssr-public` 与生产边缘缓存规则），确保所有新端点直接走通且不被旧缓存或静态路由拦截；
  - 上线后执行 **源站/公网 `curl` 对比探针 + `POST https://isitagentready.com/api/scan` + 边缘诊断面板重扫**，确认双通道一致达标。
