# Schema.org JSON-LD 标准模板（步骤 6 专用）

使用原则：
- **按页面类型输出可直接粘贴的 JSON-LD**，每个模板只包含真实、与页面正文完全一致的字段。
- **绝不删除**页面上已存在且有效的用户评价或评分（`Review` / `AggregateRating`）。
- 所有绝对 URL 统一从品牌主域配置源（如 `src/lib/company.ts` 的 `COMPANY_SITE_URL`）读取，**不得把品牌页的 `url`/`logo` 指向平台控制台域或遗留旧域名**。
- `logo` 使用高分辨率 PNG/WebP（避免低像素 32px favicon 作为品牌主 Logo）。

---

## 1. 首页（Homepage：`Organization` + `WebSite` + 主产品 `SoftwareApplication`）

> 将 `Organization` 细化为最贴近业务的类型（软件公司可用 `Organization` 或 `Corporation` + 清晰 `sameAs`、`contactPoint`、`logo`）。

```json
{
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "Organization",
      "@id": "https://example.com/#organization",
      "name": "Example Corp",
      "alternateName": "Example",
      "url": "https://example.com",
      "logo": {
        "@type": "ImageObject",
        "url": "https://example.com/marketing/brand-logo.png",
        "width": 512,
        "height": 512
      },
      "description": "Example Corp builds AI workspace software, secure connectivity, and open cloud-neutral infrastructure for hosted and self-managed use.",
      "sameAs": [
        "https://github.com/<org-handle>",
        "https://x.com/<org-social-handle>",
        "https://www.linkedin.com/in/<founder-profile>/"
      ],
      "contactPoint": [
        {
          "@type": "ContactPoint",
          "email": "support@example.com",
          "contactType": "customer support",
          "availableLanguage": ["zh", "en"]
        }
      ]
    },
    {
      "@type": "WebSite",
      "@id": "https://example.com/#website",
      "url": "https://example.com",
      "name": "Example Corp",
      "publisher": {
        "@id": "https://example.com/#organization"
      },
      "inLanguage": ["zh", "en"]
    },
    {
      "@type": "SoftwareApplication",
      "@id": "https://example.com/products/product-b#software",
      "name": "Product B",
      "url": "https://example.com/products/product-b",
      "applicationCategory": "DeveloperApplication",
      "operatingSystem": "macOS, Windows, Linux, Android, Web",
      "publisher": {
        "@id": "https://example.com/#organization"
      },
      "offers": {
        "@type": "Offer",
        "price": "0",
        "priceCurrency": "USD",
        "availability": "https://schema.org/InStock"
      },
      "description": "Unified AI workspace connecting models, autonomous agents, tools, and enterprise data for hosted and self-managed teams."
    }
  ]
}
```

---

## 2. 产品 / 服务详情页（`/products/<slug>`）

> 软件类产品使用 `SoftwareApplication`；若为托管云服务/咨询服务，使用 `Service` 或 `Product`（确保 `offers` 价格与 `/prices` 页面完全一致；若存在真实已验证的评分则保留 `aggregateRating`）。

```json
{
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  "@id": "https://example.com/products/product-a#software",
  "name": "Product A",
  "url": "https://example.com/products/product-a",
  "applicationCategory": "NetworkingApplication",
  "operatingSystem": "macOS, Windows, Linux, Android, iOS",
  "softwareVersion": "<以最新 GitHub Release 实际版本号为准>",
  "downloadUrl": "https://github.com/<org-handle>/product-a/releases/latest",
  "image": "https://example.com/marketing/product-a-hero.webp",
  "description": "<与页面首屏 H1/副标题一致的客观描述>",
  "publisher": {
    "@type": "Organization",
    "@id": "https://example.com/#organization",
    "name": "Example Corp",
    "url": "https://example.com"
  },
  "offers": {
    "@type": "Offer",
    "url": "https://example.com/prices",
    "price": "0",
    "priceCurrency": "USD",
    "availability": "https://schema.org/InStock"
  }
}
```

---

## 3. 文章页（`/blogs/<slug>`：`BlogPosting`）

> `author` 必须为**真实个人**（`Person`），包含真实姓名、个人页 `url`（或经验证的 GitHub/LinkedIn `sameAs`）及 `jobTitle`；`datePublished` 与 `dateModified` 使用 ISO-8601 格式且与页面可见日期完全一致。

```json
{
  "@context": "https://schema.org",
  "@type": "BlogPosting",
  "mainEntityOfPage": {
    "@type": "WebPage",
    "@id": "https://example.com/blogs/<slug>"
  },
  "headline": "<文章 H1 标题，建议 <= 110 字符>",
  "description": "<文章摘要，与 meta description 一致>",
  "image": [
    "https://example.com/images/blogs/<slug>-cover.webp"
  ],
  "datePublished": "2026-11-30T08:00:00+08:00",
  "dateModified": "2026-11-30T08:00:00+08:00",
  "inLanguage": "zh",
  "author": {
    "@type": "Person",
    "name": "<真实作者全名，由站长提供>",
    "jobTitle": "<真实职位/领域资历>",
    "url": "https://example.com/about#<author-slug>",
    "sameAs": [
      "https://www.linkedin.com/in/<real-profile>/"
    ]
  },
  "publisher": {
    "@type": "Organization",
    "@id": "https://example.com/#organization",
    "name": "Example Corp",
    "logo": {
      "@type": "ImageObject",
      "url": "https://example.com/marketing/brand-logo.png"
    }
  }
}
```

---

## 4. 面包屑导航（`BreadcrumbList`）

> 所有二级及以下页面（产品页、文章页、文档页、定价页）均输出，并与页面可见面包屑路径逐级一致。

```json
{
  "@context": "https://schema.org",
  "@type": "BreadcrumbList",
  "itemListElement": [
    {
      "@type": "ListItem",
      "position": 1,
      "name": "Home",
      "item": "https://example.com/"
    },
    {
      "@type": "ListItem",
      "position": 2,
      "name": "Products",
      "item": "https://example.com/products"
    },
    {
      "@type": "ListItem",
      "position": 3,
      "name": "Product B",
      "item": "https://example.com/products/product-b"
    }
  ]
}
```

---

## 5. Next.js App Router 安全注入片段

```tsx
export function JsonLd({ data }: { data: Record<string, unknown> }) {
  return (
    <script
      type="application/ld+json"
      // 防止正文包含 </script> 闭合标签造成 XSS 或解析中断
      dangerouslySetInnerHTML={{
        __html: JSON.stringify(data).replace(/</g, "\\u003c"),
      }}
    />
  );
}
```

上线后务必使用 Google Rich Results Test 与 Schema Markup Validator 抽检每个模板各 1 个真实 URL。
