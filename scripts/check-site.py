#!/usr/bin/env python3
"""Deterministic static-site guardrail for Mali Ritam / Little Rhythm (site/).

Validates:
1. Every https://maliritam.com/... route in PublicSiteLinks.swift resolves under site/.
2. Zero <script>, <form>, <iframe>, inline <style>/style=, on* handlers, cookies, or third-party CDNs/fonts.
3. Every local href/src/srcset and #fragment resolves cleanly inside site/.
4. site/_headers enforces strict same-origin CSP, Referrer-Policy: no-referrer, and X-Content-Type-Options: nosniff.
5. Bilingual sr-Latn + en copy is clean of forbidden clinical/therapy/medication/gendered/competitor words.
6. site/privacy/index.html & site/terms/index.html match ios/PRIVACY_AND_APP_STORE_PACK.md §1 word-for-word.
7. site/assets/site.css Day & Night v3 text contrast pairs meet WCAG 2.1 AA (>= 4.5:1).
"""

from __future__ import annotations

import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlparse

FORBIDDEN_TAGS = {
    "script", "form", "input", "textarea", "select", "iframe",
    "object", "embed", "style", "noscript",
}

ALLOWED_EXTERNAL_A = {
    "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/",
    "mailto:support@maliritam.com",
}

FORBIDDEN_WORDS = {
    "terapija", "terapije", "terapiju", "terapijom", "terapiji", "terapijama", "therapy",
    "lek", "leka", "leku", "lekom", "lekovi", "lekova", "lekove",
    "medication", "medications",
    "spavao", "spavala", "jeo", "jela", "dečak", "devojčica", "sin", "ćerka",
    "muško", "žensko", "napredovao", "napredovala", "hidratacija", "hydrated",
    "boy", "girl", "streak", "kasniš", "propustila",
    "huckleberry", "bebbo", "sprout", "netflix",
    "posthog", "plausible", "canny", "userjot", "googletagmanager", "cloudflareinsights",
}

FORBIDDEN_PHRASES = [
    "nara baby", "nega i terapija", "care & therapy", "care and therapy",
    "sve je u redu", "siguran dokaz", "dovoljno mleka", "dovoljno sna",
    "zdrav ritam", "trening sna", "prozor budnosti", "enough milk",
    "all is well", "healthy rhythm", "google-analytics", "fonts.googleapis",
    "fonts.gstatic", "loops.so",
]


def normalize_words(text: str) -> str:
    text = text.replace(" -> ", " → ")
    text = re.sub(r"\s+", " ", text).strip()
    return text


def md_to_plain(md: str) -> str:
    lines = []
    for raw in md.strip().splitlines():
        ln = raw.strip()
        if not ln:
            continue
        ln = re.sub(r"^\d+\.\s+", "", ln)
        ln = re.sub(r"^-\s+", "", ln)
        ln = re.sub(r"`([^`]+)`", r"\1", ln)
        ln = re.sub(r"\*\*(.+?)\*\*", r"\1", ln)
        ln = re.sub(r"(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])", r"\1", ln)
        lines.append(ln)
    return normalize_words(" ".join(lines))


def extract_pack_sections(pack_text: str) -> dict[str, str]:
    def between(start: str, end: str) -> str:
        i = pack_text.index(start)
        j = pack_text.index(end, i + len(start))
        return pack_text[i:j]

    sr_priv = between("**Poslednje ažuriranje:**", "#### Dopunski uslovi korišćenja (`sr-Latn`)")
    sr_terms = between("#### Dopunski uslovi korišćenja (`sr-Latn`)", "\n---").split("\n", 1)[1]
    en_priv = between("**Last Updated:**", "#### Custom Supplemental Terms of Use (`en`)")
    en_terms = between("#### Custom Supplemental Terms of Use (`en`)", "\n---").split("\n", 1)[1]
    return {
        "sr-privacy": md_to_plain(sr_priv),
        "sr-terms": md_to_plain(sr_terms),
        "en-privacy": md_to_plain(en_priv),
        "en-terms": md_to_plain(en_terms),
    }


