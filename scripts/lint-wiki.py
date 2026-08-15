#!/usr/bin/env python3
"""
Wiki 健康检查（Lint）— 对应 SCHEMA.md「操作：Lint」与 AGENTS.md 六维检查。

用法：
    python3 scripts/lint-wiki.py            # 全量检查，输出 P0/P1/P2 报告
    python3 scripts/lint-wiki.py --json     # 机器可读输出

检查维度：
    P0 断链         [[wikilink]] 指向不存在的页面
    P0 重名         跨命名空间文件名冲突（wikilink 是全局扁平命名空间）
    P1 缺页格式     缺少 SCHEMA 要求的必备段落
    P1 索引缺失     页面存在但未登记进 index.md
    P1 索引失效     index.md 引用了不存在的页面
    P1 raw 未编译   存活的 raw 页没有被任何 wiki 页引用（即未被 ingest / 无法追溯）
    P2 引用不可追溯 来源行用 `a.md + b.md` 缩写，只有首个是完整路径
    P2 孤立页       没有任何入站 [[引用]]（index.md 不计入）
    P2 引用不足     出站 [[wikilink]] < 3（SCHEMA 质量标准）
"""

import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WIKI = ROOT / "wiki"
RAW = ROOT / "raw"
META = {"index.md", "log.md", "inbox.md"}
REQUIRED_SECTIONS = ["## 概述", "## 交叉引用", "## 来源"]
WIKILINK = re.compile(r"\[\[([^\]|#]+?)(?:[|#][^\]]*)?\]\]")
# 来源行缩写检测。两种形式都要抓：
#   a) `- raw/a/b.md + c.md`            —— 只有首个路径完整
#   b) `- raw/a/b.md（注释）+ c.md`     —— 中间插了说明，早期正则会漏检
#   c) `- raw/a/{x,y}.md`               —— 花括号展开式
# 判定：行首是完整 raw/ 路径，且后文出现 `+ xxx.md` 而 xxx 不以 raw/ 开头。
# （漏检教训：旧正则要求 `.md` 紧接 `+`，被一行带中文括号的缩写绕过）
SHORTHAND_PLUS = re.compile(r"^\s*[-*]\s+raw/\S+\.md.*?\+\s*(?!raw/)[A-Za-z0-9_.\-/]+\.md")
SHORTHAND_BRACE = re.compile(r"^\s*[-*]\s+raw/\S*\{[^}]*,[^}]*\}")


def is_shorthand(line: str) -> bool:
    return bool(SHORTHAND_PLUS.match(line) or SHORTHAND_BRACE.match(line))


def content_pages():
    """所有内容页（排除 index/log/inbox 三个元文件）。"""
    return sorted(
        p for p in WIKI.rglob("*.md")
        if p.name not in META
    )


def strip_code(text):
    """去掉代码块，避免代码里的 [[...]] 被当成 wikilink。"""
    return re.sub(r"```.*?```", "", text, flags=re.DOTALL)


