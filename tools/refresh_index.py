#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""刷新《归位·劫》的索引文档与内容包清单。

生成：
  docs/index/asset-index.md   资源清单（域/体积/SHA/被谁引用）
  docs/index/code-map.md      代码地图（职责/class_name/预加载/被谁引用/共享调用）
  docs/index/structure.md     目录结构与职责
  content/index.json + content/catalog/<domain>/pack.json

用法：python tools/refresh_index.py
"""
from __future__ import annotations

import hashlib
import re
import sys
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_content_catalog as catalog  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs" / "index"
TEXT_EXT = {".gd", ".tscn", ".tres", ".json", ".cfg", ".godot", ".shader", ".md"}
CODE_EXT = {".gd", ".tscn", ".tres", ".json", ".cfg", ".godot", ".shader"}

DOMAIN_DESC = {
    "pieces": "24 名棋子模型（GLB）",
    "pieces_lod": "棋子低模 LOD 贴图",
    "figures": "棋子立绘",
    "textures": "主题地表/棋盘纹理",
    "hdri": "主题天空 HDRI",
    "levels": "主题棋盘场景",
    "loadscreen": "加载插画（每主题 3 张）",
    "sounds": "BGM/SFX/语音",
    "audio": "额外音频",
    "voice": "角色语音",
    "icons": "UI 图标",
    "theme": "全局 UI 主题",
    "fonts": "字体",
    "pbr": "PBR 素材",
    "data": "玩法数据（角色/棋盘/点数）",
}


def read(p: Path) -> str:
    try:
        return p.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        return p.read_text(encoding="utf-8", errors="ignore")


def rel(p: Path) -> str:
    return str(p.relative_to(ROOT)).replace("\\", "/")


def human(n: int) -> str:
    if n >= 1 << 30:
        return f"{n / (1 << 30):.2f} GB"
    if n >= 1 << 20:
        return f"{n / (1 << 20):.1f} MB"
    if n >= 1 << 10:
        return f"{n / (1 << 10):.1f} KB"
    return f"{n} B"


def sha256(p: Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def all_scripts() -> list[Path]:
    return sorted((ROOT / "src").rglob("*.gd"))


def asset_files() -> list[Path]:
    out = []
    base = ROOT / "assets"
    for p in base.rglob("*"):
        if p.is_file() and p.suffix != ".import":
            out.append(p)
    return sorted(out)


def code_texts() -> dict[str, str]:
    out: dict[str, str] = {}
    targets = [ROOT / "project.godot", ROOT / "main.tscn"]
    targets += sorted((ROOT / "src").rglob("*"))
    targets += sorted((ROOT / "assets").rglob("*.tres"))
    targets += sorted((ROOT / "assets").rglob("*.tscn"))
    targets += sorted((ROOT / "assets").rglob("*.json"))
    for p in targets:
        if p.is_file() and p.suffix.lower() in CODE_EXT:
            out[rel(p)] = read(p)
    return out


def script_meta(p: Path, texts: dict[str, str]) -> dict:
    text = read(p)
    lines = text.splitlines()
    class_name = ""
    extends = ""
    for line in lines[:40]:
        s = line.strip()
        if s.startswith("class_name ") and not class_name:
            class_name = s.split()[1].split("(")[0]
        if s.startswith("extends ") and not extends:
            extends = s[len("extends "):].strip()
    doc: list[str] = []
    seen_ext = False
    for line in lines:
        s = line.strip()
        if s.startswith("extends "):
            seen_ext = True
            continue
        if not seen_ext:
            continue
        if s.startswith("##"):
            doc.append(s[2:].strip())
        elif s.startswith("#") and not s.startswith("#!"):
            doc.append(s[1:].strip())
        elif s == "":
            continue
        else:
            break
    preloads = sorted(set(re.findall(r'preload\("(res://[^"]+)"\)', text)))
    dynamic = sorted(set(re.findall(r'load\("(res://[^"]+\.(?:gd|tscn|tres|json|shader))"\)', text)))
    return {
        "path": rel(p),
        "class_name": class_name,
        "extends": extends,
        "lines": len(lines),
        "doc": " ".join(doc)[:220] if doc else "—",
        "preloads": sorted(set(preloads + dynamic)),
        "refs": sorted(set(re.findall(r'res://assets/[A-Za-z0-9_\-./%]+', text)))[:20],
    }


def build_asset_refs(texts: dict[str, str]):
    exact: dict[str, set[str]] = defaultdict(set)
    dynamic_prefixes: list[tuple[str, str]] = []
    lit_re = re.compile(r'res://assets/[A-Za-z0-9_\-./%]+')
    for f, text in texts.items():
        for m in lit_re.finditer(text):
            lit = m.group(0).rstrip(".")
            if "%" in lit:
                cut = lit.split("%", 1)[0]
                prefix = cut if cut.endswith("/") else cut.rsplit("/", 1)[0] + "/"
                dynamic_prefixes.append((prefix, f))
            elif not lit.endswith("/"):
                exact[lit].add(f)
    return exact, dynamic_prefixes


def refs_for_asset(asset_rel: str, exact, dynamic_prefixes) -> str:
    key = "res://" + asset_rel
    if key in exact:
        fs = sorted(exact[key])
        return ", ".join(fs[:3]) + (" …" if len(fs) > 3 else "")
    for prefix, f in dynamic_prefixes:
        if key.startswith(prefix):
            return f"目录动态加载（{f}）"
    return "未被字面引用（动态/预留）"


def strip_comments(text: str) -> str:
    out = []
    for line in text.splitlines():
        s = line.lstrip()
        if s.startswith("#") or s.startswith("//"):
            out.append("")
        else:
            out.append(line.split("#", 1)[0])
    return "\n".join(out)


def build_code_refs(scripts: list[dict], texts: dict[str, str]) -> dict[str, set[str]]:
    refs: dict[str, set[str]] = defaultdict(set)
    for s in scripts:
        path = s["path"]
        key = "res://" + path
        for f, text in texts.items():
            # 数据/清单 JSON 不作为代码引用来源
            if f == path or f.endswith(".json"):
                continue
            clean = strip_comments(text)
            if key in clean:
                refs[path].add(f)
                continue
            if s["class_name"] and re.search(r"\b" + re.escape(s["class_name"]) + r"\b", clean):
                refs[path].add(f)
    return refs


def build_autoload_refs(texts: dict[str, str]) -> dict[str, set[str]]:
    refs: dict[str, set[str]] = defaultdict(set)
    pg = read(ROOT / "project.godot")
    for m in re.finditer(r'^(\w+)="\*?(res://[^"]+)"', pg, re.M):
        name, path = m.group(1), m.group(2)
        for f, text in texts.items():
            if f.endswith(".gd") and re.search(r"\b" + re.escape(name) + r"\b", strip_comments(text)):
                refs[path].add(f)
    return refs


def write_asset_index(assets: list[Path], texts: dict[str, str]) -> int:
    exact, dyn = build_asset_refs(texts)
    groups: dict[str, list[Path]] = defaultdict(list)
    for a in assets:
        parts = rel(a).split("/")
        key = parts[2] if len(parts) > 2 and parts[1] in ("shared", "modes") else parts[1]
        if parts[1] == "modes" and len(parts) > 3:
            key = f"modes/{parts[2]}/{parts[3]}"
        groups[key].append(a)

    lines = [
        "# 资源索引（自动生成）",
        "",
        f"> 生成时间：{datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')}　"
        f"文件：{len(assets)}　合计：{human(sum(p.stat().st_size for p in assets))}",
        ">",
        "> 重新生成：`python tools/refresh_index.py`。不要手改本文件。",
        "",
        "## 域汇总",
        "",
        "| 域 | 文件 | 体积 | 说明 |",
        "|---|---:|---:|---|",
    ]
    for g in sorted(groups):
        fs = groups[g]
        desc = DOMAIN_DESC.get(g.split("/")[-1], "—")
        lines.append(f"| `{g}` | {len(fs)} | {human(sum(p.stat().st_size for p in fs))} | {desc} |")
    lines += ["", "## 逐文件清单", ""]
    for g in sorted(groups):
        fs = groups[g]
        lines += [f"<details><summary><b>{g}</b>（{len(fs)} 个，{human(sum(p.stat().st_size for p in fs))}）</summary>", ""]
        lines += ["| 文件 | 体积 | 被谁引用 |", "|---|---:|---|"]
        for p in fs:
            ar = rel(p)
            lines.append(f"| `{ar}` | {human(p.stat().st_size)} | {refs_for_asset(ar, exact, dyn)} |")
        lines += ["", "</details>", ""]
    out = DOCS / "asset-index.md"
    out.write_text("\n".join(lines), encoding="utf-8")
    return len(assets)


def write_code_map(scripts: list[dict], texts: dict[str, str]) -> None:
    refs = build_code_refs(scripts, texts)
    autoload_refs = build_autoload_refs(texts)
    lines = [
        "# 代码地图（自动生成）",
        "",
        f"> 生成时间：{datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')}　脚本：{len(scripts)}",
        ">",
        "> 重新生成：`python tools/refresh_index.py`。不要手改本文件。",
        "",
        "## 目录职责",
        "",
        "| 目录 | 职责 |",
        "|---|---|",
        "| `src/main/` | 模式选择壳：单实例加载/卸载两个模式 |",
        "| `src/modes/knight/` | 骑士飞行棋（雷域）入口与专属逻辑 |",
        "| `src/modes/party/` | 岔路决斗入口与专属逻辑 |",
        "| `src/shared/pieces/` | 两模式共用的棋子骨骼/动作/动画工具 |",
        "| `src/shared/content/` | 内容包加载与校验 |",
        "| `src/shared/save/` | 共享存档服务（按模式分目录） |",
        "| `src/shared/audio/` | 共享 BGM 服务（autoload） |",
        "| `src/shared/runtime/` | 验收计时器（--quit-after） |",
        "",
        "## 共享模块被谁引用",
        "",
        "| 共享模块 | 引用方 |",
        "|---|---|",
    ]
    shared: dict[str, set[str]] = defaultdict(set)
    for s in scripts:
        for p in s["preloads"]:
            if "src/shared/" in p:
                shared[p.removeprefix("res://")].add(s["path"])
    # 通过 class_name / autoload 调用也算共享模块引用
    for s in scripts:
        if "src/shared/" in s["path"]:
            for f in refs.get(s["path"], set()):
                if f != s["path"]:
                    shared[s["path"]].add(f)
    for path, fs in autoload_refs.items():
        if "src/shared/" in path:
            shared[path.removeprefix("res://")].update(fs)
    for p in sorted(shared):
        lines.append(f"| `{p}` | " + ", ".join(f"`{x}`" for x in sorted(shared[p])) + " |")
    lines += ["", "## 脚本清单", ""]
    for s in scripts:
        r = refs.get(s["path"], set())
        lines += [
            f"### `{s['path']}`",
            "",
            f"- 职责：{s['doc']}",
            f"- 类型：`{s['class_name']}`" if s["class_name"] else "- 类型：无 class_name",
            f"- 继承：`{s['extends'] or '—'}`　行数：{s['lines']}",
            "- 预加载：" + (", ".join(f"`{x}`" for x in s["preloads"]) if s["preloads"] else "—"),
            "- 被引用：" + (", ".join(f"`{x}`" for x in sorted(r)) if r else "入口/未被静态引用"),
            "",
        ]
    (DOCS / "code-map.md").write_text("\n".join(lines), encoding="utf-8")


def write_structure() -> None:
    def stat_dir(rel_dir: str) -> tuple[int, int]:
        p = ROOT / rel_dir
        if not p.exists():
            return 0, 0
        n = b = 0
        for f in p.rglob("*"):
            if f.is_file() and ".godot" not in f.parts:
                n += 1
                b += f.stat().st_size
        return n, b

    rows = [
        ("src/main/", "模式选择壳"),
        ("src/modes/knight/", "骑士飞行棋（雷域）"),
        ("src/modes/party/", "岔路决斗"),
        ("src/shared/", "共享服务与棋子工具"),
        ("assets/shared/", "两模式共享的唯一资源副本"),
        ("assets/modes/party/", "岔路决斗同名不同内容/专属资源"),
        ("content/catalog/", "按域内容包清单（增量更新）"),
        ("dist/content/", "按域 zip 内容包（默认只打小域）"),
        ("docs/index/", "自动索引"),
        ("docs/verification/", "各阶段无头跑局与导入日志"),
        ("tools/", "索引/内容包/验收脚本"),
    ]
    lines = [
        "# 目录结构（自动生成）",
        "",
        f"> 生成时间：{datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')}",
        ">",
        "> 重新生成：`python tools/refresh_index.py`。",
        "",
        "| 目录 | 职责 | 文件 | 体积 |",
        "|---|---|---:|---:|",
    ]
    for r, d in rows:
        n, b = stat_dir(r.rstrip("/"))
        lines.append(f"| `{r}` | {d} | {n} | {human(b)} |")
    lines += [
        "",
        "## 规则",
        "",
        "- 两模式共用的资源只放在 `assets/shared/`，任何模式都不得再复制一份。",
        "- 同名但内容不同的资源放 `assets/modes/<mode>/`，禁止覆盖 shared。",
        "- 新增/删除资源后运行 `python tools/refresh_index.py`，同步索引与内容包清单。",
        "- 废弃资源移入 `assets/.deprecated/`，保留一个版本周期后再清理。",
        "",
        "## 模式入口",
        "",
        "```",
        "main.tscn (Launcher)",
        "├─ src/modes/knight/knight.tscn → Main.gd   （骑士飞行棋）",
        "└─ src/modes/party/party.tscn   → Game.gd   （岔路决斗）",
        "```",
    ]
    (DOCS / "structure.md").write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    DOCS.mkdir(parents=True, exist_ok=True)
    texts = code_texts()
    scripts = [script_meta(p, texts) for p in all_scripts()]
    assets = asset_files()
    n = write_asset_index(assets, texts)
    write_code_map(scripts, texts)
    write_structure()
    rc = catalog.main()
    print(f"[index] assets={n} scripts={len(scripts)} -> docs/index/*.md")
    return rc


if __name__ == "__main__":
    sys.exit(main())
