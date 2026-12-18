# Level 3 高级集成协议细则与统一验收参考

本文档作为 [`SKILL.md`](../SKILL.md) 的按需扩展参考（Progressive Disclosure），提供 **Web Agent Readiness Level 3 全部 8 项协议** 的标准契约、源站原生实现示例、可选平台增强提示与 `isitagentready.com` API 验收路径。

> **开源脱敏约束**：文中示例统一使用 `example.com` / `www.platform.example` 与占位公钥，可直接复用或同步至上游开源仓库。

---

## 1. OAuth / OIDC Discovery（OIDC 1.0 / RFC 8414）

- **目标**：暴露标准化 OAuth 2.0 / OpenID Connect 发现元数据，使 Agent 能自动解析授权、令牌与公钥端点。
- **核心要求**：
  - 在 `/.well-known/openid-configuration`（OIDC）或 `/.well-known/oauth-authorization-server`（OAuth 2.0）返回 `HTTP 200` 与 `application/json; charset=utf-8`。
  - 必须包含：`issuer`、`authorization_endpoint`、`token_endpoint`、`jwks_uri`、`grant_types_supported`、`response_types_supported`。
  - 建议声明 PKCE `code_challenge_methods_supported: ["S256"]` 与 `scopes_supported`。
- **可选平台提示**：Cloudflare Access 可作为身份提供方，或通过源站/边缘路由代理身份中心元数据。
- **验收字段**：`checks.discovery.oauthDiscovery.status === "pass"`

```json
{
  "issuer": "https://accounts.example.com",
  "authorization_endpoint": "https://accounts.example.com/oauth/authorize",
  "token_endpoint": "https://accounts.example.com/oauth/token",
  "userinfo_endpoint": "https://accounts.example.com/oauth/userinfo",
  "jwks_uri": "https://accounts.example.com/.well-known/jwks.json",
  "grant_types_supported": ["authorization_code", "refresh_token"],
  "response_types_supported": ["code"],
  "code_challenge_methods_supported": ["S256"],
  "subject_types_supported": ["public"],
  "id_token_signing_alg_values_supported": ["RS256"],
  "scopes_supported": ["openid", "profile", "email"]
}
```

---

## 2. OAuth Protected Resource Metadata（RFC 9728）

- **目标**：声明受保护资源的标识与权威授权服务器列表，指导未鉴权 Agent 完成鉴权闭环。
- **核心要求**：
  - `GET /.well-known/oauth-protected-resource` 返回 `HTTP 200` 与 `application/json; charset=utf-8`。
  - 必须包含 `resource`（当前资源标识 URL）与 `authorization_servers`（OAuth/OIDC `issuer` URL 数组）。
  - 可选包含 `scopes_supported`、`bearer_methods_supported: ["header"]`、`resource_documentation`。
  - 建议在受保护接口返回 `401 Unauthorized` 时附带响应头：
    `WWW-Authenticate: Bearer resource_metadata="https://example.com/.well-known/oauth-protected-resource"`
- **可选平台提示**：可通过 Cloudflare Workers 提供元数据端点并配合 Access 作为授权服务器，或直接在源站 Route Handler 输出。
- **验收字段**：`checks.discovery.oauthProtectedResource.status === "pass"`

---

## 3. A2A Agent Card（A2A Protocol Specification）

- **目标**：遵循 Agent2Agent 协议发布标准化的 Agent 能力名片，供外部 Agent 自动发现并调用接口。
- **核心要求**：
  - 规范端点：`GET /.well-known/agent-card.json` 返回 `HTTP 200` 与 `application/json; charset=utf-8`（可按需保留 `/.well-known/agent.json` 作向后兼容别名）。
  - 必须包含：`name`、`version`、`description`、`supportedInterfaces`（含服务 URL 与传输协议绑定）、`capabilities` 与 `skills`（每项含 `id`、`name`、`description`）。
- **可选平台提示**：Cloudflare Agents SDK 支持在 Workers 上构建 A2A 兼容 Agent。
- **验收字段**：`checks.discovery.a2aAgentCard.status === "pass"`

