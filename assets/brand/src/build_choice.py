import os
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont

from logo_lib import (SANS, glyph_mask, fit_mask, place, over, rgba_layer, hex2rgb,
                      vignette, add_grain, fbm, render_text_mask, dilate, gauss)
from ink import shuimo, BRUSH

OUT = r'G:\AI\app逆向\KnightChessGodot\design-demos\logo'
W = r'g:\AI\AI聊天逆向工具\temp_20261207_14\work'


def glyph(h):
    m = glyph_mask(wght=400, px=int(h * 1.6), path=BRUSH)
    m, _ = fit_mask(m, h)
    return m


def text_glyph(text, h, tracking=0.12):
    m = render_text_mask(text, BRUSH, 400, int(h * 1.7), tracking=int(h * 0.17 * tracking))
    m, _ = fit_mask(m, h)
    return m


def resize_rgba(img, size):
    a = img[..., 3:4]
    pm = np.dstack([img[..., :3] * a, a])
    pm = cv2.resize(pm, (size, size), interpolation=cv2.INTER_AREA)
    a2 = np.clip(pm[..., 3:4], 0, 1)
    rgb = pm[..., :3] / np.maximum(a2, 1e-6)
    return np.dstack([np.clip(rgb, 0, 1), a2])


def save(rgba, path, size=None):
    img = rgba if size is None else resize_rgba(rgba, size)
    arr = np.dstack([np.clip(img[..., :3], 0, 1) * 255,
                     np.clip(img[..., 3], 0, 1) * 255]).astype(np.uint8)
    Image.fromarray(arr, 'RGBA').save(path, optimize=True)


def halo(lay, S, color=(0.96, 0.90, 0.78), width=0.0042, alpha=0.85, glow=0.30):
    a = (lay[..., 3] > 0.5).astype(np.float32)
    ring = np.clip(dilate(a, max(2, int(width * S))) - a, 0, 1)
    ring = gauss(ring, 0.0012 * S) * alpha
    glowm = gauss(a, 0.012 * S) * glow
    base = rgba_layer(np.array(color, np.float32), np.clip(ring * 0.7 + glowm, 0, 1))
    return over(base, lay)


