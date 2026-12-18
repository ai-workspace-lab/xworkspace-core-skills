---
name: web-agent-readiness
description: >-
  开放 Web Agent Readiness 实施与通用验收规范 — 源站原生实现优先，零付费套餐锁定；Cloudflare（Markdown for Agents / AI Crawl Control）与 isitagentready.com 仅作可选边缘能力与验收渠道。
  覆盖 4 层 21 项标准矩阵（Level 1 快速优化 5 项、Level 2 技术基础 3 项、Level 3 高级集成 8 项、Optional 商务 5 项）、
  源站 `Accept: text/markdown` 内容协商、RFC 9309 `robots.txt` + AI Crawler 规则 + Content Signals、
  RFC 9727 `/.well-known/api-catalog`、RFC 8288 `Link` 发现头、`/auth.md`、OAuth/OIDC/Protected Resource、
  A2A / Skills Index / MCP Server Card / Web Bot Auth (RFC 9421) / DNS-AID / WebMCP，以及 Next.js App Router + OpenNext 边缘防踩坑约束。
---

# 开放 Web Agent Readiness 实施与通用验收规范

本规范定义 Web 应用与多域名 SaaS 平台在**开放 Web Agent Readiness**体系下的 4 层 21 项能力基线、**源站原生优先（零付费套餐锁定）**的工程实现标准、Next.js App Router + OpenNext 边缘防踩坑约束，以及面向源站与公共扫描器的可执行验收清单。

