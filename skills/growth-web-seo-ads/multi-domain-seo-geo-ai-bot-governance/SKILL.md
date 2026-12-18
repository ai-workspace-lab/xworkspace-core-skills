---
name: multi-domain-seo-geo-ai-bot-governance
description: >-
  四层多域名矩阵的 SEO / AEO / GEO、robots.txt、llms.txt 与 AI Bot（WAF）治理规范。
  明确公司品牌主站（example.com）、基础 SaaS Core 平台（www.platform.example / console.platform.example）、现役在线产品（product-a.platform.example）
  与预留在线产品（product-b.platform.example / product-c.platform.example）的域名边界、Canonical、JSON-LD、动态 Sitemap/llms.txt
  单源生成、特定 AI 爬虫全站封禁、搜索与 AI 引用白名单保护及边缘发布协同标准。
  当涉及多域名 SEO/GEO 改造、新增产品子域名上线、/panel/ops/ai-bot-policy 规则配置或内容边缘发布时激活。
---

# 多域名 SEO / AEO / GEO 与 AI Bot 治理规范

本规范定义 **Example Corp** 旗下公司品牌主站、基础 SaaS 平台 Core 服务与各独立在线产品域名之间的 **SEO / AEO / GEO 权责边界、爬虫访问策略、结构化数据标准与上线验收清单**。

> **Agent Readiness 配套技能**：若涉及 Cloudflare Agent Readiness Diagnostics（Level 1–3 + Optional Commerce，共 21 项检查）、源站 `Accept: text/markdown` 内容协商、RFC 8288 `Link` 发现头、RFC 9727 `api-catalog`、`/auth.md`、OAuth/OIDC 元数据、A2A `agent.json`、Skills Index 与 MCP Server Card 落地，请协同参考 [`cloudflare-agent-readiness`](../cloudflare-agent-readiness/SKILL.md)。

---

## 一、四层多域名战略矩阵（Single Domain Role Contract）

| 层级 | 域名 | 核心定位 | 可索引性与 SEO/GEO 职责 | `canonical` / JSON-LD 主体 |
| :--- | :--- | :--- | :--- | :--- |
| **1. 公司品牌主页** | `example.com`（`www.` 301 至 apex） | **公司官网（Brand & Corporate Site）** | 全站公开页（`/`、`/products/*`、`/prices`、`/download`、`/docs`、`/blogs`、`/about`、`/company`、`/contact`、`/support`、`/privacy`、`/terms`、`/ebooks`）**关联展示** `www.platform.example`、`console.platform.example`、`product-a.platform.example` 及后续多产品。 | 自指 `https://example.com/...`；持有权威 `Organization`（`@id: https://example.com#organization`）、`WebSite` 及产品目录 `SoftwareApplication`。 |
| **2a. 基础平台服务主页** | `www.platform.example`（`platform.example` 跳 `www.platform.example`） | **基础 SaaS 平台 Core 服务公开主站** | **独立主站定位**，严禁回退或泄露到 `console.platform.example`。放行公开平台页与产品/文档入口；禁止 `/panel/*`、`/admin/*`、`/api/*`、`/internal/*`、`/login`、`/register`。 | 自指 `https://www.platform.example/...`；JSON-LD 声明 `WebSite`（`@id: https://www.platform.example#website`, `url: https://www.platform.example`）并关联 `Organization`（`https://example.com#organization`）。 |
| **2b. 基础平台控制台** | `console.platform.example` | **共享 SaaS Web Console 与知识 Feed** | `/docs`、`/blogs` 公开阅读面放行；控制台工作区 `/panel/*`、`/admin/*`、`/api/*`、`/_next/data/*` 全链路 `Disallow` + `X-Robots-Tag: noindex, nofollow`。不得抢占 `example.com/blogs` 的 Canonical。 | 自身静态/受控元数据（`noindex` 保护管理面）；独立输出专属 `/llms.txt` 与 `https://console.platform.example/blogs/sitemap.xml`。 |
| **3. 现役在线产品与服务** | `product-a.platform.example` | **Product A 在线产品独立入口站** | **只放开精选公开落地与转化路由**：`/`、`/referral`、`/download`、`/prices`、`/support`、`/privacy`、`/terms`；私有路径 `/panel/*`、`/admin/*`、`/api/*`、`/internal/*`、`/login`、`/register`、`/referrals/*` 严格 `Disallow` + `noindex, nofollow`。 | 自指 `https://product-a.platform.example/...`（含 `/referral` -> `https://product-a.platform.example/referral`）；JSON-LD 声明 `WebSite` + `SoftwareApplication`（`Product A`）+ `BreadcrumbList`，引用 `#organization`。 |
| **4. 预留后续在线产品域名** | `product-b.platform.example`<br>`product-c.platform.example` | **Product B / Product C 未来独立在线产品与服务** | 上线前均视为尚未开放或内部域（按 `internal` 兜底 `Disallow: /` + `noindex`）；正式上线开放公开页时，必须复用与 `product-a.platform.example` 同等的产品独立域规范（见第四节接入清单）。 | 上线后自指 `https://product-b.platform.example/...` 与 `https://product-c.platform.example/...`；各自拥有独立 `WebSite`、`SoftwareApplication`、`Sitemap` 与 `/llms.txt`，`publisher`/`author` 统一归口 `https://example.com#organization`。 |