def icon(variant, canvas=3072, ratio=0.66):
    c = np.zeros((canvas, canvas, 4), np.float32)
    m = glyph(int(canvas * ratio))
    lay = shuimo(m, variant, 'dry')
    return place(c, lay, (canvas - lay.shape[1]) // 2, (canvas - lay.shape[0]) // 2)


def icon_dilute(canvas=3072, ratio=0.66):
    c = np.zeros((canvas, canvas, 4), np.float32)
    m = glyph(int(canvas * ratio))
    lay = shuimo(m, 'dark', 'dry')
    lay[..., 3] *= 0.62
    return place(c, lay, (canvas - lay.shape[1]) // 2, (canvas - lay.shape[0]) // 2)


def lockup(variant, canvas=3072):
    H = int(canvas * 0.36)
    xw = text_glyph('归位', int(H * 0.35))
    ha = glyph(H)
    dot_r = max(2, int(H * 0.018))
    gap = int(H * 0.10)
    Wc = xw.shape[1] + gap + dot_r * 2 + gap + ha.shape[1]
    Hc = H + int(H * 0.05)
    c = np.zeros((Hc, Wc, 4), np.float32)
    yc = int(Hc * 0.5 + H * 0.04)
    sl = shuimo(xw, variant, 'dry')
    sl[..., 3] *= 0.86            # 归位轻
    c = place(c, sl, 0, yc - xw.shape[0] // 2)
    x = xw.shape[1] + gap
    dot = np.zeros((dot_r * 2, dot_r * 2), np.float32)
    cv2.circle(dot, (dot_r, dot_r), dot_r, 1.0, -1, cv2.LINE_AA)
    c = place(c, shuimo(dot, variant, 'dry'), x, yc - dot_r)
    x += dot_r * 2 + gap
    c = place(c, shuimo(ha, variant, 'dry'), x, Hc - H)
    pad = int(H * 0.24)
    out = np.zeros((c.shape[0] + pad * 2, c.shape[1] + pad * 2, 4), np.float32)
    out = place(out, c, pad, pad)
    sq = np.zeros((canvas, canvas, 4), np.float32)
    return place(sq, out, (canvas - out.shape[1]) // 2, (canvas - out.shape[0]) // 2)


def paper_bg(Wd, Ht, mode):
    base = hex2rgb('#EFE6D3' if mode == 'lightbg' else '#0D1214')
    bg = np.ones((Ht, Wd, 3), np.float32) * base[None, None, :]
    yy, xx = np.mgrid[0:Ht, 0:Wd].astype(np.float32)
    grad = 1.0 + 0.05 * (1 - yy / Ht) - 0.03 * (xx / Wd)
    bg = np.clip(bg * grad[..., None], 0, 1)
    fib = fbm((Ht, Wd), 240, 5, 9)
    bg = np.clip(bg * (0.985 + 0.045 * (fib - 0.5)[..., None]), 0, 1)
    bg = bg * vignette((Ht, Wd), 0.24 if mode == 'darkbg' else 0.10)[..., None]
    return add_grain(bg, 0.005, 4)


def banner(mode, Wd=2560, Ht=1440):
    bg = paper_bg(Wd, Ht, mode)
    canvas = np.dstack([bg, np.ones((Ht, Wd, 1), np.float32)])
    Hm = int(Ht * 0.46)
    m = glyph(Hm)
    if mode == 'darkbg':
        lay = halo(shuimo(m, 'light', 'dry'), Hm)
    else:
        lay = shuimo(m, 'dark', 'dry')
    return place(canvas, lay, int(Wd * 0.085), int((Ht - lay.shape[0]) / 2))


def verify(bg_path, variant, out_name, title, wrong_label, fix_label, crop_bottom=0, fix='halo'):
    Wd, Ht = 2560, 1440
    bg = np.array(Image.open(bg_path).convert('RGB'), np.float32) / 255.0
    if crop_bottom:
        bg = bg[:-crop_bottom]
    bg = cv2.resize(bg, (Wd, Ht), interpolation=cv2.INTER_AREA)
    canvas = np.dstack([bg, np.ones((Ht, Wd, 1), np.float32)])
    fade = np.linspace(0.60, 0.0, 170, dtype=np.float32)[:, None]
    dark = variant == 'light'
    bar = np.array([0.03, 0.05, 0.06] if dark else [0.97, 0.96, 0.94], np.float32)
    canvas[:170, :, :3] = canvas[:170, :, :3] * (1 - fade[..., None]) + bar * fade[..., None]
    canvas[Ht - 150:, :, :3] = canvas[Ht - 150:, :, :3] * 0.55 + bar * 0.45
    xs = [int(Wd * (0.135 + 0.245 * i)) for i in range(4)]
    for i in range(4):
        pv = variant
        if i == 2:
            pv = 'light' if variant == 'dark' else 'dark'
        m = glyph(400 if i < 3 else 320)
        lay = shuimo(m, pv, 'dry')
        if i == 3:
            if fix == 'halo':
                lay = halo(lay, m.shape[0])
            else:
                # 浅底修正：加一层极淡纸色底衬
                pad = np.zeros((m.shape[0], m.shape[1]), np.float32)
                cv2.ellipse(pad, (m.shape[1] // 2, m.shape[0] // 2),
                            (int(m.shape[1] * 0.62), int(m.shape[0] * 0.60)), 0, 0, 360, 0.16, -1)
                lay = over(rgba_layer(np.array([1.0, 0.97, 0.90], np.float32), gauss(pad, m.shape[0] * 0.02)), lay)
        canvas = place(canvas, lay, xs[i] - lay.shape[1] // 2, int(Ht * 0.43) - lay.shape[0] // 2)
        sm = glyph(116)
        lay2 = shuimo(sm, pv, 'dry')
        canvas = place(canvas, lay2, xs[i] - lay2.shape[1] // 2, int(Ht * 0.695))
    im = Image.fromarray((np.clip(canvas[..., :3], 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(SANS, 46)
    fs = ImageFont.truetype(SANS, 30)
    fg = (232, 240, 240) if dark else (28, 34, 36)
    sub = (152, 168, 172) if dark else (96, 104, 106)
    d.text((58, 46), title, font=f, fill=fg)
    labels = ['定稿 · 450px', '定稿 · 120px', wrong_label, fix_label]
    for i, lab in enumerate(labels):
        tw = d.textlength(lab, font=fs)
        col = fg if i < 2 else ((235, 150, 130) if i == 2 else (150, 210, 200))
        if not dark:
            col = (28, 34, 36) if i < 2 else ((168, 62, 50) if i == 2 else (16, 96, 84))
        d.text((xs[i] - tw / 2, int(Ht * 0.845)), lab, font=fs, fill=col)
    d.text((58, Ht - 96), '上排为实际使用版 · 下排为 120px 缩小验证 · 第三列为错色反例 · 第四列为修正方案', font=fs, fill=sub)
    im.save(os.path.join(OUT, out_name))


def compare_light():
    tile = 760
    hgt = 900
    out = np.ones((hgt, tile * 2 + 60, 3), np.float32) * np.array([0.05, 0.07, 0.08], np.float32)
    m = glyph(560)
    for i in range(2):
        lay = shuimo(m, 'light', 'dry')
        if i == 1:
            lay = lay.copy()
            lay[..., 3] *= 0.62
        c = np.zeros((hgt, tile, 4), np.float32)
        c = place(c, lay, (tile - lay.shape[1]) // 2, (hgt - lay.shape[0]) // 2)
        a = c[..., 3:4]
        x0 = 30 + i * (tile + 30)
        reg = out[:, x0:x0 + tile]
        out[:, x0:x0 + tile] = c[..., :3] * a + reg * (1 - a)
    im = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(SANS, 34)
    d.text((30, 810), 'A 提亮：只把墨色换成米白，alpha 不变 → 墨粒与毛边完整', font=f, fill=(220, 230, 232))
    d.text((30, 852), 'B 降墨量：降低不透明度 → 边缘变糊、颗粒感变弱（不推荐）', font=f, fill=(220, 230, 232))
    im.save(os.path.join(OUT, 'compare_shuimo_light.png'))


def contact():
    PX = 420
    tiles = []
    for v, bg in [('dark', (0.945, 0.935, 0.905)), ('light', (0.043, 0.062, 0.070)), ('mono', (0.545, 0.545, 0.525))]:
        im = np.array(Image.open(os.path.join(OUT, f'jie_shuimo_choice_icon_{v}_2048.png')).convert('RGBA'), np.float32) / 255
        im = cv2.resize(im, (PX, PX), interpolation=cv2.INTER_AREA)
        base = np.ones((PX, PX, 3), np.float32) * np.array(bg, np.float32)
        tiles.append(im[..., :3] * im[..., 3:4] + base * (1 - im[..., 3:4]))
    lk = np.array(Image.open(os.path.join(OUT, 'jie_shuimo_choice_lockup_dark_2048.png')).convert('RGBA'), np.float32) / 255
    lk = cv2.resize(lk, (700, 700), interpolation=cv2.INTER_AREA)
    base = np.ones((700, 700, 3), np.float32) * np.array([0.945, 0.935, 0.905], np.float32)
    lock = lk[..., :3] * lk[..., 3:4] + base * (1 - lk[..., 3:4])
    bn = np.array(Image.open(os.path.join(OUT, 'jie_shuimo_choice_banner_lightbg_16x9.png')).convert('RGB'), np.float32) / 255
    bn = cv2.resize(bn, (760, 428), interpolation=cv2.INTER_AREA)
    sheet = np.ones((740, PX * 3 + 700 + 760 + 5 * 26, 3), np.float32)
    x = 26
    for t in tiles:
        sheet[26:26 + PX, x:x + PX] = t
        x += PX + 26
    sheet[26:26 + 700, x:x + 700] = lock
    x += 700 + 26
    sheet[26:26 + 428, x:x + 760] = bn
    im = Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(SANS, 30)
    d.text((30, 470), '偏枯定稿 · 深形 / 浅形 / 单色 / 组合 / 启动图', font=f, fill=(28, 34, 36))
    im.save(os.path.join(OUT, 'contact_shuimo_choice.png'))


if __name__ == '__main__':
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == 'all':
        for v in ['dark', 'light', 'mono']:
            c = icon(v)
            for s in (2048, 1024):
                save(c, os.path.join(OUT, f'jie_shuimo_choice_icon_{v}_{s}.png'), s)
            if v == 'dark':
                for s in (512, 256):
                    save(c, os.path.join(OUT, f'jie_shuimo_choice_icon_dark_{s}.png'), s)
        c = icon_dilute()
        for s in (2048, 1024):
            save(c, os.path.join(OUT, f'jie_shuimo_choice_icon_light_dilute_{s}.png'), s)
        mono = icon('mono')
        save(mono, os.path.join(OUT, 'jie_shuimo_choice_mono_512.png'), 512)
        save(mono, os.path.join(OUT, 'jie_shuimo_choice_mono_256.png'), 256)
        for v in ['dark', 'light']:
            c = lockup(v)
            for s in (2048, 1024):
                save(c, os.path.join(OUT, f'jie_shuimo_choice_lockup_{v}_{s}.png'), s)
        for mode in ['darkbg', 'lightbg']:
            b = banner(mode)
            arr = np.dstack([np.clip(b[..., :3], 0, 1) * 255, np.full(b.shape[:2] + (1,), 255.0)]).astype(np.uint8)
            Image.fromarray(arr, 'RGBA').save(os.path.join(OUT, f'jie_shuimo_choice_banner_{mode}_16x9.png'), optimize=True)
        compare_light()
        contact()
        verify(os.path.join(W, 'bg_suzhou.jpg'), 'dark', 'verify_choice_suzhou.png',
               '苏州白墙 · 深形版', '反例：浅形版', '修正：极淡纸色底衬', fix='pad')
        verify(os.path.join(W, 'bg_iceland.jpg'), 'dark', 'verify_choice_iceland.png',
               '冰岛雪原 · 深形版', '反例：浅形版', '修正：极淡纸色底衬', fix='pad')
        verify(os.path.join(W, 'bg_leiyu.jpg'), 'light', 'verify_choice_leiyu.png',
               '雷域雷暴 · 浅形版', '反例：深形版', '修正：1.5px 米白描边 + 微光', crop_bottom=120, fix='halo')
        print('choice done')
