#!/usr/bin/env python3
"""
从 wiki 页面自动生成 wiki/index.md（Tier 1 always-on 导航层）。

每次 ingest 后运行，保证 index.md 与实际页面 100% 同步：
    python3 scripts/gen-index.py            # 写入 wiki/index.md
    python3 scripts/gen-index.py --stdout   # 只打印，不写盘

标题与描述直接取自每个页面的 H1 与紧随其后的 `> 一句话描述`，
因此描述的准确性由页面自身保证，不会出现索引与内容漂移。
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WIKI = ROOT / "wiki"
META = {"index.md", "log.md", "inbox.md"}
MAX_DESC = 78

# 命名空间展示顺序与标题（跨产品总览优先，其次按用户旅程：IDE → 插件 → CLI → 云 → 桌面助手 → 移动 → 账号）
NAMESPACES = [
    ("product-series", "Qoder 产品家族（跨产品）"),
    ("release-notes", "版本发布历史（跨产品）"),
    ("qoderdesktop", "Qoder Desktop（Agentic IDE）"),
    ("qoderplugin", "JetBrains 插件"),
    ("qodercli", "Qoder CLI"),
    ("cloud-agents", "Cloud Agents"),
    ("qoderwork", "QoderWork"),
    ("qoderwake", "QoderWake"),
    ("mobile", "移动端与 Web"),
    ("account", "账号 / 团队 / 企业版"),
]

CATEGORIES = [
    ("entities", "实体"),
    ("concepts", "概念"),
    ("guides", "指南"),
    ("comparisons", "对比"),
    ("", "页面"),          # 扁平命名空间（如 release-notes）
]


def blurb(path):
    """取 H1 之后第一行 `> ...` 作为描述。"""
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    seen_h1 = False
    for line in lines:
        s = line.strip()
        if not seen_h1:
            if s.startswith("# "):
                seen_h1 = True
            continue
        if s.startswith(">"):
            desc = s.lstrip("> ").strip()
            desc = re.sub(r"\s+", " ", desc)
            desc = re.sub(r"[*`]", "", desc)
            if len(desc) > MAX_DESC:
                cut = desc[:MAX_DESC]
                for sep in ("；", "，", "、", ". ", " "):
                    idx = cut.rfind(sep)
                    if idx > MAX_DESC * 0.5:
                        cut = cut[:idx]
                        break
                desc = cut.rstrip("；，、 .") + "…"
            return desc.rstrip("。")
        if s.startswith("#"):
            break
    return ""


def collect(ns_dir, sub=""):
    """返回 {category_key: [(slug, desc)]}，sub 用于限定 sdk 子命名空间。"""
    base = ns_dir / sub if sub else ns_dir
    out = {}
    for key, _ in CATEGORIES:
        d = base / key if key else base
        if not d.is_dir():
            continue
        pages = []
        for p in sorted(d.glob("*.md")):
            if p.name in META:
                continue
            pages.append((p.stem, blurb(p)))
        if pages:
            out[key] = pages
    return out


def render_section(title, groups, level=3):
    lines = []
    for key, label in CATEGORIES:
        if key not in groups:
            continue
        lines.append(f"{'#' * level} {label}\n")
        for slug, desc in groups[key]:
            lines.append(f"- [[{slug}]] — {desc}" if desc else f"- [[{slug}]]")
        lines.append("")
    return lines


def main():
    total = sum(1 for p in WIKI.rglob("*.md") if p.name not in META)

    out = [
        "# Wiki 索引",
        "",
        "> Qoder 全系列产品知识库导航（Tier 1 always-on 层）。",
        f"> 共 **{total}** 个内容页 / {len(NAMESPACES)} 个命名空间。",
        "> 由 `scripts/gen-index.py` 自动生成，请勿手工编辑——改页面描述即可刷新索引。",
        "",
        "## 从哪里开始",
        "",
        "| 我想… | 去这页 |",
        "|-------|--------|",
        "| 搞清 Qoder 有哪些产品、该用哪个 | [[ps-what-is-qoder]] |",
        "| 知道最近有什么新功能 / 破坏性变更 | [[rn-highlights]] |",
        "| 对比 5 个产品的能力矩阵 | [[product-family-overview]] |",
        "| 看别人是怎么落地的（22 个案例指标） | [[ps-case-metrics]] |",
        "| 团队级推广 Qoder | [[ps-adoption-playbook]] |",
        "| 搞清怎么计费、怎么省 Credits | [[acct-billing-model]] · [[ps-credit-saving-playbook]] |",
        "",
    ]

    for ns, title in NAMESPACES:
        ns_dir = WIKI / ns
        if not ns_dir.is_dir():
            continue
        groups = collect(ns_dir)
        out.append(f"## {title}")
        out.append("")
        out.extend(render_section(title, groups))

        # CLI SDK 作为 qodercli 下的独立子区
        sdk_dir = ns_dir / "sdk"
        if sdk_dir.is_dir():
            sdk_groups = collect(ns_dir, "sdk")
            if sdk_groups:
                out.append("### CLI SDK（嵌入式集成）")
                out.append("")
                out.extend(render_section("sdk", sdk_groups, level=4))

    text = "\n".join(out).rstrip() + "\n"
    text = re.sub(r"\n{3,}", "\n\n", text)

    if "--stdout" in sys.argv:
        print(text)
    else:
        (WIKI / "index.md").write_text(text, encoding="utf-8")
        print(f"✅ 已写入 wiki/index.md（{total} 个内容页）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