class PageInspector(HTMLParser):
    def __init__(self, rel: str) -> None:
        super().__init__(convert_charrefs=True)
        self.rel = rel
        self.errors: list[str] = []
        self.ids: set[str] = set()
        self.langs: set[str] = set()
        self.a_hrefs: list[str] = []
        self.asset_urls: list[tuple[str, str]] = []
        self.meta_referrer = False
        self.theme_colors: set[str] = set()
        self.text_chunks: list[str] = []
        self.in_body = False
        self.pack_blocks: dict[str, list[str]] = {}
        self._pack_stack: list[tuple[str, int]] = []
        self._depth = 0

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        self._depth += 1
        attr_map = {k.lower(): (v or "") for k, v in attrs}

        if tag in FORBIDDEN_TAGS:
            self.errors.append(f"{self.rel}: forbidden <{tag}> element")
        if "style" in attr_map:
            self.errors.append(f"{self.rel}: forbidden inline style= attribute on <{tag}>")
        for k in attr_map:
            if k.startswith("on"):
                self.errors.append(f"{self.rel}: forbidden event handler '{k}' on <{tag}>")

        if "id" in attr_map and attr_map["id"]:
            self.ids.add(attr_map["id"])
        if "lang" in attr_map and attr_map["lang"]:
            self.langs.add(attr_map["lang"])

        if tag == "body":
            self.in_body = True
        elif tag == "meta":
            if attr_map.get("name") == "referrer" and attr_map.get("content") == "no-referrer":
                self.meta_referrer = True
            if attr_map.get("name") == "theme-color":
                self.theme_colors.add(attr_map.get("content", "").upper())
        elif tag == "a" and "href" in attr_map:
            self.a_hrefs.append(attr_map["href"])
        elif tag == "link":
            rel_val = attr_map.get("rel", "")
            href = attr_map.get("href", "")
            if rel_val == "canonical":
                if not href.startswith("https://maliritam.com/"):
                    self.errors.append(f"{self.rel}: canonical must point to https://maliritam.com/ (got '{href}')")
            elif href:
                self.asset_urls.append((f"<link rel={rel_val}>", href))
        elif tag == "img" and "src" in attr_map:
            self.asset_urls.append(("<img>", attr_map["src"]))
        elif tag == "source" and "srcset" in attr_map:
            for item in attr_map["srcset"].split(","):
                url = item.strip().split()[0]
                if url:
                    self.asset_urls.append(("<source>", url))

        if tag in ("p", "li", "div", "h1", "h2", "h3", "h4", "h5", "h6", "br", "ul", "ol"):
            if self.in_body:
                self.text_chunks.append(" ")
            for pack_key, _ in self._pack_stack:
                self.pack_blocks[pack_key].append(" ")

        if tag == "div" and "data-pack" in attr_map:
            pack_key = attr_map["data-pack"]
            self.pack_blocks[pack_key] = []
            self._pack_stack.append((pack_key, self._depth))

    def handle_endtag(self, tag: str) -> None:
        if tag in ("p", "li", "div", "h1", "h2", "h3", "h4", "h5", "h6", "ul", "ol"):
            if self.in_body:
                self.text_chunks.append(" ")
            for pack_key, _ in self._pack_stack:
                self.pack_blocks[pack_key].append(" ")
        if self._pack_stack and self._pack_stack[-1][1] == self._depth:
            self._pack_stack.pop()
        if tag == "body":
            self.in_body = False
        self._depth = max(0, self._depth - 1)

    def handle_data(self, data: str) -> None:
        if self.in_body:
            self.text_chunks.append(data)
        for pack_key, _ in self._pack_stack:
            self.pack_blocks[pack_key].append(data)


def resolve_site_path(site_root: Path, url_path: str) -> Path | None:
    if not url_path.startswith("/"):
        return None
    rel = url_path.lstrip("/")
    if not rel:
        candidate = site_root / "index.html"
        return candidate if candidate.is_file() else None
    exact = site_root / rel
    if exact.is_file():
        return exact
    idx = site_root / rel.rstrip("/") / "index.html"
    if idx.is_file():
        return idx
    return None


def hex_to_lum(hex_str: str) -> float:
    h = hex_str.lstrip("#")
    r, g, b = (int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4))

    def lin(c: float) -> float:
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4

    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def contrast_ratio(c1: str, c2: str) -> float:
    l1, l2 = sorted((hex_to_lum(c1), hex_to_lum(c2)), reverse=True)
    return (l1 + 0.05) / (l2 + 0.05)


