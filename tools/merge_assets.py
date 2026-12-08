#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""阶段 C：资源唯一化（本工程内一次性执行，可重复执行时自动跳过已迁移目录）。

做的事：
  1. 把 assets/<domain>/ 整体移动为 assets/shared/<domain>/（同盘 rename，不复制）。
  2. 删除 assets/shared 与 assets/modes 下的 *.import，交给 Godot 重新导入，
     彻底避免“复制 .import 带旧 UID”的污染。
  3. 改写代码/场景/主题/项目配置中的 res://assets/<domain>/ → res://assets/shared/<domain>/，
     同时改写 export_presets.cfg 里的裸路径 assets/<domain>/。
  4. 从老工程（只读）复制岔路决斗独有的资源到 assets/modes/party/：
       data/game_config.json（玩法配置，模式专属）
       sounds/amb_leiyu.wav（同名不同内容，按规则归入 modes，不覆盖共享版本）
  5. 输出去重统计到 docs/verification/stageC_asset_dedupe.json。

用法：
  python tools/merge_assets.py [--party-root "G:/AI/KnightChessParty"]
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
SHARED = ASSETS / "shared"
MODES = ASSETS / "modes"
PARTY_DST = MODES / "party"

# 只改写这些后缀，避免动到历史文档里的示意路径
TEXT_EXT = {".gd", ".tscn", ".tres", ".cfg", ".godot", ".json"}


def tree_stat(path: Path) -> tuple[int, int]:
    if not path.exists():
        return 0, 0
    n = 0
    b = 0
    for p in path.rglob("*"):
        if p.is_file():
            n += 1
            b += p.stat().st_size
    return n, b


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--party-root", default=r"G:/AI/KnightChessParty")
    args = ap.parse_args()
    party_root = Path(args.party_root)

    before_files, before_bytes = tree_stat(ASSETS)
    party_files, party_bytes = tree_stat(party_root / "assets")

    SHARED.mkdir(parents=True, exist_ok=True)
    PARTY_DST.mkdir(parents=True, exist_ok=True)

    domains: list[str] = []
    for d in sorted(ASSETS.iterdir()):
        if not d.is_dir():
            continue
        if d.name in {"shared", "modes", ".deprecated"}:
            continue
        dst = SHARED / d.name
        if dst.exists():
            print(f"[skip] assets/{d.name} 已存在 shared 版本")
            continue
        shutil.move(str(d), str(dst))
        domains.append(d.name)
        print(f"[move] assets/{d.name} -> assets/shared/{d.name}")

    # 模式专属资源（只复制真正需要的两份，其余共享）
    copied: list[str] = []
    party_src = party_root / "assets"
    for rel in ["data/game_config.json", "sounds/amb_leiyu.wav"]:
        src = party_src / rel
        dst = PARTY_DST / rel
        if src.exists():
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)
            copied.append(f"assets/modes/party/{rel}")
            print(f"[copy] party {rel} -> assets/modes/party/{rel}")

    # 删除 import 缓存标记，强制重新导入
    removed_imports = 0
    for base in (SHARED, MODES):
        for imp in base.rglob("*.import"):
            imp.unlink()
            removed_imports += 1

    # 改写引用
    all_domains = sorted({p.name for p in SHARED.iterdir() if p.is_dir()})
    rewrite_targets = [
        p
        for p in ROOT.rglob("*")
        if p.is_file()
        and p.suffix.lower() in TEXT_EXT
        and ".godot" not in p.parts
        and "_staging" not in p.parts
        and "build" not in p.parts
    ]
    changed_files = 0
    changed_hits = 0
    for p in rewrite_targets:
        try:
            text = p.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        original = text
        hits = 0
        for dom in all_domains:
            old = f"res://assets/{dom}/"
            new = f"res://assets/shared/{dom}/"
            if old in text:
                hits += text.count(old)
                text = text.replace(old, new)
            # export_presets.cfg 等裸路径
            if p.suffix.lower() == ".cfg":
                old2 = f"assets/{dom}/"
                new2 = f"assets/shared/{dom}/"
                if old2 in text and f"assets/shared/{dom}/" not in text:
                    hits += text.count(old2)
                    text = text.replace(old2, new2)
        if text != original:
            p.write_text(text, encoding="utf-8")
            changed_files += 1
            changed_hits += hits
            print(f"[rewrite] {p.relative_to(ROOT)} ({hits})")

    after_files, after_bytes = tree_stat(ASSETS)
    report = {
        "before": {
            "host_assets_files": before_files,
            "host_assets_bytes": before_bytes,
            "party_assets_files": party_files,
            "party_assets_bytes": party_bytes,
            "naive_sum_files": before_files + party_files,
            "naive_sum_bytes": before_bytes + party_bytes,
        },
        "after": {
            "assets_files": after_files,
            "assets_bytes": after_bytes,
            "shared_files": tree_stat(SHARED)[0],
            "shared_bytes": tree_stat(SHARED)[1],
            "modes_files": tree_stat(MODES)[0],
            "modes_bytes": tree_stat(MODES)[1],
        },
        "dedupe": {
            "files_saved": before_files + party_files - after_files,
            "bytes_saved": before_bytes + party_bytes - after_bytes,
        },
        "migrated_domains": domains,
        "party_specific_copied": copied,
        "removed_import_files": removed_imports,
        "rewritten_files": changed_files,
        "rewritten_refs": changed_hits,
    }
    out = ROOT / "docs" / "verification" / "stageC_asset_dedupe.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
