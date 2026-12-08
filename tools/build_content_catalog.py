#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""按域生成内容包清单与版本号（增量更新用）。

产物：
  content/index.json
  content/catalog/<domain>/pack.json

每个 pack.json 列出该域的根目录、所有文件的大小与 SHA-256、树的聚合哈希。
运行时 ContentPacks 仍扫描 content/packs/<id>/<version>/，catalog 是构建期
打包/差分的事实源；以后只改一个域时，对比 manifests 即可生成增量包。
"""
from __future__ import annotations

import hashlib
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

DOMAINS = {
    "characters": {
        "roots": ["assets/shared/pieces", "assets/shared/pieces_lod",
                  "assets/shared/figures", "assets/shared/data/characters.json"],
        "note": "24 名棋子的模型/贴图/LOD/人物文案，两模式共享",
    },
    "themes": {
        "roots": ["assets/shared/textures", "assets/shared/hdri", "assets/shared/levels"],
        "note": "16 个主题的地表、天空与棋盘场景资源",
    },
    "loadscreen": {
        "roots": ["assets/shared/loadscreen"],
        "note": "每个主题 3 张加载插画；岔路决斗模式只展示可玩的 12 人",
    },
    "audio": {
        "roots": ["assets/shared/sounds", "assets/shared/audio", "assets/shared/voice"],
        "note": "BGM/SFX/语音，统一由 shared/audio/AudioService 播放",
    },
    "ui": {
        "roots": ["assets/shared/icons", "assets/shared/theme", "assets/shared/fonts"],
        "note": "UI 主题、字体、图标；两个模式共用一套外观",
    },
    "pbr": {
        "roots": ["assets/shared/pbr"],
        "note": "PBR 材质贴图",
    },
    "gameplay-data": {
        "roots": ["assets/shared/data/board.json", "assets/shared/data/points.json",
                  "assets/modes/party/data/game_config.json"],
        "note": "棋盘/点数/岔路决斗玩法配置；玩法数值本轮不改",
    },
    "equipment": {
        "roots": [],
        "note": "装备/天赋/武器 v0.1 由代码与 game_config 驱动，暂无独立资源；后续可在此域增包",
    },
    "dice": {
        "roots": ["assets/shared/sounds/dice_move.wav"],
        "note": "骰子音效共享；骰面与动画由代码生成",
    },
}


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def project_version() -> str:
    text = (ROOT / "project.godot").read_text(encoding="utf-8")
    m = re.search(r'config/version="([^"]+)"', text)
    return m.group(1) if m else "0.0.0"


def collect(roots: list[str]) -> list[dict]:
    files: list[dict] = []
    for rel_root in roots:
        p = ROOT / rel_root
        if p.is_file():
            files.append({"path": rel_root, "size": p.stat().st_size, "sha256": sha256(p)})
        elif p.is_dir():
            for f in sorted(p.rglob("*")):
                if f.is_file() and f.suffix != ".import":
                    files.append({
                        "path": str(f.relative_to(ROOT)).replace("\\", "/"),
                        "size": f.stat().st_size,
                        "sha256": sha256(f),
                    })
    files.sort(key=lambda x: x["path"])
    return files


def main() -> int:
    version = project_version()
    out_root = ROOT / "content" / "catalog"
    out_root.mkdir(parents=True, exist_ok=True)
    domains_out = []
    total_files = 0
    total_bytes = 0
    for domain_id, meta in DOMAINS.items():
        files = collect(meta["roots"])
        tree_src = "\n".join(f"{f['path']}:{f['sha256']}" for f in files)
        tree_hash = hashlib.sha256(tree_src.encode("utf-8")).hexdigest()
        total = sum(f["size"] for f in files)
        manifest = {
            "format": 1,
            "game": "guiweijie",
            "id": domain_id,
            "version": version,
            "mode": "shared",
            "roots": meta["roots"],
            "file_count": len(files),
            "bytes": total,
            "tree_sha256": tree_hash,
            "note": meta["note"],
            "files": files,
        }
        d = out_root / domain_id
        d.mkdir(parents=True, exist_ok=True)
        (d / "pack.json").write_text(
            json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
        domains_out.append({
            "id": domain_id,
            "version": version,
            "mode": "shared",
            "file_count": len(files),
            "bytes": total,
            "tree_sha256": tree_hash,
            "manifest": f"content/catalog/{domain_id}/pack.json",
            "note": meta["note"],
        })
        total_files += len(files)
        total_bytes += total
        print(f"[catalog] {domain_id:<14} files={len(files):<4} bytes={total}")

    index = {
        "project": "guiweijie",
        "format": 1,
        "version": version,
        "generated_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "total_files": total_files,
        "total_bytes": total_bytes,
        "domains": domains_out,
    }
    (ROOT / "content" / "index.json").write_text(
        json.dumps(index, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[catalog] index.json domains={len(domains_out)} files={total_files} bytes={total_bytes}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
