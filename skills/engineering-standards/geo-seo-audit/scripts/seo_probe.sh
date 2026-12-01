#!/usr/bin/env bash
# ==============================================================================
# GEO / SEO Live Technical Probe (Read-Only)
# Collects factual evidence for Steps 2, 3, 4, and 6 of geo-seo-audit:
#   - HTTP->HTTPS & www<->apex redirect chain (301 vs 302)
#   - robots.txt search & AI crawler access + Sitemap directive
#   - sitemap.xml host consistency, URL count, lastmod coverage
#   - 404 status code & strategic recovery links
#   - Raw HTML (no-JS) SEO/GEO tags, H1s, meta keywords, hreflang, JSON-LD, TTFB
#
# Usage:
#   bash seo_probe.sh https://example.com [/path1 /path2 ...]
# ==============================================================================

set -euo pipefail

BASE_URL="${1:-https://example.com}"
BASE_URL="${BASE_URL%/}"
shift || true

if [[ $# -gt 0 ]]; then
  PATHS=("$@")
else
  PATHS=(
    "/"
    "/products"
    "/products/product-a"
    "/products/product-b"
    "/pricing"
    "/download"
    "/docs"
    "/blogs"
    "/about"
    "/contact"
    "/privacy"
    "/terms"
  )
fi

UA="Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)"
HOST="${BASE_URL#https://}"
HOST="${HOST#http://}"
HOST="${HOST%%/*}"
APEX_HOST="${HOST#www.}"

echo "# GEO / SEO Live Technical Probe Report"
echo "- **Target**: \`${BASE_URL}\`"
echo "- **Timestamp (UTC)**: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo ""

echo "## 1. Redirect Hygiene (HTTP -> HTTPS & www <-> apex)"
echo "| Probe URL | HTTP Status | Location |"
echo "| :--- | :---: | :--- |"
for probe_url in "http://${APEX_HOST}/" "https://www.${APEX_HOST}/" "http://www.${APEX_HOST}/" "https://${APEX_HOST}/"; do
  out=$(curl -sS -m 15 -o /dev/null -A "${UA}" -w "%{http_code}\t%{redirect_url}" "${probe_url}" 2>/dev/null || echo "ERR\t-")
  code="${out%%$'\t'*}"
  loc="${out#*$'\t'}"
  [[ -z "${loc}" ]] && loc="-"
  echo "| \`${probe_url}\` | \`${code}\` | \`${loc}\` |"
done
echo ""

echo "## 2. robots.txt (Search & AI Bots + Sitemap)"
ROBOTS_TMP=$(mktemp)
trap 'rm -f "${ROBOTS_TMP}"' EXIT
ROBOTS_CODE=$(curl -sS -m 15 -A "${UA}" -w "%{http_code}" -o "${ROBOTS_TMP}" "${BASE_URL}/robots.txt" 2>/dev/null || echo "ERR")
echo "- **URL**: \`${BASE_URL}/robots.txt\` (HTTP \`${ROBOTS_CODE}\`)"

if [[ "${ROBOTS_CODE}" == "200" ]]; then
  python3 - "${ROBOTS_TMP}" "${APEX_HOST}" <<'PY'
import sys, re

path, apex_host = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8", errors="replace").read()
lines = [l.split("#", 1)[0].strip() for l in text.splitlines()]

sitemaps = [l.split(":", 1)[1].strip() for l in lines if l.lower().startswith("sitemap:")]
print(f"- **Sitemap Directives**: {sitemaps if sitemaps else 'NONE (Missing!)'}")
for sm in sitemaps:
    if apex_host not in sm:
        print(f"  - ⚠️ **Host Mismatch**: Sitemap `{sm}` does not match `{apex_host}`")

# Parse user-agent groups
groups = {}
current_uas = []
for l in lines:
    if not l:
        current_uas = []
        continue
    if l.lower().startswith("user-agent:"):
        ua = l.split(":", 1)[1].strip()
        if not current_uas or (current_uas and any(groups.get(u) for u in current_uas)):
            current_uas = [ua]
        else:
            current_uas.append(ua)
        groups.setdefault(ua, [])
    elif ":" in l and current_uas:
        k, v = [x.strip() for x in l.split(":", 1)]
        for ua in current_uas:
            groups[ua].append((k.lower(), v))

bots = [
    "Googlebot", "Bingbot", "GPTBot", "OAI-SearchBot", "ChatGPT-User",
    "PerplexityBot", "ClaudeBot", "Claude-SearchBot", "Claude-User", "*"
]
print("\n| Crawler | Matched Rule Group | Root (`/`) Status |")
print("| :--- | :--- | :--- |")
for bot in bots:
    matched_key = next((k for k in groups if k.lower() == bot.lower()), None)
    eff_key = matched_key or ("*" if "*" in groups else None)
    rules = groups.get(eff_key, []) if eff_key else []
    disallowed_root = any(k == "disallow" and v == "/" for k, v in rules)
    allowed_root = any(k == "allow" and v == "/" for k, v in rules)
    if disallowed_root and not allowed_root:
        status = "❌ BLOCKED (`Disallow: /`)"
    elif eff_key:
        status = "✅ Allowed"
    else:
        status = "✅ Allowed (no explicit block)"
    print(f"| `{bot}` | `{eff_key or 'none'}` | {status} |")
PY
fi
echo ""

echo "## 3. sitemap.xml Validation"
SITEMAP_TMP=$(mktemp)
trap 'rm -f "${ROBOTS_TMP}" "${SITEMAP_TMP}"' EXIT
SITEMAP_CODE=$(curl -sS -m 20 -A "${UA}" -w "%{http_code}" -o "${SITEMAP_TMP}" "${BASE_URL}/sitemap.xml" 2>/dev/null || echo "ERR")
echo "- **URL**: \`${BASE_URL}/sitemap.xml\` (HTTP \`${SITEMAP_CODE}\`)"
if [[ "${SITEMAP_CODE}" == "200" ]]; then
  python3 - "${SITEMAP_TMP}" "${APEX_HOST}" <<'PY'
import sys, xml.etree.ElementTree as ET
from urllib.parse import urlparse

path, apex_host = sys.argv[1], sys.argv[2]
try:
    tree = ET.parse(path)
    root = tree.getroot()
    ns = ""
    if root.tag.startswith("{"):
        ns = root.tag.split("}")[0] + "}"
    urls = root.findall(f"{ns}url")
    sitemaps = root.findall(f"{ns}sitemap")
    if sitemaps:
        print(f"- **Type**: Sitemap Index ({len(sitemaps)} child sitemaps)")
    else:
        locs = [u.findtext(f"{ns}loc", "").strip() for u in urls]
        lastmods = [u.findtext(f"{ns}lastmod", "").strip() for u in urls if u.findtext(f"{ns}lastmod")]
        hosts = sorted({urlparse(l).netloc for l in locs if l})
        print(f"- **Total URLs**: `{len(locs)}`")
        print(f"- **With `<lastmod>`**: `{len(lastmods)}/{len(locs)}`")
        print(f"- **Hostnames in `<loc>`**: `{', '.join(hosts) if hosts else 'none'}`")
        mismatch = [h for h in hosts if apex_host not in h]
        if mismatch:
            print(f"- ⚠️ **Host Mismatch**: Found non-`{apex_host}` hosts: `{mismatch}`")
except Exception as e:
    print(f"- ❌ **XML Parse Error**: `{e}`")
PY
fi
echo ""

echo "## 4. 404 Page Check"
NF_TMP=$(mktemp)
trap 'rm -f "${ROBOTS_TMP}" "${SITEMAP_TMP}" "${NF_TMP}"' EXIT
NF_URL="${BASE_URL}/__geo-seo-audit-nonexistent-404-check__"
NF_CODE=$(curl -sS -m 15 -A "${UA}" -w "%{http_code}" -o "${NF_TMP}" "${NF_URL}" 2>/dev/null || echo "ERR")
echo "- **Probe URL**: \`${NF_URL}\` -> HTTP \`${NF_CODE}\`"
python3 - "${NF_TMP}" <<'PY'
import sys, re
html = open(sys.argv[1], encoding="utf-8", errors="replace").read()
hrefs = re.findall(r'href=["\']([^"\']+)["\']', html, re.I)
strategic = [h for h in hrefs if h in ("/", "/products", "/docs", "/pricing", "/download", "/contact") or h.startswith("/products/")]
print(f"- **Strategic Recovery Links Found**: `{sorted(set(strategic))[:10]}`")
PY
echo ""

echo "## 5. Raw HTML (No-JS) Per-Path SEO / GEO Audit"
echo '| Path | HTTP | TTFB(s) | `html lang` | Title (chars) | Meta Desc | `meta keywords` | H1 Count | Canonical | hreflang | JSON-LD `@type` | Raw Text Chars | Flags |'
echo "| :--- | :---: | :---: | :---: | :--- | :---: | :---: | :---: | :--- | :---: | :--- | :---: | :--- |"

for p in "${PATHS[@]}"; do
  PAGE_TMP=$(mktemp)
  HDR_TMP=$(mktemp)
  META=$(curl -sS -m 20 -A "${UA}" -D "${HDR_TMP}" -o "${PAGE_TMP}" -w "%{http_code}\t%{time_starttransfer}\t%{redirect_url}" "${BASE_URL}${p}" 2>/dev/null || echo "ERR\t0\t-")
  python3 - "${p}" "${META}" "${HDR_TMP}" "${PAGE_TMP}" "${APEX_HOST}" <<'PY'
import sys, re, json
from html.parser import HTMLParser

path, meta, hdr_path, html_path, apex_host = sys.argv[1:]
parts = meta.split("\t")
code = parts[0] if len(parts) > 0 else "ERR"
ttfb = parts[1] if len(parts) > 1 else "0"
redir = parts[2] if len(parts) > 2 else ""

headers = open(hdr_path, encoding="utf-8", errors="replace").read()
html = open(html_path, encoding="utf-8", errors="replace").read()

class SEOParser(HTMLParser):
    def __init__(self):
        super().__init__()
        self.html_lang = ""
        self.in_title = False
        self.title = ""
        self.in_h1 = False
        self.cur_h1 = ""
        self.h1s = []
        self.meta_desc = ""
        self.meta_kw = ""
        self.meta_robots = ""
        self.canonical = ""
        self.hreflangs = []
        self.in_jsonld = False
        self.cur_jsonld = ""
        self.jsonlds = []
        self.skip_depth = 0
        self.text_chunks = []
        self.in_a = False
        self.cur_a_text = ""
        self.cur_a_aria = ""
        self.generic_anchors = 0
        self.empty_anchors = 0

    def handle_starttag(self, tag, attrs):
        t = tag.lower()
        d = {k.lower(): (v or "") for k, v in attrs}
        if t == "html":
            self.html_lang = d.get("lang", "")
        elif t == "title":
            self.in_title = True
        elif t == "h1":
            self.in_h1 = True
            self.cur_h1 = ""
        elif t == "meta":
            name = d.get("name", "").lower()
            if name == "description":
                self.meta_desc = d.get("content", "")
            elif name == "keywords":
                self.meta_kw = d.get("content", "")
            elif name == "robots":
                self.meta_robots = d.get("content", "")
        elif t == "link":
            rel = d.get("rel", "").lower().split()
            if "canonical" in rel:
                self.canonical = d.get("href", "")
            if "alternate" in rel and d.get("hreflang"):
                self.hreflangs.append(d.get("hreflang"))
        elif t == "script":
            self.skip_depth += 1
            if d.get("type", "").lower() == "application/ld+json":
                self.in_jsonld = True
                self.cur_jsonld = ""
        elif t in ("style", "noscript", "svg"):
            self.skip_depth += 1
        elif t == "a":
            self.in_a = True
            self.cur_a_text = ""
            self.cur_a_aria = d.get("aria-label", "")

    def handle_endtag(self, tag):
        t = tag.lower()
        if t == "title":
            self.in_title = False
        elif t == "h1":
            self.in_h1 = False
            self.h1s.append(" ".join(self.cur_h1.split()))
        elif t == "script":
            if self.in_jsonld:
                self.in_jsonld = False
                self.jsonlds.append(self.cur_jsonld.strip())
            self.skip_depth = max(0, self.skip_depth - 1)
        elif t in ("style", "noscript", "svg"):
            self.skip_depth = max(0, self.skip_depth - 1)
        elif t == "a":
            self.in_a = False
            txt = " ".join(self.cur_a_text.split()).strip().lower()
            if not txt and not self.cur_a_aria.strip():
                self.empty_anchors += 1
            elif txt in ("click here", "learn more", "read more", "here", "more", "点击这里", "了解更多", "查看详情"):
                self.generic_anchors += 1

    def handle_data(self, data):
        if self.in_title:
            self.title += data
        if self.in_h1:
            self.cur_h1 += data
        if self.in_jsonld:
            self.cur_jsonld += data
        if self.in_a:
            self.cur_a_text += data
        if self.skip_depth == 0:
            s = data.strip()
            if s:
                self.text_chunks.append(s)

p = SEOParser()
p.feed(html)

title_clean = " ".join(p.title.split())
# Approximate pixel width: CJK ~14px, ASCII ~8px
est_px = sum(14 if ord(c) > 127 else 8 for c in title_clean)
raw_text_len = len(" ".join(p.text_chunks))

ld_types = []
ld_host_warn = False
for raw_ld in p.jsonlds:
    try:
        obj = json.loads(raw_ld)
        items = obj.get("@graph", [obj]) if isinstance(obj, dict) else (obj if isinstance(obj, list) else [])
        for it in items:
            if isinstance(it, dict):
                tp = it.get("@type")
                if isinstance(tp, list):
                    ld_types.extend(tp)
                elif tp:
                    ld_types.append(str(tp))
                u = it.get("url", "")
                if isinstance(u, str) and u.startswith("http") and apex_host not in u:
                    ld_host_warn = True
    except Exception:
        ld_types.append("INVALID_JSON")

flags = []
if code.startswith("3"):
    flags.append(f"3xx->{redir}")
if "Just a moment" in html or "cf-mitigated" in headers.lower():
    flags.append("CF_CHALLENGE")
if "noindex" in p.meta_robots.lower() or "noindex" in headers.lower():
    flags.append("NOINDEX")
if not title_clean:
    flags.append("NO_TITLE")
elif est_px > 600:
    flags.append(f"LONG_TITLE(~{est_px}px)")
if not p.meta_desc:
    flags.append("NO_DESC")
if p.meta_kw:
    flags.append("HAS_META_KEYWORDS")
if len(p.h1s) == 0:
    flags.append("NO_H1")
elif len(p.h1s) > 1:
    flags.append(f"MULTI_H1({len(p.h1s)})")
if not p.canonical:
    flags.append("NO_CANONICAL")
elif path != "/" and p.canonical.rstrip("/").endswith(apex_host):
    flags.append("CANONICAL_POINTS_TO_HOME")
if not p.hreflangs:
    flags.append("NO_HREFLANG")
if ld_host_warn:
    flags.append("JSONLD_HOST_MISMATCH")
if code == "200" and raw_text_len < 300:
    flags.append("THIN_RAW_HTML_OR_JS_ONLY")
if p.generic_anchors > 0:
    flags.append(f"GENERIC_ANCHORS({p.generic_anchors})")

title_disp = (title_clean[:36] + "…") if len(title_clean) > 37 else (title_clean or "-")
title_disp = title_disp.replace("|", "\\|")
canon_disp = (p.canonical or "-").replace("|", "\\|")
ld_disp = ", ".join(dict.fromkeys(ld_types)) if ld_types else "-"
desc_disp = f"{len(p.meta_desc)}c" if p.meta_desc else "❌"
kw_disp = "⚠️ YES" if p.meta_kw else "no"
hl_disp = ",".join(p.hreflangs) if p.hreflangs else "-"
flags_disp = ", ".join(flags) if flags else "✅ OK"

print(f"| `{path}` | `{code}` | `{ttfb}` | `{p.html_lang or '-'}` | {title_disp} ({len(title_clean)}c) | {desc_disp} | {kw_disp} | `{len(p.h1s)}` | `{canon_disp}` | `{hl_disp}` | `{ld_disp}` | `{raw_text_len}` | {flags_disp} |")
PY
  rm -f "${PAGE_TMP}" "${HDR_TMP}"
done
