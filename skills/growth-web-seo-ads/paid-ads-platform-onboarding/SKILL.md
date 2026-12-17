---
name: paid-ads-platform-onboarding
description: >-
  Google Ads (ads.google.com)、ChatGPT Ads (ads.openai.com)、X Ads (ads.x.com) 与
  Reddit Ads (ads.reddit.com) 的接入流程、资格与预算规则、多域名追踪隔离（GA4/GTM/Pixel）、
  合规口径及对接后的数据分析与复盘方法论。适用于广告开户、Adspirer 绑定、UTM 规范、
  转化追踪验证及跨渠道 ROI / 浪费预算分析。
---

# Paid Ads Platform Onboarding & Attribution Skill

面向 **Example Corp** 产品矩阵（`example.com` / Product B、`product-a.platform.example` / Product A、`www.platform.example`）的付费广告接入、追踪隔离、合规投放与分析闭环指南。

---

## 一、四大广告平台全景对照（分别有哪些）

| 平台 | 官方入口 | 核心广告形式与版位 | 账户门槛与最低预算 | 核心定向方式 | 追踪与 Adspirer 状态 | 首推产品 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Google Ads** | `https://ads.google.com` | Search（搜索文本广告）、Performance Max (PMax)、Demand Gen、Display（再营销） | 账户保底 **\$0**；按日预算灵活出价（CPC / tCPA / tROAS） | 高意图搜索词、自定义受众、访问者再营销 | GTM (`GTM-XXXXXXXX`) + GA4 (`G-XXXXXXXXXX`) + Enhanced Conversions；**Adspirer 已支持**（绑定具体 Ad Account，非 MCC） | `example.com`（P0）、`www.platform.example` |
| **ChatGPT Ads** | `https://ads.openai.com` | 对话结果页原生推荐位；**仅展示给 Free 与 Go 成年用户**（Plus/Pro/Business/Enterprise/Edu 无广告） | 账户保底 **\$0**；USD 单计划最低日预算 **\$25/天**（7 天滚动均值控制，单日上限 2×、周上限 7×） | 对话意图上下文 + 地域定向（新号验证初期先限主体所在国即美国本土，稳定后扩全球） | UTM + GTM/GA4；**Adspirer 已支持**（`ChatGPT Ads → Connect`） | `example.com`（Product B AI Workspace，P1） |
| **X Ads** | `https://ads.x.com` | Promoted Posts、Website Cards、Follower Ads | 账户保底 **\$0**；小预算 \$10–\$30/天可冷启动（CPC / CPM / CPE） | 关键词、Follower Look-alikes（AI/开源/云原生 KOL 粉丝相似人群）、兴趣定向（联动 `<org-social-handle>`） | X Pixel（经 GTM）+ CAPI + UTM；**Adspirer Coming soon (`Request`)**，期间用 GA4 UTM + 原生报表 | `example.com`、开发者内容引流 |
| **Reddit Ads** | `https://ads.reddit.com` | Promoted Posts、Conversation Placement（帖子评论区顶部高转化位）、Free-Form Ads | 账户保底 **\$0**；单计划最低约 **\$5/天**（CPC / CPM） | 精准 Subreddit 社区（`r/selfhosted`、`r/LocalLLaMA`、`r/devops`、`r/ClaudeAI`）+ 关键词 | Reddit Pixel（经 GTM）+ CAPI + UTM；**Adspirer Coming soon (`Request`)**，期间用 GA4 UTM + 原生报表 | `example.com`（自建/开源方案）、技术社区 |

> [!TIP]
> - **可选高性价比补充**：**Microsoft Advertising**（`https://ads.microsoft.com`，可一键导入 Google Ads 系列，覆盖 Windows/Edge 办公桌面流量，Adspirer 已支持）。
> - **按需/跳过渠道**：**LinkedIn Ads** 仅在推广高客单价企业版/年度合同再接入；**Amazon / Walmart / TikTok / Pinterest Ads** 对开发者 SaaS 不适配，直接跳过。

---

## 二、多域名追踪与归因隔离边界

1. **`example.com`（`brand` Profile）**：
   - GTM 容器：`GTM-XXXXXXXX`
   - GA4 衡量 ID：`G-XXXXXXXXXX`（数据流：`example.com`，数据流 ID：`<GA4_STREAM_ID>`）
   - 广告 Pixel（Google Tag / X Pixel / Reddit Pixel 等）统一经 `GTM-XXXXXXXX` 注入管理，不手写散落在组件源码中。
2. **严格隔离其他域名**：
   - `www.platform.example`、`product-a.platform.example`、`console.platform.example` **严禁加载** `GTM-XXXXXXXX` 或 `G-XXXXXXXXXX`（已在 `src/lib/siteAnalytics.ts` 按 `hostProfile === "brand"` 隔离，并在 `src/lib/siteAnalytics.test.ts` 固化单测）。
   - `product-a.platform.example` 需注意静态 `index.html` 与 SSR 边界，禁止因 Nginx `try_files` 误载品牌站 HTML 与脚本。
