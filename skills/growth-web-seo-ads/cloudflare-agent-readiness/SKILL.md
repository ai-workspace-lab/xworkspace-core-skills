---
name: cloudflare-agent-readiness
description: >-
  Cloudflare Agent Readiness Diagnostics（Level 1–3 + Optional Commerce，共 21 项检查）
  实施与验收规范。覆盖源站 `Accept: text/markdown` 内容协商（替代 Cloudflare Pro+ 托管开关的零成本方案）、
  RFC 8288 `Link` 发现响应头、RFC 9727 `/.well-known/api-catalog`、`/auth.md` 鉴权说明、
  RFC 8414 OAuth / OIDC Discovery / RFC 9728 Protected Resource 元数据、A2A `/.well-known/agent.json`、
  Agent Skills Index (`/.well-known/agent-skills/index.json`) 与 MCP Server Card (`/.well-known/mcp/server-card.json`)。
  当需要让站点通过 Agent Readiness 诊断、补齐面向 AI Agent 的标准发现端点或排查 Next.js App Router / OpenNext 边缘边界时激活。
---

# Cloudflare Agent Readiness 实施与诊断规范

本规范定义 Web 应用与多域名 SaaS 平台在 **Cloudflare Agent Readiness Diagnostics** 体系下的 4 层 21 项能力基线、Sprint 1/2 工程实现标准、Next.js App Router + OpenNext 边缘防踩坑约束，以及面向多域名入口的可执行 `curl` 验收清单。

> 与 [`multi-domain-seo-geo-ai-bot-governance`](../multi-domain-seo-geo-ai-bot-governance/SKILL.md) 协同：该文档负责四层多域名矩阵、Canonical / JSON-LD / Sitemap / `llms.txt` 与 AI Bot WAF 治理；本 Skill 负责 **Level 1–3 Agent Readiness** 协议发现、源站 Markdown 协商与机器可读鉴权/能力端点落地。

---

## 一、Cloudflare Agent Readiness 4-Tier Diagnostics Matrix（21 项检查）