> **未登记 `*.platform.example` 子域默认兜底**：`accounts.platform.example`、UAT/SIT 预览域名及任何未登记内部域名统一落入 `internal` Profile：`robots.txt` 返回 `User-Agent: * / Disallow: /`，HTTP Header 返回 `X-Robots-Tag: noindex, nofollow`。

---

## 二、Robots、AI Bot 策略与 WAF 边缘治理

### 1. 三类爬虫访问分级（全站统一铁律）

| 策略组 | User-Agent 清单 | `robots.txt` 策略 | WAF 边缘动作 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| **强制全站封禁（Anthropic）** | `ClaudeBot`、`Claude-SearchBot`、`Claude-User`、`Claude-Agent` | 全域名显式 `Disallow: /*`（或 `Disallow: /`） | `/panel/ops/ai-bot-policy` **强制锁定**，默认以 **拒绝（Block / 403）** 下发 Cloudflare WAF | 四个 UA 缺一不可；严禁被可见度白名单或误操作清空（若站方策略调整，须经统一治理配置变更）。 |
| **受保护搜索与 AI 引用白名单** | `Googlebot`、`Bingbot`、`OAI-SearchBot`、`ChatGPT-User`、`PerplexityBot`、`Perplexity-User`、`Applebot`、`DuckAssistBot`、`GrokBot`、`xAI-Bot` | 各站公开路由明确 `Allow` | **严禁写入 WAF 拒绝规则**（前后端 `sanitizeBlockedBots` 双重拦截踢出） | 保障 Google/Bing 收录及 ChatGPT、Perplexity、Apple、DuckDuckGo、xAI/Grok 检索引用可见度。 |
| **可选内容路径限制组** | `Baiduspider`、`Bytespider`、`TikTokSpider`、`Doubaobot`、`Sogou`、`TencentBot` | 在 `example.com` 允许首页与产品概览，拦截 `/docs/`、`/blog/`、`/blogs/`、`/ebooks/`、`/products/open-platform` | 在 `/panel/ops/ai-bot-policy` 按需勾选观察/质询/拒绝 | 保护原创技术文档与长文章免受低回报批量采集。 |