3. **统一 UTM 命名规范（跨 4 平台打通 GA4 归因的关键）**：
   - 所有推广落地链接必须携带标准化 UTM：
     - `utm_source`: `google` | `chatgpt` | `x` | `reddit`
     - `utm_medium`: `cpc` | `paid_ai` | `paid_social`
     - `utm_campaign`: `<product>_<region>_<goal>_<YYYYMM>`（如 `product_b_us_signup_202612`）
     - `utm_content`: `<creative_or_placement>`（如 `card_selfhost_v1`、`conv_placement`）
     - `utm_term`: `<keyword_or_subreddit>`（如 `selfhosted_ai`、`r_localllama`）

---

## 三、开户与合规养号纪律

1. **用 `example.com`（Product B）做新号冷启动与身份核验**：
   - `ads.openai.com`、`ads.google.com`、`ads.x.com`、`ads.reddit.com` 均以 **Example Corp** 主体与 **`https://example.com`** 为首投落地页，积累稳定付费消耗与过审历史。
2. **`Product A`（安全互联产品）广告与落地页合规红线**：
   - 投放描述必须使用 **Zero-Trust Overlay / Encrypted Remote Networking / Developer Connectivity** 等企业安全与开发者互联口径，**严禁**出现规避审查、敏感代理/VPN 营销措辞，以免连带主账户被拒审或封户。
3. **Adspirer 绑定规范**：
   - 绑定具体的投放 **Ad Account**（Admin 权限），**不要**绑定 MCC 或 Business Manager 层级；同时连接对应的 GA4（`G-XXXXXXXXXX`）、GSC 与 GTM（`GTM-XXXXXXXX`）。

---

## 四、对接后如何分析结果（5 步闭环方法论）

对接完成后，遵循「先查追踪准确度 → 再看跨盘 Scorecard → 下钻词与人群 → 砍浪费 → 修漏斗」五步：

1. **Step 1 · 追踪与连接健康审计（先保证数没错）**：
   - 对已接入 Adspirer 的平台（Google Ads / ChatGPT Ads + GA4 / GTM），先运行 `adspirer-analytics-status` 与 `adspirer-analytics-tracking-audit` / `adspirer-analytics-conversion-tracking`。
   - 检查重点：`page_view` / `sign_up` / `begin_checkout` / `purchase` 是否单次触发（无重复计数）、增强型转化是否就绪、GA4 与广告平台转化数差异是否在合理窗口内。
2. **Step 2 · 跨渠道周/月 Scorecard 对比（决定预算往哪倾）**：
   - 调用 `adspirer-analytics-performance-review` / `adspirer-analytics-cross-channel` 汇总 Google Ads 与 ChatGPT Ads；同步按 `utm_source=x` / `utm_source=reddit` 在 GA4 拉取转化数并结合原生后台消耗算出统一口径指标：
     - **曝光与点击效率**：CTR、CPC
     - **获客与变现**：有效注册率（Click → Signup）、CAC / CPA、付费转化率、ROAS / LTV:CAC
3. **Step 3 · 单平台深度下钻（找赢家词、版位与素材）**：
   - 调用 `adspirer-analytics-platform-reports` 下钻到具体维度：
     - **Google Ads**：Campaign → Ad Group → **Search Terms（搜索词）**
     - **ChatGPT Ads**：对话意图场景与美区人群响应对比
     - **X Ads**：卡片样式、KOL 相似人群组（Look-alikes）对比
     - **Reddit Ads**：单个 **Subreddit** 与 **Conversation Placement vs Feed** 对比
4. **Step 4 · 浪费预算排查与否定清理（立即止血）**：
   - 调用 `adspirer-analytics-wasted-spend` 与 `adspirer-analytics-competitor-research`，按条件导出并清理：
     - 累计消耗达到 **`2× 目标 CPA` 仍零关键事件/零注册** 的搜索词、Subreddit 或创意组 → 加入否定关键词（Negative Keywords）或暂停投放。
5. **Step 5 · 归因与站内漏斗诊断（修产品和落地页）**：
   - 调用 `adspirer-analytics-attribution` 与 `adspirer-analytics-web-analytics`，对照「平台归因转化 vs GA4 实际 `G-XXXXXXXXXX` 漏斗」：
     - **高 CTR + 高跳出率（>70%）**：关键词/文案承诺与 `example.com` 首屏价值不匹配 → 优化落地页首屏与对应分流页。
     - **高注册 + 低激活/低付费**：引导链路或试用门槛问题 → 优化注册后 Onboarding（不急于在广告端加价）。

### 调优决策红绿线
- **止损线**：单组消耗达 **`2×–3× 目标 CPA`** 且无核心转化信号 → 立即缩减/关停并加否定词。
- **扩量线**：连续 **7 天** CPA 达标且 GA4 留存健康 → 单次加预算不超过 **20%–30%**，避免打乱平台出价算法学习期。