| 层级 | 序号 | 检查项 | 标准 / 端点 / 信号 | 达标判定标准 |
| :--- | :--- | :--- | :--- | :--- |
| **Level 1: Quick Wins (5)** | 1 | `robots.txt` 与 AI Bot 指令 | `GET /robots.txt` | 返回 `200 text/plain`，含明确规则与 `Content-Signal` / Sitemap 声明，未意外屏蔽受保护搜索/AI 引用通道 |
| **Level 1: Quick Wins (5)** | 2 | XML Sitemap 可发现性 | `GET /sitemap.xml` | 返回 `200 application/xml`，URL 与当前 Host Canonical 对齐且含有效 `<lastmod>` |
| **Level 1: Quick Wins (5)** | 3 | `llms.txt` 索引 | `GET /llms.txt` | 返回 `200 text/markdown` 或 `text/plain`，按当前 Host 输出结构化核心公开页摘要与链接 |
| **Level 1: Quick Wins (5)** | 4 | 结构化数据（JSON-LD） | HTML `<script type="application/ld+json">` | 声明 `Organization` / `WebSite` / `SoftwareApplication` / `BreadcrumbList` 等权威实体，无 XSS 注入风险 |
| **Level 1: Quick Wins (5)** | 5 | Canonical 与基础元数据 | HTML `<head>` | 含自指 `rel="canonical"`、完整 `<title>` / `<meta name="description">` 及双向 `hreflang` |
| **Level 2: Technical Foundation (3)** | 6 | 源站 Markdown 内容协商 | 请求头 `Accept: text/markdown` | 公开页返回 `200 text/markdown; charset=utf-8`，附带 `Vary: Accept`、`x-markdown-tokens` 与 `Content-Signal` |
| **Level 2: Technical Foundation (3)** | 7 | RFC 8288 `Link` 发现头 | 公开 HTML 响应头 `Link` | 指向 `api-catalog`、`service-doc`、`oauth-authorization-server`、`openid-configuration`、`agent-card` 等标准链接 |
| **Level 2: Technical Foundation (3)** | 8 | SSR 可读性与边缘传输卫生 | 公开页首屏 HTML + 状态码 | 首屏正文无需执行客户端 JS 即可读取；`/.well-known/*` 不被登录守卫 302 重定向或误触发 WAF 质询 |
| **Level 3: Advanced Integration (8)** | 9 | RFC 9727 API Catalog | `GET /.well-known/api-catalog` | 返回 `200 application/linkset+json`，按当前公开 Origin 列出 `linkset` 锚点与 API 文档/健康检查关系 |
| **Level 3: Advanced Integration (8)** | 10 | Agent 鉴权引导文档 | `GET /auth.md` | 返回 `200 text/markdown`，清晰说明公开 OAuth2/OIDC/API Token 接入流程，零密钥与零私有路径泄露 |
| **Level 3: Advanced Integration (8)** | 11 | RFC 8414 OAuth 授权服务器元数据 | `GET /.well-known/oauth-authorization-server` | 返回 `200 application/json`，包含 `issuer`、`authorization_endpoint`、`token_endpoint`、PKCE `S256` 支持 |
| **Level 3: Advanced Integration (8)** | 12 | OpenID Connect Discovery | `GET /.well-known/openid-configuration` | 返回 `200 application/json`，包含标准 OIDC `issuer`、`jwks_uri`、`userinfo_endpoint`、`scopes_supported` |
| **Level 3: Advanced Integration (8)** | 13 | RFC 9728 受保护资源元数据 | `GET /.well-known/oauth-protected-resource` | 返回 `200 application/json`，声明 `resource`、`authorization_servers` 与 `bearer_methods_supported` |
| **Level 3: Advanced Integration (8)** | 14 | A2A Agent Card | `GET /.well-known/agent.json` | 返回 `200 application/json`，符合 Agent2Agent Card 规范（`name`、`url`、`version`、`capabilities`、`skills`） |
| **Level 3: Advanced Integration (8)** | 15 | Agent Skills Index | `GET /.well-known/agent-skills/index.json` | 返回 `200 application/json`，列出公开可发现技能的 `name`、`description`、`url` 与鉴权需求 |
| **Level 3: Advanced Integration (8)** | 16 | MCP Server Card | `GET /.well-known/mcp/server-card.json` | 返回 `200 application/json`，描述 `serverInfo`、`protocolVersion`、传输端点与能力清单 |
| **Optional: Commerce (5)** | 17 | 产品与定价结构化数据 | Schema.org `Product` / `Offer` | 公开定价页暴露明确货币、计费周期与套餐边界的 JSON-LD |
| **Optional: Commerce (5)** | 18 | 结账与支付协议发现 | `/.well-known/*` 商务元数据 / HTTP 402 | 声明机器可读的支付协议（如 ACP / UCP / x402）或定价查询入口 |
| **Optional: Commerce (5)** | 19 | 购物车与下单 API 契约 | API Catalog 关联 OpenAPI / Schema | 暴露幂等下单、报价校验、订阅变更与税费计算的机器可读接口文档 |
| **Optional: Commerce (5)** | 20 | 代理支付委派与额度授权 | OAuth Scope / Token Exchange | 支持受限 Scope、消费上限与用户显式授权的 Agent 代付凭证流 |
| **Optional: Commerce (5)** | 21 | 订单回执、订阅状态与退款政策 | 公开 `/terms` / `/refund` + 订单状态 API | 为 Agent 提供可验证的订单确认、发票回执及退款/取消条款端点 |

---

## 二、Sprint 1 & Sprint 2 工程实现标准

### 1. 源站 `Accept: text/markdown` 内容协商（Sprint 1）

在 Cloudflare Free 套餐或跨边缘统一治理场景下，可在源站 Middleware + 内部 Markdown 渲染端点实现内容协商，作为 **Cloudflare Pro+「Markdown for Agents」托管开关的零成本平替**：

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
  - `Content-Signal`：按站点策略声明 `ai-train` / `search` / `ai-input` 权限信号。

### 2. RFC 8288 `Link` 发现响应头（Sprint 1）

