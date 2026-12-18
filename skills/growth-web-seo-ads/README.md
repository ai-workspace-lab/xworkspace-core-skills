# Growth, Web SEO/GEO & Paid Ads (`growth-web-seo-ads`)

一套面向多域名 SaaS 与 AI 产品矩阵的 **第一方（MIT）** 增长、搜索引擎/生成式引擎优化（SEO / AEO / GEO）、AI 爬虫边缘治理与付费广告归因规范。

- **License**: [MIT](../../LICENSE) — Copyright (c) `ai-workspace-lab`
- **适用栈**: Next.js App Router / OpenNext / Cloudflare Workers & WAF / GA4 + GTM + Adspirer / 通用 Web 站点

## Skills Catalog

| Skill | 用途 | 核心能力 |
| :--- | :--- | :--- |
| [`multi-domain-seo-geo-ai-bot-governance`](./multi-domain-seo-geo-ai-bot-governance/SKILL.md) | 四层多域名 SEO / AEO / GEO 与 AI Bot 治理规范 | 定义品牌主域、平台主站、控制台与独立产品域的 Canonical / JSON-LD / 动态 Sitemap & `llms.txt` 边界、AI 爬虫分级与 Cloudflare WAF 防护 |
| [`paid-ads-platform-onboarding`](./paid-ads-platform-onboarding/SKILL.md) | 四大付费广告平台接入、追踪隔离与 5 步复盘闭环 | 覆盖 Google Ads、ChatGPT Ads、X Ads、Reddit Ads 的预算门槛、UTM 规范、GTM/GA4 多域隔离、合规红线与浪费预算清理 |
| [`geo-seo-audit`](./geo-seo-audit/SKILL.md) | 资深顾问式 10 步 GEO / SEO 全面审计 SOP | 覆盖证据驱动规则、反浪费黑名单、步骤 0–9 全流程、E-E-A-T 核查、JSON-LD 模板、标准报告模板与只读线上探针 [`seo_probe.sh`](./geo-seo-audit/scripts/seo_probe.sh) |
| [`web-agent-readiness`](./web-agent-readiness/SKILL.md) | 开放 Web Agent Readiness 实施与通用验收规范（源站原生优先） | 覆盖 4 层 21 项诊断矩阵、源站 `Accept: text/markdown` 内容协商、RFC 9309 `robots.txt` + AI Crawler 规则 + Content Signals、RFC 9727 API Catalog、RFC 8288 `Link` 发现头、`/auth.md`、OAuth/OIDC/Protected Resource、A2A / Skills Index / MCP Server Card / Web Bot Auth / DNS-AID / WebMCP 与 `isitagentready.com` 验收 |
| [`multi-surface-edge-verification`](./multi-surface-edge-verification/SKILL.md) | 多入口生产发布与双通道边缘验收排障规范 | 覆盖隔离 worktree 开发、GHCR Digest 晋级、GitOps + Flagger Canary、`Pod 直连 vs 公网 Nginx / OpenNext Worker` 根因对照、DNS-Only 边界与三重验收闭环 |
| [`xiaohongshu-cua-scheduled-publishing`](./xiaohongshu-cua-scheduled-publishing/SKILL.md) | 小红书创作服务平台 CUA 自动化存草稿与定时发布规范 | 覆盖 20 字标题/1000 字正文红线、必带话题标签、剪贴板中文防乱码、`Cmd+Shift+G` 选图与 PDF 附件上传、内置「定时发布」排期、防重台账与人机安全验证红线 |

## Quick Start

对任意目标站点运行只读技术探针（采集重定向、`robots.txt`、`sitemap.xml`、404 与 Raw HTML SEO/GEO 信号）：

```bash
bash geo-seo-audit/scripts/seo_probe.sh https://example.com
```