```json
{
  "name": "Example Platform Agent",
  "version": "1.0.0",
  "description": "Public discovery card for Example Platform capabilities.",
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
      "name": "Public Catalog & Documentation Discovery",
      "description": "Discover public products, APIs, and documentation."
    }
  ]
}
```

---

## 4. Agent Skills Discovery Index（Agent Skills Discovery RFC v0.2.0）

- **目标**：按机器可读目录索引站点提供的标准 Agent 技能产物及完整性哈希。
- **核心要求**：
  - `GET /.well-known/agent-skills/index.json` 返回 `HTTP 200` 与 `application/json; charset=utf-8`。
  - `$schema` 字段必须严格设置为 `https://schemas.agentskills.io/discovery/0.2.0/schema.json`。
  - `skills` 数组每项必须包含：
    - `name`：小写字母、数字与连字符（`^[a-z0-9-]+$`）
    - `type`：仅限 `"skill-md"`（单个 `SKILL.md`）或 `"archive"`（打包归档）
    - `description`：简要描述技能用途
    - `url`：指向公开技能产物（`SKILL.md` 或压缩归档）的 URL
    - `digest`：产物的 SHA-256 校验值，格式为 `sha256:{hex}`
- **验收字段**：`checks.discovery.agentSkills.status === "pass"`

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

> 工程提示：在构建脚本或路由初始化时基于实际 `SKILL.md` 文件字节流实时计算 `crypto.createHash("sha256").update(content).digest("hex")`，避免手写哈希与产物内容漂移。

---

## 5. MCP Server Card（SEP-1649）

- **目标**：发布 Model Context Protocol 服务器卡片，声明传输入口与工具/资源/提示词能力。
- **核心要求**：
  - `GET /.well-known/mcp/server-card.json` 返回 `HTTP 200` 与 `application/json; charset=utf-8`。
  - 包含 `serverInfo`（`name`, `version`）、传输 `endpoint` URL（如 Streamable HTTP 传输的 `/mcp` 或 `/api/mcp`）与 `capabilities`（`tools`, `resources`, `prompts`）。
  - 安全约束：若站点尚未上线真实可用的 `/mcp` 端点，严禁虚构死链，应如实标注能力状态或推迟上线。
- **可选平台提示**：Cloudflare Agents SDK / Workers 可原生承载带 Server Card 的 MCP Server。
- **验收字段**：`checks.discovery.mcpServerCard.status === "pass"`

---

## 6. Web Bot Auth（IETF WebBotAuth WG / RFC 9421）

- **目标**：让站点自建或对外通信的 Bot / Agent 能通过 HTTP Message Signatures 完成可验证加密身份标识。
- **核心要求**：
  - 在 `GET /.well-known/http-message-signatures-directory` 发布 **JWKS**（JSON Web Key Set），且至少包含 1 个用于验签的公钥。
  - 出站 Bot / Agent HTTP 请求须使用对应私钥签名，并附带 `Signature-Agent` 与 `Signature-Input` 请求头（配合 `Signature`）。
- **可选平台提示**：Cloudflare Web Bot Auth 提供开箱即用的签名校验能力。
- **验收字段**：`checks.botAccessControl.webBotAuth.status === "pass"`

```json
{
  "keys": [
    {
      "kty": "OKP",
      "crv": "Ed25519",
      "kid": "bot-signing-key-2026-01",
      "use": "sig",
      "alg": "EdDSA",
      "x": "<base64url-public-key>"
    }
  ]
}
```

---

## 7. DNS for AI Discovery（DNS-AID）

- **目标**：通过 DNS 服务发现让 Agent 无需先行 HTTP 嗅探即可零跳定位可用端点与 ALPN 协议。
- **核心要求**：
  - 在域名的 `_agents` 命名空间下发布记录，例如 `_index._agents.example.com` 或 `_a2a._agents.example.com`。
  - 使用 ServiceMode `SVCB` 记录（或针对 HTTPS 端点的 `HTTPS` 记录），声明 `alpn` 与连接参数（如 `port`、`mandatory`）。
  - 实验性自定义 DNS-AID 参数在正式 IANA 注册前须使用数字形式 `keyNNNNN` SvcParamKey。
  - **必须开启 DNSSEC**：所在权威 DNS Zone 须启用 DNSSEC 签名，确保验证解析器返回已认证数据（AD flag）。