def check_css(css_path: Path, violations: list[str]) -> int:
    css = css_path.read_text(encoding="utf-8")
    if "@import" in css:
        violations.append("site/assets/site.css: @import is forbidden")
    if re.search(r"url\s*\(\s*['\"]?https?:", css, re.IGNORECASE):
        violations.append("site/assets/site.css: external url(...) is forbidden")

    # Parse :root Day block and @media dark :root Night block
    day_m = re.search(r":root\s*\{([^}]+)\}", css)
    dark_m = re.search(r"prefers-color-scheme:\s*dark\)\s*\{\s*:root\s*\{([^}]+)\}", css)
    if not day_m or not dark_m:
        violations.append("site/assets/site.css: missing Day or Night :root token block")
        return 0

    def parse_vars(block: str) -> dict[str, str]:
        return {k: v.upper() for k, v in re.findall(r"(--[a-z0-9-]+)\s*:\s*(#[0-9A-Fa-f]{6})\b", block)}

    day = parse_vars(day_m.group(1))
    night = parse_vars(dark_m.group(1))
    pairs = [
        ("--text", "--bg"),
        ("--text", "--surface"),
        ("--text-2", "--bg"),
        ("--text-2", "--surface"),
        ("--accent", "--bg"),
        ("--accent", "--surface"),
        ("--on-accent", "--accent"),
        ("--tint-feed-ink", "--tint-feed"),
        ("--tint-diaper-ink", "--tint-diaper"),
        ("--tint-sleep-ink", "--tint-sleep"),
    ]
    checked = 0
    for theme_name, palette in (("Day", day), ("Night", night)):
        for fg, bg in pairs:
            if fg not in palette or bg not in palette:
                violations.append(f"site/assets/site.css ({theme_name}): missing {fg} or {bg}")
                continue
            ratio = contrast_ratio(palette[fg], palette[bg])
            checked += 1
            if ratio < 4.5:
                violations.append(
                    f"site/assets/site.css ({theme_name}): {fg} ({palette[fg]}) on {bg} ({palette[bg]}) "
                    f"contrast {ratio:.2f}:1 < 4.5:1 AA"
                )
    return checked


def check_headers(headers_path: Path, violations: list[str]) -> None:
    if not headers_path.is_file():
        violations.append("Missing site/_headers")
        return
    text = headers_path.read_text(encoding="utf-8")
    # Locate the /* section
    m = re.search(r"(?m)^/\*\s*\n((?:[ \t]+\S.*\n?)+)", text)
    if not m:
        violations.append("site/_headers: missing /* header block")
        return
    block = m.group(1)
    required_lines = [
        "Referrer-Policy: no-referrer",
        "X-Content-Type-Options: nosniff",
        "X-Frame-Options: DENY",
    ]
    for req in required_lines:
        if req not in block:
            violations.append(f"site/_headers: missing required header '{req}'")
    csp_m = re.search(r"(?m)^\s*Content-Security-Policy:\s*(.+)$", block)
    if not csp_m:
        violations.append("site/_headers: missing Content-Security-Policy")
        return
    csp = csp_m.group(1)
    for directive in (
        "default-src 'self'",
        "script-src 'none'",
        "style-src 'self'",
        "img-src 'self'",
        "font-src 'none'",
        "connect-src 'none'",
        "form-action 'none'",
        "frame-ancestors 'none'",
    ):
        if directive not in csp:
            violations.append(f"site/_headers: CSP missing required directive \"{directive}\"")