在所有公开 HTML 页面（`200 text/html`）响应上追加符合 **RFC 8288** 的 `Link` 响应头，使用**当前请求的权威公开 Origin**（严禁硬编码单一品牌域或泄露内部域名）：

```http
Link: <https://example.com/.well-known/api-catalog>; rel="api-catalog",
 <https://example.com/llms.txt>; rel="service-doc"; type="text/markdown",
 <https://example.com/auth.md>; rel="describedby"; type="text/markdown",
 <https://example.com/.well-known/oauth-authorization-server>; rel="oauth-authorization-server",
 <https://example.com/.well-known/openid-configuration>; rel="openid-configuration",
 <https://example.com/.well-known/agent.json>; rel="agent-card"; type="application/json"
```

- 实现建议：将构造逻辑抽离到共享纯函数（如 `buildDiscoveryLinkHeader(origin: string)`），避免在多个页面或路由文件中重复拼接。

### 3. RFC 9727 `/.well-known/api-catalog`（Sprint 1）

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
          { "href": "https://example.com/.well-known/agent.json", "type": "application/json" }
        ],
        "status": [
          { "href": "https://example.com/healthz", "type": "application/json" }
        ]
      }
    ]
  }
  ```

### 4. `/auth.md` 安全鉴权文档（Sprint 1）

- **路径与媒体类型**：`GET /auth.md` 返回 `200 OK` 与 `Content-Type: text/markdown; charset=utf-8`。
- **必备内容**：
  1. 支持的公开认证模式（OAuth 2.0 Authorization Code + PKCE `S256`、OIDC、Scoped Bearer Token）。
  2. 标准发现端点索引（`/.well-known/oauth-authorization-server`、`/.well-known/openid-configuration`、`/.well-known/oauth-protected-resource`）。
  3. 公开 Scope 清单与 `Authorization: Bearer <token>` 请求格式。
  4. 速率限制、错误码约定与自助注册/控制台入口。
- **安全红线**：**严禁**写入任何私钥、Client Secret、测试账号密码、内部 Cluster/Pod 主机名、Vault 路径或 `/panel/ops/*` 等未公开管理路由。

### 5. OAuth / OIDC / Protected Resource 发现三件套（Sprint 2）

三个端点均返回 `200 OK`、`Content-Type: application/json; charset=utf-8` 与 `Cache-Control: public, max-age=300`：

| 端点 | 标准 | 核心必填字段 |
| :--- | :--- | :--- |
| `/.well-known/oauth-authorization-server` | RFC 8414 | `issuer`, `authorization_endpoint`, `token_endpoint`, `jwks_uri`, `response_types_supported`, `grant_types_supported`, `code_challenge_methods_supported: ["S256"]`, `scopes_supported` |
| `/.well-known/openid-configuration` | OIDC Discovery 1.0 | 在 RFC 8414 基础上补充 `userinfo_endpoint`, `subject_types_supported: ["public"]`, `id_token_signing_alg_values_supported: ["RS256"]`, `claims_supported` |
| `/.well-known/oauth-protected-resource` | RFC 9728 | `resource`（当前公开 Origin）, `authorization_servers`（数组，指向权威 `issuer`）, `bearer_methods_supported: ["header"]`, `scopes_supported`, `resource_documentation`（指向 `/auth.md`） |

### 6. A2A / Skills Index / MCP Server Card 三件套（Sprint 2）

三个端点均返回 `200 OK`、`Content-Type: application/json; charset=utf-8` 与 `Access-Control-Allow-Origin: *`：

1. **A2A Agent Card (`/.well-known/agent.json`)**：
   ```json
   {
     "name": "Example Platform Agent",
     "description": "Public discovery card for Example Platform capabilities.",
     "url": "https://example.com",
     "version": "1.0.0",
     "documentationUrl": "https://example.com/llms.txt",
     "capabilities": {
       "streaming": false,
       "pushNotifications": false
     },
     "authentication": {
       "schemes": ["Bearer", "OAuth2"],
       "credentials": "https://example.com/auth.md"
     },
     "defaultInputModes": ["text/plain", "application/json"],
     "defaultOutputModes": ["text/markdown", "application/json"],
     "skills": [
       {
         "id": "public-catalog",
         "name": "Public Documentation & API Discovery",
         "description": "Read public documentation, pricing, and capability descriptors."
       }
     ]
   }
   ```
2. **Agent Skills Index (`/.well-known/agent-skills/index.json`)**：
   ```json
   {
     "$schema": "https://schemas.agentskills.io/index/v0.2.0.json",
     "version": "0.2.0",
     "skills": [
       {
         "name": "platform-discovery",
         "type": "documentation",
         "description": "Discover public docs, API catalog, and authentication requirements.",
         "url": "https://example.com/llms.txt",
         "authRequired": false
       }
     ]
   }
   ```
3. **MCP Server Card (`/.well-known/mcp/server-card.json`)**：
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
       "resources": { "subscribe": false }
     },
     "authentication": {
       "required": true,
       "oauthProtectedResource": "https://example.com/.well-known/oauth-protected-resource"
     }
   }
   ```
   > 若当前站点尚未开放实时 `/mcp` HTTP 传输端点，应在 `server-card.json` 中如实声明只读发现能力或规划状态，**严禁**声明不可达的死链作为可用工具端点。

---

## 三、Framework & Edge Pitfalls（Next.js App Router + OpenNext SSR 边界）

1. **App Router `route.ts` 禁止导出非 HTTP 符号**：
   - Next.js / OpenNext 构建器对 `src/app/**/route.ts` 实施严格导出校验，只允许导出 `GET`、`POST`、`PUT`、`PATCH`、`DELETE`、`HEAD`、`OPTIONS` 与标准 Route Segment Config（如 `dynamic`、`runtime`、`revalidate`）。
   - **禁止**在 `route.ts` 中直接 `export` 常量、Schema 类型或辅助构造函数（如 `export function buildAgentCard()`）。所有共享构造器必须放在 `src/lib/agent-readiness.ts` 等非路由模块中。
2. **内部 Markdown 重写目标必须避开 `/api/**` 排除边界**：
   - 大多数中间件与边缘网关规则会直接跳过或鉴权拦截 `/api/**`。若 Middleware 将 `Accept: text/markdown` 请求重写到 `/api/...`，极易触发鉴权 401/302 或直接绕过协商逻辑。
   - **正确做法**：将内部 Markdown 渲染路由置于独立的非 API 前缀（如 `src/app/_agent-markdown/route.ts`），并在 Middleware 中优先放行该内部路径（同时防止重复重写死循环），再结合 `x-original-pathname` 请求头或查询参数渲染对应公开页面的 Markdown。
3. **多域名自指 Canonical Origin 隔离（Multi-Domain Self-Referencing Origin）**：
   - 在共享同一份 Next.js / OpenNext 源站的多域名矩阵（如 `example.com` 与 `www.platform.example`）中，RFC 8288 `Link` 头、RFC 9727 `anchor`、`issuer`、`agent.json` 的 `url` 必须基于当前请求 `Host` / `X-Forwarded-Host` 经白名单解析为**当前访问域的权威公开 Origin**。
   - **禁止**回退到 `localhost`、内部控制台域名或跨品牌域（例如访问 `https://www.platform.example/.well-known/agent.json` 时，内部链接不得错指 `https://example.com` 除非该引用明确为跨站权威身份实体）。
4. **CDN / Edge Cache `Vary: Accept` 缓存污染防护**：
   - 若上游 Cloudflare Worker 或反向代理默认忽略 `Vary: Accept` 缓存 HTML，必须显式配置基于 `Accept` 头的缓存键分支（或对带 `text/markdown` 的响应设置旁路/独立 Cache Key），否则首次 Agent 抓取会把 Markdown 写入公开 HTML 缓存。
5. **Middleware 语言跳转与 Auth Guard 放行 `/.well-known/*`**：
   - 国际化中间件（如 `/en` / `/zh` 路径重定向）与认证中间件必须在最顶层显式放行 `/.well-known/*`、`/auth.md` 与 `/llms.txt`，确保始终返回直达 `200 OK` 而非 `302 /login` 或 `307 /en/.well-known/...`。

---

## 四、可执行 `curl` 验证清单（全部 9 个核心端点）

将下列脚本中的 `https://example.com` 与 `https://www.platform.example` 替换为实际待验收域名，逐一执行验证（全部应返回 `HTTP 200` 且符合对应 `Content-Type` 与字段约束）：

```bash
#!/usr/bin/env bash
set -euo pipefail

ORIGIN="${1:-https://example.com}"
PLATFORM_ORIGIN="${2:-https://www.platform.example}"

echo "=== 1. Origin Markdown Negotiation (Accept: text/markdown) ==="
curl -sS -D - -o /tmp/agent-home.md -H "Accept: text/markdown" "${ORIGIN}/" \
  | grep -iE "^(HTTP/|content-type:|vary:|x-markdown-tokens:|content-signal:)"
head -n 10 /tmp/agent-home.md

echo "=== 2. Public HTML RFC 8288 Link Discovery Headers & Private Exclusion ==="
curl -sSI "${ORIGIN}/" | grep -iE "^(HTTP/|link:)"
# 负向校验：API / 私有路由不得协商为 text/markdown
curl -sSI -H "Accept: text/markdown" "${ORIGIN}/api/health" | grep -iE "^(HTTP/|content-type:)" || true

echo "=== 3. RFC 9727 API Catalog (/.well-known/api-catalog) ==="
curl -sS -D - "${ORIGIN}/.well-known/api-catalog" | grep -iE "^(HTTP/|content-type:|access-control-allow-origin:)"
curl -sS "${ORIGIN}/.well-known/api-catalog" | python3 -m json.tool

echo "=== 4. Agent Auth Guide (/auth.md) ==="
curl -sS -D - "${ORIGIN}/auth.md" | grep -iE "^(HTTP/|content-type:)"
curl -sS "${ORIGIN}/auth.md" | head -n 20

echo "=== 5. RFC 8414 OAuth Authorization Server (/.well-known/oauth-authorization-server) ==="
curl -sS -D - "${ORIGIN}/.well-known/oauth-authorization-server" | grep -iE "^(HTTP/|content-type:)"
curl -sS "${ORIGIN}/.well-known/oauth-authorization-server" | python3 -m json.tool

echo "=== 6. OIDC Discovery (/.well-known/openid-configuration) ==="
curl -sS -D - "${ORIGIN}/.well-known/openid-configuration" | grep -iE "^(HTTP/|content-type:)"
curl -sS "${ORIGIN}/.well-known/openid-configuration" | python3 -m json.tool

echo "=== 7. RFC 9728 OAuth Protected Resource (/.well-known/oauth-protected-resource) ==="
curl -sS -D - "${ORIGIN}/.well-known/oauth-protected-resource" | grep -iE "^(HTTP/|content-type:)"
curl -sS "${ORIGIN}/.well-known/oauth-protected-resource" | python3 -m json.tool

echo "=== 8. A2A Agent Card (/.well-known/agent.json) ==="
curl -sS -D - "${ORIGIN}/.well-known/agent.json" | grep -iE "^(HTTP/|content-type:)"
curl -sS "${ORIGIN}/.well-known/agent.json" | python3 -m json.tool

echo "=== 9. Agent Skills Index & MCP Server Card ==="
curl -sS -D - "${ORIGIN}/.well-known/agent-skills/index.json" | grep -iE "^(HTTP/|content-type:)"
curl -sS "${ORIGIN}/.well-known/agent-skills/index.json" | python3 -m json.tool
curl -sS -D - "${ORIGIN}/.well-known/mcp/server-card.json" | grep -iE "^(HTTP/|content-type:)"
curl -sS "${ORIGIN}/.well-known/mcp/server-card.json" | python3 -m json.tool

echo "=== Multi-Domain Canonical Origin Spot-Check (${PLATFORM_ORIGIN}) ==="
curl -sS "${PLATFORM_ORIGIN}/.well-known/api-catalog" | grep -F "${PLATFORM_ORIGIN}"
curl -sSI "${PLATFORM_ORIGIN}/" | grep -i "^link:" | grep -F "${PLATFORM_ORIGIN}"
```