- **标准 DNS 记录示例**：

```dns
_a2a._agents.example.com. 3600 IN SVCB 1 agent.example.com. alpn="a2a" port=443 mandatory=alpn,port
```

- **校验解析器行为**：`isitagentready.com` 扫描器默认使用 Cloudflare DoH（`https://cloudflare-dns.com/dns-query`），解析层异常时自动回退至 Google DoH（`https://dns.google/resolve`）；库调用方可通过 `ScanOptions.dohResolverUrl` 覆盖解析器（此时禁用回退）。
- **验收字段**：`checks.discoverability.dnsAid.status === "pass"`

---

## 8. WebMCP（浏览器 `navigator.modelContext`）

- **目标**：在浏览器页面运行时向嵌入式或浏览器侧 AI Agent 暴露结构化交互工具。
- **核心要求**：
  - 页面加载后检测并调用 `navigator.modelContext.registerTool()` 注册核心站点能力（搜索、导航、数据检索等）。
  - 每个工具须包含 `name`、`description`、`inputSchema`（JSON Schema）与 `execute` 异步回调。
  - 使用 `AbortController` 的 `signal` 参数管理生命周期，组件卸载或路由切换时自动注销工具。
  - **加载约束**：扫描器通过在真实浏览器中加载页面来检测，须确保注册脚本在首屏/水合后自动执行。
- **验收字段**：`checks.discovery.webMcp.status === "pass"`

```ts
export function registerPublicWebMcpTools(): () => void {
  const controller = new AbortController();
  const modelContext =
    typeof navigator !== "undefined"
      ? (navigator as Navigator & {
          modelContext?: {
            registerTool?: (
              tool: {
                name: string;
                description: string;
                inputSchema: Record<string, unknown>;
                execute: (input: Record<string, unknown>) => Promise<unknown>;
              },
              options?: { signal?: AbortSignal }
            ) => void;
          };
        }).modelContext
      : undefined;

  if (modelContext?.registerTool) {
    modelContext.registerTool(
      {
        name: "search_public_docs",
        description: "Search public documentation, products, and API specifications.",
        inputSchema: {
          type: "object",
          properties: {
            query: { type: "string", description: "Search keywords" }
          },
          required: ["query"]
        },
        execute: async ({ query }) => ({
          url: `/docs?q=${encodeURIComponent(String(query ?? ""))}`
        })
      },
      { signal: controller.signal }
    );
  }

  return () => controller.abort();
}
```

---

## 9. `POST https://isitagentready.com/api/scan` 完整检查项映射表

| 层级 | 检查项 | JSON 状态路径 | 通过值 |
| :--- | :--- | :--- | :--- |
| Level 1 | `robots.txt` | `checks.discoverability.robotsTxt.status` | `"pass"` |
| Level 1 | `sitemap.xml` | `checks.discoverability.sitemap.status` | `"pass"` |
| Level 3 | `OAuth/OIDC Discovery` | `checks.discovery.oauthDiscovery.status` | `"pass"` |
| Level 3 | `OAuth Protected Resource` | `checks.discovery.oauthProtectedResource.status` | `"pass"` |
| Level 3 | `A2A Agent Card` | `checks.discovery.a2aAgentCard.status` | `"pass"` |
| Level 3 | `Agent Skills Index` | `checks.discovery.agentSkills.status` | `"pass"` |
| Level 3 | `MCP Server Card` | `checks.discovery.mcpServerCard.status` | `"pass"` |
| Level 3 | `Web Bot Auth` | `checks.botAccessControl.webBotAuth.status` | `"pass"` |
| Level 3 | `DNS-AID` | `checks.discoverability.dnsAid.status` | `"pass"` |
| Level 3 | `WebMCP` | `checks.discovery.webMcp.status` | `"pass"` |
