---
name: xhs-tech-cover-design
description: >-
  Use this skill when the user asks to design, generate, or refine high-contrast
  Xiaohongshu (XHS) or WeChat social covers for AI, developer tools, or tech posts,
  convert dark UI screenshots to bright cream themes, or redact sensitive info
  from screenshots before publishing.
---

# XHS & WeChat High-Contrast Tech Cover Design

Produce crisp, thumb-stopping 3:4 (`1242×1660` or `1200×1600` @2x Retina = `2400×3200`) covers for AI, developer-tool, and engineering workflow posts using deterministic HTML/CSS rendering and headless Chrome.

## High-Traffic Cover Principles

1. **Canvas & Safe Margins**: Strict **3:4 vertical** (`1242×1660` or `1200×1600` @2x Retina) with **≥10% outer safe margins** so Xiaohongshu avatars, titles, and corner badges never clip content.
2. **Feed Contrast**: Reject washed-out grays. Use matte obsidian (`#11100F`) / deep midnight (`#121318`) with one high-saturation anchor (`#B4F71E` lime or blue-violet-magenta gradient), OR crisp white/cream (`#FAF8F5`) + bold black + bright highlight.
3. **3-Layer Typography**:
   - Eyebrow: tracked uppercase English/tech tag (`16–18px`).
   - Main title: **6–12 Chinese characters** (`64–76px`), readable in 1 second on mobile, highlighting **1–2 core words** via color/underline/pill (`#FFD166` or `#B4F71E`).
   - Subtitle: 3-segment benefit summary separated by `|` (`22–26px`).
4. **4 High-Conversion Hook Formulas** (cover hooks grab attention; post title handles search keywords):
   - **Quantified Benefit**: `3 分钟搭建…` / `省下 2 万块！…`
   - **Counter-Intuitive**: `别再这样用 AI 了…`
   - **Audience + Solution**: `独立开发者必备的 4 个…`
   - **Authority / Scarcity**: `实测新特性…` / `建议直接抄作业`

## 4 Cover Templates (Pick by Content Type)

1. **痛点大字报型** (Highest CTR): Solid/subtle gradient + oversized bold title (>50% area) + highlighter box + minimal icon.
2. **强烈对比/反差型** (High completion/engagement): Split-screen Before/After or `❌ vs ✅` workflow comparison.
3. **真实工作流截图型** (High trust, dev/PM audience): Tightly cropped real UI/architecture nodes + floating bold callout tags (never raw 16:9 full-screen dumps).
4. **极简信息图/知识卡片型** (High saves): Clean Notion/PPT/editorial card with clear modular blocks.

## Two Reusable Archetypes

- **Archetype A — Spec-to-Hero Editorial**:
  - Top: Eyebrow + serif hero title + 3-part subtitle.
  - Upper-mid: Dark 2-column monospace Spec/Prompt/Config card (`#0A0A09`, `1px solid #2B2723`) with top-right pill badge.
  - Divider: Centered warm gold caption (`#D4A373`) bridging spec to result.
  - Center Hero: Vibrant gradient backdrop (`#1D4ED8 → #4F46E5 → #7C3AED → #DB2777`) holding frosted glass (`rgba(255,255,255,0.12)`) metric/roster panels + 4 mini stat tiles.
  - Bottom: 4-column alternating Dark/Light cropped UI thumbnail strip + footer/neon pill bar.
- **Archetype B — Neon-Accent Showcase**:
  - Top: Bold category header + neon lime (`#B4F71E`) badge.
  - Center: Light-silver frosted stage card framing dark floating bento cards with glowing progress/activity visuals.
  - Bottom: Full-width `#B4F71E` pill banner with crisp dark callout text.

## Workflow

1. **Sanitize Source Screenshots (Mandatory)**:
   - Inspect all screenshots for private IPs, SSH user@host, internal domains, API keys, or internal/preview model names.
   - Crop tightly to the relevant UI pane and apply clean frosted Gaussian blur boxes via Pillow over any remaining sensitive text.
   - If bright cream (`#FAF8F5`) variants are needed, invert grayscale luminance to `#FAF8F5` / `#1E1E22` while preserving chromatic UI accents.
2. **Author `1200×1600` HTML/CSS Template**:
   - Lock `html, body` to `width: 1200px; height: 1600px; overflow: hidden; box-sizing: border-box;`.
   - Use local system CJK + monospace fonts (`"Songti SC"`, `"PingFang SC"`, `"SF Mono"`, `"Menlo"`).
3. **Render with Headless Chrome**:
   ```bash
   "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
     --headless=new --disable-gpu --hide-scrollbars \
     --window-size=1200,1600 --force-device-scale-factor=2 \
     --screenshot=<output_cover.png> \
     file://<template.html>
   ```
4. **Verify Output Visually**:
   - Inspect `<output_cover.png>` with `read_file`.
   - Confirm: zero text clipping/overflow, balanced vertical spacing, all thumbnails loaded, and zero leaked sensitive strings. Fix CSS and re-render if any defect is found.