def main() -> int:
    repo_root = Path(__file__).resolve().parents[1]
    site_root = repo_root / "site"
    violations: list[str] = []

    required_files = [
        "site/index.html",
        "site/privacy/index.html",
        "site/terms/index.html",
        "site/feedback/index.html",
        "site/404.html",
        "site/_headers",
        "site/README.md",
        "site/assets/site.css",
    ]
    for rel in required_files:
        if not (repo_root / rel).is_file():
            violations.append(f"Missing required site file: {rel}")

    # 1. Verify every https://maliritam.com/... route in PublicSiteLinks.swift resolves under site/
    links_swift = (repo_root / "ios/LittleRhythmCore/Sources/RhythmContent/PublicSiteLinks.swift").read_text(
        encoding="utf-8"
    )
    app_urls = sorted(set(re.findall(r'"(https://maliritam\.com[^"]*)"', links_swift)))
    if not app_urls:
        violations.append("PublicSiteLinks.swift: no maliritam.com URLs found")
    for url in app_urls:
        parsed = urlparse(url)
        if resolve_site_path(site_root, parsed.path or "/") is None:
            violations.append(f"PublicSiteLinks.swift route '{url}' does not resolve under site/")

    # 2. Parse all HTML pages under site/
    html_files = sorted(site_root.rglob("*.html"))
    inspectors: dict[Path, PageInspector] = {}
    found_pack_blocks: dict[str, str] = {}

    for path in html_files:
        rel = str(path.relative_to(repo_root))
        insp = PageInspector(rel)
        insp.feed(path.read_text(encoding="utf-8"))
        insp.close()
        inspectors[path] = insp
        violations.extend(insp.errors)

        if "sr-Latn" not in insp.langs or "en" not in insp.langs:
            violations.append(f"{rel}: must include both lang='sr-Latn' and lang='en' content")
        if not insp.meta_referrer:
            violations.append(f"{rel}: missing <meta name='referrer' content='no-referrer'>")
        if "#F7F4EF" not in insp.theme_colors or "#101413" not in insp.theme_colors:
            violations.append(f"{rel}: missing Day (#F7F4EF) and Night v3 (#101413) theme-color meta tags")

        # Validate asset URLs (must be same-origin and exist)
        for tag_label, asset_url in insp.asset_urls:
            if not asset_url.startswith("/"):
                violations.append(f"{rel}: {tag_label} must use same-origin '/' path (got '{asset_url}')")
            elif resolve_site_path(site_root, asset_url) is None:
                violations.append(f"{rel}: broken asset reference '{asset_url}'")

        # Copy guardrails on visible body text
        body_text = "".join(insp.text_chunks)
        words = {w for w in re.split(r"[^a-zA-ZčćšžđČĆŠŽĐ]+", body_text.lower()) if w}
        bad_words = words & FORBIDDEN_WORDS
        if bad_words:
            violations.append(f"{rel}: forbidden copy word(s) {sorted(bad_words)}")
        lower_body = body_text.lower()
        for phrase in FORBIDDEN_PHRASES:
            if phrase in lower_body:
                violations.append(f"{rel}: forbidden copy phrase '{phrase}'")

        for pack_key, chunks in insp.pack_blocks.items():
            found_pack_blocks[pack_key] = normalize_words("".join(chunks))

    # 3. Validate all <a href> links and #fragment targets across parsed pages
    for path, insp in inspectors.items():
        rel = insp.rel
        for href in insp.a_hrefs:
            if href.startswith("javascript:"):
                violations.append(f"{rel}: forbidden javascript: link")
            elif href.startswith("#"):
                frag = href[1:]
                if frag not in insp.ids:
                    violations.append(f"{rel}: broken in-page anchor '{href}'")
            elif href.startswith("/"):
                parsed = urlparse(href)
                target = resolve_site_path(site_root, parsed.path)
                if target is None:
                    violations.append(f"{rel}: broken local link '{href}'")
                elif parsed.fragment and target in inspectors:
                    if parsed.fragment not in inspectors[target].ids:
                        violations.append(f"{rel}: broken fragment '{href}' on {target.relative_to(repo_root)}")
            elif href in ALLOWED_EXTERNAL_A or href.startswith("https://maliritam.com/"):
                continue
            else:
                violations.append(f"{rel}: unapproved external link '{href}'")

    # 4. Pack <-> Site exact word-for-word parity
    pack_text = (repo_root / "ios/PRIVACY_AND_APP_STORE_PACK.md").read_text(encoding="utf-8")
    expected_packs = extract_pack_sections(pack_text)
    for key, expected in expected_packs.items():
        actual = found_pack_blocks.get(key)
        if actual is None:
            violations.append(f"Missing data-pack='{key}' legal block in site/")
        elif actual != expected:
            # Show first mismatching token for quick diagnosis
            e_words, a_words = expected.split(), actual.split()
            diff_at = next((i for i, (a, b) in enumerate(zip(e_words, a_words)) if a != b), min(len(e_words), len(a_words)))
            violations.append(
                f"Legal parity drift for '{key}' near word {diff_at}: "
                f"pack='{' '.join(e_words[diff_at:diff_at+6])}' vs site='{' '.join(a_words[diff_at:diff_at+6])}'"
            )

    # 5. Headers & CSS contrast
    check_headers(site_root / "_headers", violations)
    contrast_pairs = check_css(site_root / "assets/site.css", violations) if (site_root / "assets/site.css").is_file() else 0

    if violations:
        print(f"FAIL [check-site]: {len(violations)} violation(s):", file=sys.stderr)
        for v in violations:
            print(f"  - {v}", file=sys.stderr)
        return 1

    print(
        f"PASS [check-site]: {len(html_files)} HTML pages, {len(app_urls)}/{len(app_urls)} PublicSiteLinks routes, "
        f"{len(expected_packs)}/{len(expected_packs)} legal pack blocks exact-matched, "
        f"{contrast_pairs}/{contrast_pairs} Day/Night WCAG AA pairs, strict _headers & zero-JS/zero-CDN clean."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
