"""生成外壳启动器图标 GuiWeiJie_Launcher.ico（含 16/32/48/64/128/256）。

小尺寸用品牌目录的简化版单字，避免缩到 16px 糊成一团；大尺寸用深墨原版。
用法：python make_icon.py
"""
import io
import os
import struct

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ICON_DIR = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "brand", "icon"))
OUT = os.path.join(HERE, "GuiWeiJie_Launcher.ico")

SMALL_SRC = "jie_shuimo_choice_mono_256_simplified.png"   # 16/32/48
LARGE_SRC = "jie_shuimo_choice_icon_dark_512.png"         # 64/128/256


def load_rgba(name):
    im = Image.open(os.path.join(ICON_DIR, name)).convert("RGBA")
    return im


def resize(im, size):
    return im.resize((size, size), Image.LANCZOS)


def bmp_entry(im):
    """32bpp BGRA 的 ICO 条目（BMP DIB，非 PNG），兼容性最好。"""
    w, h = im.size
    px = im.tobytes()  # RGBA, top-down
    rows = []
    for y in range(h - 1, -1, -1):  # BMP 自下而上
        row = bytearray()
        base = y * w * 4
        for x in range(w):
            r, g, b, a = px[base + x * 4: base + x * 4 + 4]
            row += bytes((b, g, r, a))
        rows.append(bytes(row))
    pixels = b"".join(rows)
    mask_row = ((w + 31) // 32) * 4
    mask = b"\x00" * (mask_row * h)
    header = struct.pack(
        "<IiiHHIIiiII", 40, w, h * 2, 1, 32, 0,
        len(pixels) + len(mask), 0, 0, 0, 0)
    return header + pixels + mask


def png_entry(im):
    buf = io.BytesIO()
    im.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def main():
    small = load_rgba(SMALL_SRC)
    large = load_rgba(LARGE_SRC)
    entries = []
    for size in (16, 32, 48):
        entries.append((size, bmp_entry(resize(small, size))))
    for size in (64, 128):
        entries.append((size, bmp_entry(resize(large, size))))
    entries.append((256, png_entry(resize(large, 256))))

    out = bytearray(struct.pack("<HHH", 0, 1, len(entries)))
    offset = 6 + 16 * len(entries)
    for size, data in entries:
        out += struct.pack(
            "<BBBBHHII",
            0 if size >= 256 else size,
            0 if size >= 256 else size,
            0, 0, 1, 32, len(data), offset)
        offset += len(data)
    for _, data in entries:
        out += data

    with open(OUT, "wb") as f:
        f.write(out)
    print("wrote", OUT, len(out), "bytes")


if __name__ == "__main__":
    main()