- **设计原则**：所有核心能力（Markdown 内容协商、`robots.txt`、`sitemap.xml`、Content Signals、`api-catalog`、`Link` 头、`auth.md`、OAuth/OIDC 发现、Agent/MCP/Skills 元数据）均应在**源站原生实现**，不依赖任何 CDN 付费套餐。
- **可选边缘与验收渠道**：Cloudflare（如 *Markdown for Agents*、*AI Crawl Control*）仅作可选边缘加速/托管增强能力；[`isitagentready.com`](https://isitagentready.com) 仅作公共第三方验收扫描渠道之一，二者均不构成平台锁定。
- **协同规范**：与 [`multi-domain-seo-geo-ai-bot-governance`](../multi-domain-seo-geo-ai-bot-governance/SKILL.md) 协同，后者负责四层多域名矩阵、Canonical / JSON-LD / Sitemap / `llms.txt` 与 AI Bot WAF 治理；本 Skill 负责 **Agent Readiness 21 项协议发现、源站 Markdown 协商、机器可读鉴权与能力端点落地**。

---

## 一、Web Agent Readiness 4 层 21 项诊断矩阵

| 层级 | 序号 | 检查项 | 标准 / 端点 / 信号 | 达标判定标准 |
| :--- | :--- | :--- | :--- | :--- |
| **Level 1 · 快速优化 (5)** | 1 | `Markdown Negotiation` | 请求头 `Accept: text/markdown` | 公开页返回 `200 text/markdown; charset=utf-8`，附带 `Vary: Accept`、`x-markdown-tokens` 与 `Content-Signal` |
| **Level 1 · 快速优化 (5)** | 2 | `robots.txt` | `GET /robots.txt` (RFC 9309) | 返回 `200 text/plain; charset=utf-8`，符合 RFC 9309 语法，明确 `Sitemap:` 与公开/私有路径边界 |
| **Level 1 · 快速优化 (5)** | 3 | `sitemap.xml` | `GET /sitemap.xml` (Sitemaps protocol) | 返回 `200 application/xml`，符合 Sitemaps XML 协议，URL 与当前 Host Canonical 对齐且含有效 `<lastmod>` |
| **Level 1 · 快速优化 (5)** | 4 | `AI Crawler Rules` | `robots.txt` 显式 AI User-Agent 规则 | 显式声明主流 AI 爬虫规则（如 `GPTBot`、`OAI-SearchBot`、`Google-Extended`、`ClaudeBot`、`Claude-Web`、`anthropic-ai`、`CCBot`、`Bytespider`、`Applebot-Extended`、`Amazonbot`、`meta-externalagent`、`cohere-ai`、`Diffbot` 等），避免隐式歧义 |
| **Level 1 · 快速优化 (5)** | 5 | `Content Signals` | `contentsignals.org` (`Content-Signal` 响应头 / `robots.txt` 指令) | 声明 `Content-Signal: ai-train=..., search=..., ai-input=...`（如 `ai-train=no, search=yes, ai-input=yes`），机器可解析授权边界 |
| **Level 2 · 技术基础 (3)** | 6 | `API Catalog` | `GET /.well-known/api-catalog` (RFC 9727) | 返回 `200 application/linkset+json`，按当前公开 Origin 列出 `linkset` 锚点及 `service-doc` / `service-desc` / `status` 链接 |
| **Level 2 · 技术基础 (3)** | 7 | `Link Headers` | 公开 HTML 响应头 `Link` (RFC 8288) | 指向 `api-catalog`、`service-doc`、`describedby`、`oauth-authorization-server`、`openid-configuration`、`agent-card` 等标准关系 |
| **Level 2 · 技术基础 (3)** | 8 | `Auth.md` | `GET /auth.md` | 返回 `200 text/markdown; charset=utf-8`，清晰说明公开 OAuth2/OIDC/API Token 接入流程，零密钥与零私有路径泄露 |
| **Level 3 · 高级集成 (8)** | 9 | `OAuth Discovery` | `GET /.well-known/oauth-authorization-server` (RFC 8414) & `/.well-known/openid-configuration` (OIDC) | 返回 `200 application/json`，包含 `issuer`、`authorization_endpoint`、`token_endpoint`、`jwks_uri`、PKCE `S256` 等标准字段 |
| **Level 3 · 高级集成 (8)** | 10 | `OAuth Protected Resource` | `GET /.well-known/oauth-protected-resource` (RFC 9728) | 返回 `200 application/json`，声明 `resource`、`authorization_servers`、`bearer_methods_supported` 与 `resource_documentation` |
| **Level 3 · 高级集成 (8)** | 11 | `A2A Agent Card` | `GET /.well-known/agent-card.json`（可选兼容别名 `agent.json`） | 返回 `200 application/json`，包含 `name`、`version`、`description`、`supportedInterfaces`（服务 URL 与传输协议）、`capabilities`、`skills`（含 `id`、`name`、`description`） |
| **Level 3 · 高级集成 (8)** | 12 | `Skills Index` | `GET /.well-known/agent-skills/index.json` (RFC v0.2.0) | `$schema` 为 `https://schemas.agentskills.io/discovery/0.2.0/schema.json`，每项含 `name`（小写字母/数字/连字符）、`type`（`skill-md` 或 `archive`）、`description`、`url` 与 `digest`（`sha256:{hex}`） |
| **Level 3 · 高级集成 (8)** | 13 | `MCP Server Card` | `GET /.well-known/mcp/server-card.json` (SEP-1649) | 返回 `200 application/json`，描述 `serverInfo`（`name`, `version`）、传输 `endpoint`（如 Streamable HTTP 的 `/mcp`）与 `capabilities`（`tools`, `resources`, `prompts`；未开放实时端点时不声明死链） |
| **Level 3 · 高级集成 (8)** | 14 | `Web Bot Auth` | `GET /.well-known/http-message-signatures-directory` (RFC 9421) | 发布含至少 1 个公钥的 **JWKS**；Bot/Agent 出站请求携带签名及 `Signature-Agent`、`Signature-Input` 头，支持加密验签替代脆弱 UA/IP 信任 |
| **Level 3 · 高级集成 (8)** | 15 | `DNS-AID` | `_agents` 命名空间 `SVCB`/`HTTPS` 记录 + DNSSEC | 在 `_index._agents.<domain>` / `_a2a._agents.<domain>` 发布 ServiceMode `SVCB` 或 `HTTPS` 记录（含 `alpn`、`port`、实验 `keyNNNNN` 参数），并启用 **DNSSEC** |
| **Level 3 · 高级集成 (8)** | 16 | `WebMCP` | 浏览器端 `navigator.modelContext.registerTool()` | 页面加载时注册工具（`name`, `description`, `inputSchema`, `execute`）暴露搜索/导航/检索动作，并绑定 `AbortController` 信号用于卸载清理 |
| **Optional · 商务 (5)** | 17 | `ACP` | Agentic Commerce Protocol | 暴露面向 Agent 的商品浏览、结账会话与状态机标准接口 |
| **Optional · 商务 (5)** | 18 | `AP2 Protocol` | Agent Payments Protocol | 支持基于可验证授权凭证（Mandate）的 Agent 委托支付协议 |
| **Optional · 商务 (5)** | 19 | `MPP` | Machine Payments Protocol | 支持面向机器调用方的标准化微支付/按次计费协议发现与协商 |
| **Optional · 商务 (5)** | 20 | `UCP` | Universal Commerce Protocol | 提供跨渠道统一的商品目录、报价与履约能力发现协议 |
| **Optional · 商务 (5)** | 21 | `x402 Protocol` | HTTP `402 Payment Required` + `PAYMENT-REQUIRED` / `x402` 响应头 | 对按次付费接口返回标准 `402` 支付挑战与可验证结算回执头 |

---

## 二、核心工程实现标准（源站原生优先）

### 1. Level 1：源站 `Accept: text/markdown` 内容协商

在源站 Middleware + 内部 Markdown 渲染端点实现内容协商，无需升级任何 CDN 付费套餐（若启用 Cloudflare *Markdown for Agents* 作为可选边缘增强，须确保其 `Content-Signal`、`Vary: Accept` 与私有路由排除策略与源站一致）：

- **触发条件**：仅当请求方法为 `GET` 或 `HEAD`，且请求头 `Accept` 明确偏好或包含 `text/markdown`（如 `Accept: text/markdown` 或 `text/markdown` 权重高于 `text/html`）时触发。
- **强制排除路由（绝不协商为 Markdown）**：
  - 私有与管理面：`/panel/**`、`/admin/**`、`/internal/**`、`/login`、`/register`、`/auth/**`
  - 接口与机器端点：`/api/**`、`/.well-known/**`、`/robots.txt`、`/sitemap.xml`、`/llms.txt`、`/auth.md`
  - 静态与构建资源：`/_next/**`、`/assets/**`、`*.js`、`*.css`、`*.png`、`*.svg`、`*.ico`、`*.xml`、`*.json`
- **必须返回的 HTTP 响应头**：
  ```http
  Content-Type: text/markdown; charset=utf-8
  Vary: Accept
  x-markdown-tokens: 842
  Content-Signal: ai-train=no, search=yes, ai-input=yes
  ```
  - `Vary: Accept` **不可省略**：防止 CDN / 反向代理将 Markdown 响应缓存后误发给普通浏览器。
  - `x-markdown-tokens`：按响应体估算或实际分词输出正整数 Token 计数（如 `Math.max(1, Math.ceil(Buffer.byteLength(body, "utf8") / 4))`）。
  - `Content-Signal`：依据 `contentsignals.org` 规范声明 `ai-train` / `search` / `ai-input` 权限信号。

### 2. Level 1：`robots.txt` (RFC 9309)、`sitemap.xml`、AI Crawler Rules 与 Content Signals

- **`robots.txt` (RFC 9309)**：
  - 返回 `200 OK` 与 `Content-Type: text/plain; charset=utf-8`。
  - 显式声明面向主流 AI 爬虫的允许/禁止策略（覆盖 `GPTBot`、`OAI-SearchBot`、`Google-Extended`、`ClaudeBot`、`Claude-Web`、`anthropic-ai`、`CCBot`、`Bytespider`、`Applebot-Extended`、`Amazonbot`、`meta-externalagent`、`cohere-ai`、`Diffbot` 等，具体允许或拒绝按站点业务策略决定，但须明确无歧义）。
  - 同时支持在 `robots.txt` 顶部或分节声明 `Content-Signal: ai-train=..., search=..., ai-input=...`（遵循 `contentsignals.org`），并在末尾附上当前 Host 权威 `Sitemap: https://example.com/sitemap.xml`。
- **`sitemap.xml` (Sitemaps protocol)**：
  - 返回 `200 OK` 与 `Content-Type: application/xml; charset=utf-8`。
  - `<loc>` 必须使用当前公开 Host 的 Canonical Origin，不得出现 `localhost`、内部预览域或跨站混用域名。

### 3. Level 2：RFC 8288 `Link` 发现头、RFC 9727 `api-catalog` 与 `/auth.md`

1. **RFC 8288 `Link` 发现响应头**：
   在所有公开 HTML 页面（`200 text/html`）响应上追加符合 **RFC 8288** 的 `Link` 响应头，使用**当前请求的权威公开 Origin**（严禁硬编码单一品牌域或泄露内部域名）：
   ```http
   Link: <https://example.com/.well-known/api-catalog>; rel="api-catalog",
    <https://example.com/llms.txt>; rel="service-doc"; type="text/markdown",
    <https://example.com/auth.md>; rel="describedby"; type="text/markdown",
    <https://example.com/.well-known/oauth-authorization-server>; rel="oauth-authorization-server",
    <https://example.com/.well-known/openid-configuration>; rel="openid-configuration",
    <https://example.com/.well-known/agent-card.json>; rel="agent-card"; type="application/json"
   ```
   - 实现建议：将构造逻辑抽离到共享纯函数（如 `@/lib/agent-readiness` 中的 `buildDiscoveryLinkHeader(origin: string)`），避免在多个页面或路由文件中重复拼接。

2. **RFC 9727 `/.well-known/api-catalog`**：
   - **响应头**：`Content-Type: application/linkset+json; charset=utf-8`、`Cache-Control: public, max-age=300`、`Access-Control-Allow-Origin: *`
   - **最小合规响应体**：
     ```json
     {
       "linkset": [
         {
           "anchor": "https://example.com/",
           "service-doc": [
             { "href": "https://example.com/llms.txt", "type": "text/markdown" },
             { "href": "https://example.com/auth.md", "type": "text/markdown" }
           ],
           "service-desc": [
             { "href": "https://example.com/.well-known/agent-card.json", "type": "application/json" }
           ],
           "status": [
             { "href": "https://example.com/healthz", "type": "application/json" }
           ]
         }
       ]
     }
     ```

3. **`/auth.md` 安全鉴权文档**：
   - **路径与媒体类型**：`GET /auth.md` 返回 `200 OK` 与 `Content-Type: text/markdown; charset=utf-8`。
   - **必备内容**：支持的公开认证模式（OAuth 2.0 Authorization Code + PKCE `S256`、OIDC、Scoped Bearer Token）、标准发现端点索引、公开 Scope 清单、`Authorization: Bearer <token>` 请求格式、速率限制与自助入口。
   - **安全红线**：**严禁**写入任何私钥、Client Secret、测试账号密码、内部 Cluster/Pod 主机名、Vault 路径或未公开管理路由。

### 4. Level 3：OAuth / OIDC / Protected Resource、A2A / Skills / MCP 与前沿集成

1. **OAuth / OIDC / Protected Resource 发现三件套**（均返回 `200 OK`、`Content-Type: application/json; charset=utf-8` 与 `Cache-Control: public, max-age=300`）：

   | 端点 | 标准 | 核心必填字段 |
   | :--- | :--- | :--- |
   | `/.well-known/oauth-authorization-server` | RFC 8414 | `issuer`, `authorization_endpoint`, `token_endpoint`, `jwks_uri`, `response_types_supported`, `grant_types_supported`, `code_challenge_methods_supported: ["S256"]`, `scopes_supported` |
   | `/.well-known/openid-configuration` | OIDC Discovery 1.0 | 在 RFC 8414 基础上补充 `userinfo_endpoint`, `subject_types_supported: ["public"]`, `id_token_signing_alg_values_supported: ["RS256"]`, `claims_supported` |
   | `/.well-known/oauth-protected-resource` | RFC 9728 | `resource`（当前公开 Origin）, `authorization_servers`（数组，指向权威 `issuer`）, `bearer_methods_supported: ["header"]`, `scopes_supported`, `resource_documentation`（指向 `/auth.md`） |

2. **A2A Agent Card (`/.well-known/agent-card.json`)**：
   `/.well-known/agent.json` 可保留作兼容别名，规范入口须为 `/.well-known/agent-card.json` 并声明 `supportedInterfaces`：
   ```json
   {
     "name": "Example Platform Agent",
     "description": "Public discovery card for Example Platform capabilities.",
     "version": "1.0.0",
     "supportedInterfaces": [
       {
         "url": "https://example.com/a2a",
         "protocolBinding": "HTTP+JSON"
       }
     ],
     "capabilities": {
       "streaming": false,
       "pushNotifications": false
     },
     "skills": [
       {
         "id": "public-catalog",
         "name": "Public Documentation & API Discovery",
         "description": "Read public documentation, pricing, and capability descriptors."
       }
     ]
   }
   ```

3. **Agent Skills Index (`/.well-known/agent-skills/index.json`)**：
   严格遵循 Agent Skills Discovery RFC v0.2.0，`type` 须为 `"skill-md"` 或 `"archive"`，且必填 `digest: "sha256:{hex}"`：
   ```json
   {
     "$schema": "https://schemas.agentskills.io/discovery/0.2.0/schema.json",
     "skills": [
       {
         "name": "platform-discovery",
         "type": "skill-md",
         "description": "Discover public docs, API catalog, and authentication requirements.",
         "url": "https://example.com/.well-known/agent-skills/platform-discovery/SKILL.md",
         "digest": "sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
       }
     ]
   }
   ```

4. **MCP Server Card (`/.well-known/mcp/server-card.json`, SEP-1649)**：
   ```json
   {
     "serverInfo": {
       "name": "example-mcp-gateway",
       "version": "1.0.0"
     },
     "protocolVersion": "2025-03-26",
     "documentationUrl": "https://example.com/auth.md",
     "transport": {
       "type": "streamable-http",
       "endpoint": "https://www.platform.example/mcp"
     },
     "capabilities": {
       "tools": { "listChanged": false },
       "resources": { "subscribe": false },
       "prompts": { "listChanged": false }
     },
     "authentication": {
       "required": true,
       "oauthProtectedResource": "https://example.com/.well-known/oauth-protected-resource"
     }
   }
   ```
   > 若当前站点尚未开放实时 `/mcp` HTTP 传输端点，应在 `server-card.json` 中如实声明只读发现能力或规划状态，**严禁**声明不可达的死链作为可用工具端点。

5. **Web Bot Auth (RFC 9421) / DNS-AID / WebMCP 与 Optional 商务协议**：
   - **Web Bot Auth**：在 `/.well-known/http-message-signatures-directory` 发布含 ≥1 个公钥的 JWKS，出站 Bot 请求携带 `Signature-Agent` 与 `Signature-Input`。
   - **DNS-AID / WebMCP**：在 `_agents` 命名空间发布启用 DNSSEC 的 `SVCB`/`HTTPS` 记录，并在浏览器加载时通过 `navigator.modelContext.registerTool()` + `AbortController` 暴露页面工具。
   - **完整 8 项 Level 3 协议契约、DNS/TS 示例与 `isitagentready.com` 校验字段**详见：[references/level3-advanced-integration.md](./references/level3-advanced-integration.md)。
   - **Optional 商务（ACP / AP2 / MPP / UCP / x402）**：仅当业务存在机器自动化询价、结账或按次付费 API 时按需实现，不作为普通内容/文档站点的强制阻塞项。

---

## 三、Framework & Edge Pitfalls（Next.js App Router + OpenNext SSR 边界）

1. **打包路径解析铁律：在路由中始终使用 `@/lib/...` 别名**：
   - Next.js / OpenNext 将 App Router 路由打包进 `.edge-build`（或 `.open-next`）产物目录时，深层嵌套路由（如 `src/app/.well-known/agent-skills/index.json/route.ts`）中的相对路径导入（如 `../../lib/...` 或 `../../../../lib/...`）极易因构建层级重映射而解析失败或断裂。
   - **强制要求**：在所有 `src/app/**/route.ts` 与 `src/middleware.ts` 中，**必须始终使用 `@/lib/...` 路径别名**（例如 `import { resolvePublicOrigin } from "@/lib/agent-readiness"`），严禁使用相对 `../../lib/...` 跨层引用共享模块。
2. **内部 Markdown 重写目标必须避开 `/api/**` 排除边界**：
   - 大多数中间件与边缘网关规则会直接跳过或鉴权拦截 `/api/**`。若 Middleware 将 `Accept: text/markdown` 请求重写到 `/api/...`，极易触发鉴权 401/302 或直接绕过协商逻辑。
   - **正确做法**：将内部 Markdown 渲染路由置于独立的非 `/api/**` 前缀（如 `src/app/_agent-markdown/route.ts`），并在 Middleware 中优先放行该内部路径（同时防止重复重写死循环），再结合 `x-original-pathname` 请求头或查询参数渲染对应公开页面的 Markdown。
3. **App Router `route.ts` 禁止导出非 HTTP 符号**：
   - Next.js / OpenNext 构建器对 `src/app/**/route.ts` 实施严格导出校验，只允许导出 `GET`、`POST`、`PUT`、`PATCH`、`DELETE`、`HEAD`、`OPTIONS` 与标准 Route Segment Config（如 `dynamic`、`runtime`、`revalidate`）。
   - **禁止**在 `route.ts` 中直接 `export` 常量、Schema 类型或辅助构造函数（如 `export function buildAgentCard()`）。所有共享构造器必须放在 `src/lib/agent-readiness.ts` 等非路由模块中。
4. **`Vary: Accept` 缓存污染防护（源站 + CDN / Edge Cache）**：
   - 若上游 Cloudflare Worker 或反向代理默认忽略 `Vary: Accept` 缓存 HTML，必须显式配置基于 `Accept` 头的缓存键分支（或对带 `text/markdown` 的响应设置旁路/独立 Cache Key），否则首次 Agent 抓取会把 Markdown 写入公开 HTML 缓存，导致浏览器用户看到纯 Markdown 源码。
5. **多域名自指 Canonical Origin 隔离（Multi-Domain Self-Referencing Origin）**：
   - 在共享同一份源站的多域名矩阵（如 `example.com` 与 `www.platform.example`）中，RFC 8288 `Link` 头、RFC 9727 `anchor`、`issuer`、`agent.json` 的 `url` 必须基于当前请求 `Host` / `X-Forwarded-Host` 经白名单解析为**当前访问域的权威公开 Origin**，严禁回退到 `localhost` 或内部域名。
6. **Middleware 语言跳转与 Auth Guard 放行规范端点**：
   - 国际化中间件（如 `/en` / `/zh` 重定向）与认证中间件必须在最顶层显式放行 `/.well-known/*`、`/auth.md`、`/llms.txt`、`/robots.txt` 与 `/sitemap.xml`，确保返回直达 `200 OK` 而非 `302 /login` 或 `307 /en/.well-known/...`。

---

## 四、双通道验收清单（源站 `curl` + `isitagentready.com` API）

### 1. 源站全端点 `curl` 验收脚本

将 `https://example.com` 与 `https://www.platform.example` 替换为实际待验收域名执行验证：

```bash
#!/usr/bin/env bash
set -euo pipefail

ORIGIN="${1:-https://example.com}"
PLATFORM_ORIGIN="${2:-https://www.platform.example}"

echo "=== 1. Level 1: Origin Markdown Negotiation (Accept: text/markdown) ==="
curl -sS -D - -o /tmp/agent-home.md -H "Accept: text/markdown" "${ORIGIN}/" \
  | grep -iE "^(HTTP/|content-type:|vary:|x-markdown-tokens:|content-signal:)"
head -n 10 /tmp/agent-home.md

echo "=== 2. Level 1: robots.txt (RFC 9309 + AI Crawler Rules + Content Signals) & sitemap.xml ==="
curl -sS -D - "${ORIGIN}/robots.txt" | grep -iE "^(HTTP/|content-type:|content-signal:)"
curl -sS "${ORIGIN}/robots.txt" | head -n 40
curl -sSI "${ORIGIN}/sitemap.xml" | grep -iE "^(HTTP/|content-type:)"

echo "=== 3. Level 2: Public HTML RFC 8288 Link Headers & Private Exclusion ==="
curl -sSI "${ORIGIN}/" | grep -iE "^(HTTP/|link:)"
# 负向校验：API / 私有路由不得协商为 text/markdown
curl -sSI -H "Accept: text/markdown" "${ORIGIN}/api/health" | grep -iE "^(HTTP/|content-type:)" || true

echo "=== 4. Level 2: RFC 9727 API Catalog & /auth.md ==="
curl -sS -D - "${ORIGIN}/.well-known/api-catalog" | grep -iE "^(HTTP/|content-type:|access-control-allow-origin:)"
curl -sS "${ORIGIN}/.well-known/api-catalog" | python3 -m json.tool
curl -sS -D - "${ORIGIN}/auth.md" | grep -iE "^(HTTP/|content-type:)"
curl -sS "${ORIGIN}/auth.md" | head -n 20

echo "=== 5. Level 3: OAuth / OIDC / Protected Resource ==="
for ep in oauth-authorization-server openid-configuration oauth-protected-resource; do
  echo "--- /.well-known/${ep} ---"
  curl -sS -D - "${ORIGIN}/.well-known/${ep}" | grep -iE "^(HTTP/|content-type:)"
  curl -sS "${ORIGIN}/.well-known/${ep}" | python3 -m json.tool
done

echo "=== 6. Level 3: A2A Agent Card, Skills Index, MCP Card & Web Bot Auth ==="
for ep in agent-card.json agent.json agent-skills/index.json mcp/server-card.json http-message-signatures-directory; do
  echo "--- /.well-known/${ep} ---"
  curl -sS -D - "${ORIGIN}/.well-known/${ep}" | grep -iE "^(HTTP/|content-type:)"
  curl -sS "${ORIGIN}/.well-known/${ep}" | python3 -m json.tool || true
done

echo "=== 7. Multi-Domain Canonical Origin Spot-Check (${PLATFORM_ORIGIN}) ==="
curl -sS "${PLATFORM_ORIGIN}/.well-known/api-catalog" | grep -F "${PLATFORM_ORIGIN}"
curl -sSI "${PLATFORM_ORIGIN}/" | grep -i "^link:" | grep -F "${PLATFORM_ORIGIN}"
```

### 2. 可选公共扫描验证：`POST https://isitagentready.com/api/scan`

- **标准化输出模板**：需要面向团队输出 **4 层 21 项评估表（支持任意自定义域名）与 Sprint 1–3 拆解方案** 时，直接套用 [references/scan-report-template.md](./references/scan-report-template.md)。

除源站直连验收外，可调用 `isitagentready.com` 开放扫描 API 做外部视角回归核验（覆盖 Level 1–3 已知 10 项断言路径）：

```bash
TARGET_URL="${1:-https://example.com}"

curl -sS -X POST "https://isitagentready.com/api/scan" \
  -H "Content-Type: application/json" \
  -d "{\"url\":\"${TARGET_URL}\"}" \
  | node -e '
    const fs = require("fs");
    const data = JSON.parse(fs.readFileSync(0, "utf8"));
    const c = data.checks || {};
    const statusMap = {
      "discoverability.robotsTxt": c.discoverability?.robotsTxt?.status,
      "discoverability.sitemap": c.discoverability?.sitemap?.status,
      "discoverability.dnsAid": c.discoverability?.dnsAid?.status,
      "discovery.oauthDiscovery": c.discovery?.oauthDiscovery?.status,
      "discovery.oauthProtectedResource": c.discovery?.oauthProtectedResource?.status,
      "discovery.a2aAgentCard": c.discovery?.a2aAgentCard?.status,
      "discovery.agentSkills": c.discovery?.agentSkills?.status,
      "discovery.mcpServerCard": c.discovery?.mcpServerCard?.status,
      "discovery.webMcp": c.discovery?.webMcp?.status,
      "botAccessControl.webBotAuth": c.botAccessControl?.webBotAuth?.status,
    };
    console.log("Score / Summary:", data.score ?? "n/a", data.summary ?? "");
    console.table(statusMap);
    if (statusMap["discoverability.robotsTxt"] !== "pass" || statusMap["discoverability.sitemap"] !== "pass") {
      console.error("Core discoverability check failed:", JSON.stringify(c.discoverability, null, 2));
      process.exit(1);
    }
  '
```

---

## 五、标准参考资料（Standards & Optional References）

- **核心开放协议与规范**：
  - [RFC 9309 — Robots Exclusion Protocol (`robots.txt`)](https://www.rfc-editor.org/rfc/rfc9309)
  - [Sitemaps XML Protocol (`sitemaps.org`)](https://www.sitemaps.org/protocol.html)
  - [Content Signals (`contentsignals.org`)](https://contentsignals.org/)
  - [RFC 9727 — `api-catalog` Well-Known URI](https://www.rfc-editor.org/rfc/rfc9727)
  - [RFC 8288 — Web Linking (`Link` HTTP Header)](https://www.rfc-editor.org/rfc/rfc8288)
  - [RFC 8414 — OAuth 2.0 Authorization Server Metadata](https://www.rfc-editor.org/rfc/rfc8414) & [RFC 9728 — OAuth 2.0 Protected Resource Metadata](https://www.rfc-editor.org/rfc/rfc9728)
  - [OpenID Connect Discovery 1.0](http://openid.net/specs/openid-connect-discovery-1_0.html)
  - [A2A Protocol Specification](https://a2a-protocol.org/latest/specification/) & [Agent Discovery](https://a2a-protocol.org/latest/topics/agent-discovery/)
  - [Agent Skills Discovery RFC v0.2.0](https://github.com/cloudflare/agent-skills-discovery-rfc)
  - [MCP Server Card (SEP-1649)](https://github.com/modelcontextprotocol/modelcontextprotocol/pull/2127)
  - [IETF WebBotAuth WG](https://datatracker.ietf.org/wg/webbotauth/about/) & [RFC 9421 — HTTP Message Signatures](https://www.rfc-editor.org/rfc/rfc9421)
  - [WebMCP API](https://webmachinelearning.github.io/webmcp/)
- **公共验收与 Agent 生态参考**：
  - [`isitagentready.com`](https://isitagentready.com/)（公共 Agent Readiness 扫描器与 Skill 参考规范）
- **可选边缘增强文档（非必需、无套餐绑定）**：
  - [Cloudflare Markdown for Agents（可选边缘转换参考）](https://developers.cloudflare.com/fundamentals/reference/markdown-for-agents/)
  - [Cloudflare AI Crawl Control（可选边缘爬虫观测/规则参考）](https://developers.cloudflare.com/bots/additional-configurations/ai-crawl-control/)
  - [Cloudflare Access (Zero Trust Identity)](https://developers.cloudflare.com/cloudflare-one/identity/) & [Web Bot Auth on Cloudflare](https://developers.cloudflare.com/bots/reference/bot-verification/web-bot-auth/)
