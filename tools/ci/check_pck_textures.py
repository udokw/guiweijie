#!/usr/bin/env python3
"""CI guard: verify that piece textures really made it into the exported PCK.

Works on Android .apk and iOS .ipa (both are zip files containing a .pck).
Counts the imported .ctex entries for:
  - assets/shared/pieces/*/gen/*.png      (expected 131; 2 swordsman albedo excluded)
  - assets/shared/pieces/*/*.png          (expected 0; preview PNGs excluded)
  - assets/shared/pieces_lod/*.png        (expected 24)
"""
import argparse
import glob
import os
import re
import shutil
import struct
import sys
import tempfile
import zipfile


def read_pck_paths(path):
    with open(path, 'rb') as f:
        if f.read(4) != b'GDPC':
            raise RuntimeError('not a Godot PCK')
        pack_version, = struct.unpack('<I', f.read(4))
        f.read(12)  # engine version
        f.read(4)   # pack flags
        f.read(8)   # file_base
        directory_offset, = struct.unpack('<Q', f.read(8))
        f.seek(directory_offset)
        count, = struct.unpack('<I', f.read(4))
        paths = []
        for _ in range(count):
            n, = struct.unpack('<I', f.read(4))
            p = f.read(n).decode('utf-8', 'replace').rstrip('\x00')
            f.read(36)  # offset, size, md5, flags
            paths.append(p)
    return paths


def expected_map(root):
    groups = {'gen': [], 'flat': [], 'lod': []}
    patterns = [
        os.path.join(root, 'assets/shared/pieces/**/*.png.import'),
        os.path.join(root, 'assets/shared/pieces_lod/**/*.png.import'),
    ]
    for pattern in patterns:
        for imp in glob.glob(pattern, recursive=True):
            text = open(imp, encoding='utf-8').read()
            match = re.search(r'path="res://([^"]+\.ctex)"', text)
            if not match:
                continue
            src = os.path.relpath(imp, root).replace('\\', '/')
            if '/pieces_lod/' in '/' + src:
                group = 'lod'
            elif '/gen/' in '/' + src:
                group = 'gen'
            else:
                group = 'flat'
            groups[group].append((src[:-7], match.group(1)))
    return groups


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('artifact')
    ap.add_argument('root', nargs='?', default='.')
    ap.add_argument('--expect-gen', type=int, default=131)
    ap.add_argument('--expect-flat', type=int, default=0)
    ap.add_argument('--expect-lod', type=int, default=24)
    args = ap.parse_args()

    groups = expected_map(args.root)
    with zipfile.ZipFile(args.artifact) as z:
        entries = z.namelist()
        pcks = sorted(
            (n for n in entries if n.lower().endswith('.pck')),
            key=lambda n: z.getinfo(n).file_size,
            reverse=True,
        )
        print(f'artifact={os.path.basename(args.artifact)} entries={len(entries)} pck={pcks[:3]}')
        if pcks:
            pck_name = pcks[0]
            print(f'pck_size_bytes={z.getinfo(pck_name).file_size}')
            fd, tmp = tempfile.mkstemp(suffix='.pck')
            os.close(fd)
            try:
                with z.open(pck_name) as src, open(tmp, 'wb') as dst:
                    shutil.copyfileobj(src, dst, 1024 * 1024)
                paths = read_pck_paths(tmp)
            finally:
                os.unlink(tmp)
            pset = set(paths)
        else:
            # Android Godot export embeds imported resources directly in the APK.
            paths = [n for n in entries if n.endswith('.ctex')]
            pset = set(paths)
            print('mode=direct_ctex')
        print(f'resource_files={len(paths)} ctex_total={sum(1 for p in paths if p.endswith(".ctex"))}')
        suffix_mode = not pcks
        def present_ctex(ctex):
            return any(e.endswith(ctex) for e in pset) if suffix_mode else ctex in pset
        expected = {'gen': args.expect_gen, 'flat': args.expect_flat, 'lod': args.expect_lod}
        failed = False
        for group in ('gen', 'flat', 'lod'):
            rows = groups[group]
            present = sum(1 for _, ctex in rows if present_ctex(ctex))
            print(f'{group}: expected_files={len(rows)} present={present} required={expected[group]}')
            for src, ctex in rows:
                if not present_ctex(ctex):
                    intentional = group == 'flat' or src.endswith(('final_swordsman_albedo.png', 'final_swordsman_fix8_albedo.png'))
                    print(('  excluded ' if intentional else '  MISSING ') + src)
            if present != expected[group]:
                failed = True
    if failed:
        print('PIECE_TEXTURE_CHECK_FAILED')
        return 1
    print('PIECE_TEXTURE_CHECK_OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