def main():
    pages = content_pages()
    by_slug = defaultdict(list)          # slug -> [相对路径]
    outbound = {}                        # 相对路径 -> set(slug)
    fmt_issues = defaultdict(list)       # 相对路径 -> [缺失段落]
    shorthand = []                       # 使用缩写来源行的页面
    all_text = []

    for p in pages:
        rel = str(p.relative_to(ROOT))
        slug = p.stem
        by_slug[slug].append(rel)
        text = p.read_text(encoding="utf-8", errors="replace")
        all_text.append(text)
        body = strip_code(text)
        outbound[rel] = {m.strip() for m in WIKILINK.findall(body)}
        missing = [s for s in REQUIRED_SECTIONS if s not in text]
        if not text.lstrip().startswith("# "):
            missing.append("H1 标题")
        if missing:
            fmt_issues[rel] = missing
        if any(is_shorthand(l) for l in text.splitlines()):
            shorthand.append(rel)

    known = set(by_slug)
    wiki_blob = "\n".join(all_text)

    # ── P1 raw 未编译（覆盖率）──
    # _archive/ 是已归档快照，不要求必须被引用
    uncited_raw = []
    if RAW.is_dir():
        for r in sorted(RAW.rglob("*.md")):
            if "_archive" in r.parts or r.name == "README.md":
                continue
            rel_raw = r.relative_to(ROOT).as_posix()
            if rel_raw not in wiki_blob and rel_raw[len("raw/"):] not in wiki_blob:
                uncited_raw.append(rel_raw)

    # ── P0 断链 ──
    broken = defaultdict(list)
    for rel, links in outbound.items():
        for l in sorted(links - known):
            broken[l].append(rel)

    # ── P0 重名 ──
    dupes = {s: v for s, v in by_slug.items() if len(v) > 1}

    # ── 索引一致性 ──
    index_path = WIKI / "index.md"
    index_links = set()
    if index_path.exists():
        index_links = {
            m.strip()
            for m in WIKILINK.findall(strip_code(index_path.read_text(encoding="utf-8")))
        }
    not_in_index = sorted(known - index_links)
    index_dangling = sorted(index_links - known)

    # ── P2 孤立页 / 引用不足 ──
    inbound = defaultdict(set)
    for rel, links in outbound.items():
        for l in links:
            inbound[l].add(rel)
    orphans = sorted(s for s in known if not inbound.get(s))
    thin = sorted(rel for rel, links in outbound.items() if len(links & known) < 3)

    result = {
        "total_pages": len(pages),
        "P0_broken_links": {k: v for k, v in sorted(broken.items())},
        "P0_duplicate_slugs": dupes,
        "P1_format_issues": dict(fmt_issues),
        "P1_not_in_index": not_in_index,
        "P1_index_dangling": index_dangling,
        "P1_uncited_raw": uncited_raw,
        "P2_shorthand_sources": shorthand,
        "P2_orphan_pages": orphans,
        "P2_thin_crossrefs": thin,
    }

    if "--json" in sys.argv:
        print(json.dumps(result, ensure_ascii=False, indent=2))
        return 0

    def section(title, items, fmt):
        print(f"\n{title}（{len(items)}）")
        if not items:
            print("  ✅ 无")
            return
        for it in (items.items() if isinstance(items, dict) else items):
            print("  " + fmt(it))

    print("=" * 60)
    print(f"Wiki Lint 报告 — 内容页总数 {len(pages)}")
    print("=" * 60)

    section("🔴 P0 断链（wikilink 指向不存在的页面）", result["P0_broken_links"],
            lambda kv: f"[[{kv[0]}]] ← 被 {len(kv[1])} 页引用: {', '.join(kv[1][:3])}"
                       + (" ..." if len(kv[1]) > 3 else ""))
    section("🔴 P0 跨命名空间重名", result["P0_duplicate_slugs"],
            lambda kv: f"{kv[0]}: {' | '.join(kv[1])}")
    section("🟠 P1 页面格式缺失段落", result["P1_format_issues"],
            lambda kv: f"{kv[0]} → 缺 {', '.join(kv[1])}")
    section("🟠 P1 未登记进 index.md", result["P1_not_in_index"], lambda s: f"[[{s}]]")
    section("🟠 P1 index.md 中的失效引用", result["P1_index_dangling"], lambda s: f"[[{s}]]")
    section("🟠 P1 raw 页未被任何 wiki 引用（未编译 / 无法追溯）", result["P1_uncited_raw"],
            lambda s: s)
    section("🟡 P2 来源行用缩写（`a.md + b.md`，只有首个可追溯）",
            result["P2_shorthand_sources"], lambda s: s)
    section("🟡 P2 孤立页（无入站引用）", result["P2_orphan_pages"], lambda s: f"[[{s}]]")
    section("🟡 P2 出站引用 <3", result["P2_thin_crossrefs"], lambda s: s)

    p0 = len(result["P0_broken_links"]) + len(result["P0_duplicate_slugs"])
    p1 = (len(result["P1_format_issues"]) + len(result["P1_not_in_index"])
          + len(result["P1_index_dangling"]) + len(result["P1_uncited_raw"]))
    p2 = (len(result["P2_orphan_pages"]) + len(result["P2_thin_crossrefs"])
          + len(result["P2_shorthand_sources"]))
    print("\n" + "=" * 60)
    print(f"汇总：P0={p0}  P1={p1}  P2={p2}")
    print("=" * 60)
    return 1 if p0 else 0


if __name__ == "__main__":
    sys.exit(main())