### 2. 运营控制入口：`/panel/ops/ai-bot-policy`
- **页面路由与权限**：`/panel/ops/ai-bot-policy`（仅 `admin` / `operator` 可见；旧路径 `/panel/ops/crawler-protection` 自动兼容重定向）。
- **核心模块**：
  1. **多站点 SEO/AEO/GEO 可见度基线**（`/api/ops/ai-bot-policy/baseline`，限定白名单域名防 SSRF）：实时巡检各站 `robots.txt`、是否被 Cloudflare Managed `robots.txt` 覆盖、受限 UA 拦截完备度、`Sitemap`、`/llms.txt`、`canonical` 是否误指向 `console.platform.example`、以及 `JSON-LD` 实体类型。
  2. **搜索与 AI 引用放行清单**：只读锁定白名单，防止误拦截。
  3. **WAF 边缘拦截下发**：对接 Cloudflare Rulesets API / Webhook，管理 Cloudflare API Token 表单时 `secret` 必须使用 `autocomplete="off"`。

### 3. 已知边缘覆盖陷阱（上线必须核对）
1. **Cloudflare Managed `robots.txt`（AI Crawl Control）**：若 Cloudflare Zone（如 `platform.example` Zone ID `<CLOUDFLARE_ZONE_ID>`）在 Dashboard 开启 Managed `robots.txt` / Content Signals，会直接覆盖源站 `robots.ts` 且可能放行未授权爬虫（如 `Claude-SearchBot` / `Claude-User` / `Claude-Agent`）。必须到 Cloudflare Dashboard 关闭该托管开关。
2. **`frontend-router` Worker `/robots.txt` 静态短路**：若 Cloudflare 前置 Worker 在网关层拦截并返回静态 `Allow: /` 模板，会绕过源站动态 `src/app/robots.ts`；需确认 `/robots.txt` 与 `/llms.txt` 均透传源站或同步按 Host 规则渲染。
3. **K3s Pod 持久化 WAF Token**：控制台服务（如 `web-saas-console`）需通过 Vault / `ExternalSecret` 注入 `CLOUDFLARE_API_TOKEN` 与 `CLOUDFLARE_ZONE_TAG`，避免仅写入容器本地临时文件在重建后失效。

---

## 三、SEO / AEO / GEO 技术规范与代码事实源

1. **动态 `/llms.txt` ↔ 动态 `/sitemap.xml` 单一事实源**：
   - `src/app/sitemap.ts` 与 `src/app/llms.txt/route.ts` 共享同一套 per-host 路由清单与目录加载器（`src/lib/public-sitemap.ts` + `src/server/publicHostCatalog.ts`），严禁各站共用静态 `public/llms.txt`（运行时根目录不得保留 `public/llms.txt` 遮蔽动态 Route Handler，仅在 `static-dashboard` 构建导出 `out/llms.txt`）。
   - `example.com`、`www.platform.example`、`console.platform.example`、`product-a.platform.example`（及后续预留产品域）各自返回匹配自身公开面的 `llms.txt` 与 `sitemap.xml`，且静态路由条目必须携带真实 `lastModified`（不得缺失 `<lastmod>`）。
2. **多语言 `<html lang>` 与双向 `hreflang`**：
   - 根布局（`src/app/layout.tsx`）通过请求头/Cookie（`x-language` / `app.language` / `accept-language`）动态输出 `<html lang="zh|en">` 与 `openGraph.locale`。
   - 公开战略页面通过 `buildLanguageAlternates()` 输出对应当前 Host 的双向 `alternates.languages`（`zh` / `en` / `x-default`）。
3. **结构化数据（JSON-LD）与安全输出**：
   - 全部 `<script type="application/ld+json">` 必须做 `JSON.stringify(...).replace(/</g, '\\u003c')` 转义防 XSS。
   - **产品/价格/下载/文档/推荐页**：必须包含 `BreadcrumbList`；产品页附 `SoftwareApplication`。
   - **博客集群（`services/content-service` → `cf_content_edge`）**：
     - `/blogs` 列表页输出 `CollectionPage` + `BreadcrumbList`、`canonical="https://example.com/blogs"`、完整 `<title>` 与 `<meta name="description">`。
     - `/blogs/<slug>` 详情页输出 `BlogPosting` + `BreadcrumbList`，读取 frontmatter 真实 `datePublished` / `dateModified`（`lastmod`）与真实 `author`（`Person`，缺省回退 `Organization: Example Corp`，严禁虚构作者）。
     - 当通过 `console.platform.example` 等内部别名访问 `content-edge` 时，强制响应 `X-Robots-Tag: noindex, nofollow` 并按 Host 隔离缓存键。

