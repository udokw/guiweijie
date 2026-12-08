#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""按域把 content/catalog 打成 zip（增量更新用）。

- 每个 zip 含 pack.json + 该域全部文件，路径保持工程相对路径。
- 默认跳过 >64MB 的域，避免在仓库里产生一份和 assets/ 等大的重复包；
  需要完整包时显式加 --max-mb 99999 或 --only <domain>。

用法：
  python tools/pack_content.py                       # 只打小域
  python tools/pack_content.py --only audio,dice     # 指定域
  python tools/pack_content.py --max-mb 99999        # 全部域（会占约 1.8GB）
"""
from __future__ import annotations

import argparse
import json
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MB = 1 << 20


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="", help="逗号分隔的域 id")
    ap.add_argument("--max-mb", type=float, default=64.0)
    ap.add_argument("--out", default="dist/content")
    args = ap.parse_args()

    only = {x.strip() for x in args.only.split(",") if x.strip()}
    index = json.loads((ROOT / "content" / "index.json").read_text(encoding="utf-8"))
    out_dir = ROOT / args.out
    out_dir.mkdir(parents=True, exist_ok=True)
    made = skipped = 0
    for d in index["domains"]:
        domain = d["id"]
        if only and domain not in only:
            continue
        if d["bytes"] > args.max_mb * MB:
            print(f"[skip] {domain:<14} {d['bytes'] / MB:.1f} MB > {args.max_mb:.0f} MB")
            skipped += 1
            continue
        manifest_path = ROOT / d["manifest"]
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        zip_path = out_dir / f"{domain}-{d['version']}.zip"
        with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
            z.write(manifest_path, "pack.json")
            for f in manifest["files"]:
                p = ROOT / f["path"]
                z.write(p, f["path"])
        print(f"[pack] {domain:<14} -> {zip_path.relative_to(ROOT)} ({zip_path.stat().st_size / MB:.1f} MB)")
        made += 1
    print(f"[pack] done made={made} skipped={skipped} out={out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