---

## 四、预留在线产品域（`product-b.platform.example` / `product-c.platform.example`）上线接入清单

当正式启用 `product-b.platform.example` 或 `product-c.platform.example` 时，按以下固定顺序一次性接齐：

1. **Host 策略注册（`portal/src/lib/seoHostPolicy.ts`）**：
   - 在 `SiteHostProfile` 中新增产品标识（如 `"product-b"` / `"product-c"`），定义专属 Origin 常量与公开白名单路由常量，并加入 `BASELINE_MANAGED_SITES` 供管理后台巡检。
2. **边缘入口与路由映射（`portal/src/middleware.ts` & GitOps Ingress / Fluxgate）**：
   - 为产品域名配置根路径重写或独立入口页，确保匿名公开页可直达 `200 OK`，同时维持 `/panel/*`、`/admin/*`、`/api/*`、`/login`、`/register` 的登录守卫与 `X-Robots-Tag: noindex, nofollow`。
3. **Crawler & Discovery 三件套同步**：
   - `src/app/robots.ts`：加入该域的 `case`（禁受限爬虫 UA、禁私有前缀、放行公开产品路径 + 自有 `Sitemap`）。
   - `src/app/sitemap.ts` & `src/lib/public-sitemap.ts`：返回该域公开路由与 `lastModified`。
   - `src/app/llms.txt/route.ts`：新增该产品的专属 `llms.txt` 段落，链接与动态 sitemap 完全对齐。
4. **Metadata 与结构化数据**：
   - 相关页面 `generateMetadata` 调用 `resolvePublicOrigin` 与 `buildLanguageAlternates`，确保 `canonical` 与 `og:url` 自指当前产品域。
   - `src/app/layout.tsx` 的 `buildJsonLdGraph` 新增对应 `WebSite` 与 `SoftwareApplication`（`publisher`/`author` 引用 `https://example.com#organization`），各落地页附 `BreadcrumbList`。
   - 同步更新 `example.com` 公司主站产品矩阵与 `llms.txt` 关联展示链接。
5. **Cloudflare WAF 与上线验收**：
   - 在 `/panel/ops/ai-bot-policy` 验证新域名基线全绿，对 Zone 下发受限 UA WAF Block，并用 `curl` 验证公开页 `200 + canonical + JSON-LD + llms.txt` 与受限 UA `403`。

---

## 五、核心代码与仓库位置速查

- **Portal 多域名策略、路由与动态目录**：
  - `apps/portal`: `src/lib/seoHostPolicy.ts`、`src/lib/public-sitemap.ts`、`src/server/publicHostCatalog.ts`、`src/lib/seoBreadcrumbs.ts`、`src/components/seo/BreadcrumbJsonLd.tsx`
  - `apps/portal`: `src/app/robots.ts`、`src/app/sitemap.ts`、`src/app/llms.txt/route.ts`、`src/app/layout.tsx`、`src/middleware.ts`
  - `apps/portal`: `src/modules/extensions/builtin/user-center/ops/components/AiBotPolicyCenter.tsx`、`src/app/api/ops/ai-bot-policy/baseline/route.ts`、`src/server/waf/policy.ts`
- **博客与文档边缘服务**：
  - `services/content-service`: `sites/blogs/`、`workers/content-edge/src/index.ts`、`internal/http/public_blogs.go`
- **边缘路由与发布晋级**：
  - `workers/frontend-router`（Cloudflare Worker 入口）
  - `infra/gitops`: `services/<prod-cluster>/web-saas-prod/helmrelease.yaml`、`services/<prod-cluster>/ingress-prod/fluxgate-helmrelease.yaml`
