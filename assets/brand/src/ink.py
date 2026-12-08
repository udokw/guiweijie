import numpy as np
import cv2
from PIL import Image
from logo_lib import (hex2rgb, smoothstep, fbm, streak_noise, gauss, dilate, erode,
                      dist_inside, warp, rgba_layer, over, fit_mask, render_text_mask)

BRUSH = r'g:\AI\AI聊天逆向工具\temp_20261207_14\work\ZhiMangXing.ttf'
TEX = r'g:\AI\AI聊天逆向工具\temp_20261207_14\work\tex_ink.jpg'
_TEX = None


def ink_tex(shape):
    global _TEX
    if _TEX is None:
        _TEX = np.array(Image.open(TEX).convert('RGB'), np.float32) / 255.0
    h, w = shape
    th, tw = _TEX.shape[:2]
    s = max(h / th, w / tw) * 1.1
    t = cv2.resize(_TEX, (int(tw * s), int(th * s)), interpolation=cv2.INTER_AREA)
    nh, nw = t.shape[:2]
    y0, x0 = (nh - h) // 2, (nw - w) // 2
    return t[y0:y0 + h, x0:x0 + w]


def along_strokes_noise(shape, S, seed=0, step=None):
    """Noise smeared along local stroke tangent -> bristle streaks."""
    h, w = shape
    base = fbm(shape, 5, 4, seed)
    d = gauss(dist_inside(np.ones(shape, np.float32) * 0), 1)
    # tangent field from a smoothed copy of the mask passed via closure is not possible here;
    # caller passes mask-based distance through `S` sized grid: use a soft blob fallback
    return base


def fibers(mask, S, seed=0):
    h, w = mask.shape
    base = fbm((h, w), 3, 5, seed)
    d = gauss(dist_inside(mask), 0.014 * S)
    gy, gx = np.gradient(d)
    norm = np.sqrt(gx ** 2 + gy ** 2) + 1e-6
    tx, ty = -gy / norm, gx / norm
    step = 0.022 * S
    xx, yy = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32))
    acc = np.zeros((h, w), np.float32)
    for k in (-3, -2, -1, 0, 1, 2, 3):
        acc += cv2.remap(base, xx + tx * step * k, yy + ty * step * k,
                         cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    acc /= 7.0
    return acc


def dry(mask, variant, style='layer', seed=31):
    """偏枯三式：min 极简干笔 / layer 层层积墨 / splash 泼溅余墨。"""
    S = mask.shape[0]
    h, w = mask.shape
    dx = (fbm(mask.shape, max(8, int(0.30 * S)), 3, seed) - 0.5) * 0.016 * S
    dy = (fbm(mask.shape, max(8, int(0.30 * S)), 3, seed + 1) - 0.5) * 0.020 * S
    m = warp(mask, dx, dy)
    t = 0.5 + (fbm(mask.shape, max(8, int(0.14 * S)), 3, seed + 6) - 0.5) * 0.34
    m = smoothstep((m - t) / 0.08)
    if style == 'min':
        m = erode(m, max(1, int(0.0018 * S)))
    d = dist_inside(m)
    fib = fibers(m, S, seed + 3)
    tex = ink_tex(m.shape)
    luma = tex.mean(2)
    ink = np.clip(0.5 + (luma - gauss(luma, 0.045 * S)) * 2.6, 0, 1)
    dens = 0.45 * ink + 0.55 * fib
    if style in ('layer', 'splash'):
        xx, yy = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32))
        acc = dens.copy()
        for ox, oy in [(0.05 * S, 0.0), (-0.04 * S, 0.035 * S), (0.02 * S, -0.05 * S)]:
            acc = np.maximum(acc, cv2.remap(dens, xx + ox, yy + oy, cv2.INTER_LINEAR,
                                            borderMode=cv2.BORDER_REFLECT))
        dens = acc
    dens = smoothstep((dens - 0.44) / 0.15)
    struct = smoothstep(d / (0.045 * S))
    cfg = {'min': (0.02, 0.92, 0.16), 'layer': (0.10, 0.85, 0.34), 'splash': (0.08, 0.88, 0.30)}[style]
    base, gain, core_keep = cfg
    alpha = m * (base + gain * dens) * ((1 - core_keep) + core_keep * struct)
    # 笔画边缘再碎一层，避免整条边发虚
    edge = smoothstep((0.012 * S - d) / (0.012 * S))
    alpha = alpha * (1 - 0.18 * edge * smoothstep((0.30 - fib) / 0.10))
    alpha = np.clip(alpha, 0, 1)
    # 飞墨与余墨
    sp = np.zeros((h, w), np.float32)
    rng = np.random.default_rng(seed + 12)
    count = {'min': 8, 'layer': 22, 'splash': 70}[style]
    for _ in range(count):
        cx = rng.uniform(0.01, 0.99) * w
        cy = rng.uniform(0.01, 0.99) * h
        r = max(1, int(rng.uniform(0.0008, 0.0045) * S))
        cv2.circle(sp, (int(cx), int(cy)), r, float(rng.uniform(0.25, 0.75)), -1, cv2.LINE_AA)
    sp *= (m < 0.2)
    blob = np.zeros((h, w), np.float32)
    if style == 'splash':
        for _ in range(4):
            cx = rng.uniform(0.15, 0.85) * w
            cy = rng.uniform(0.2, 0.9) * h
            ax = int(rng.uniform(0.02, 0.06) * S)
            ay = int(ax * rng.uniform(0.5, 1.1))
            cv2.ellipse(blob, (int(cx), int(cy)), (ax, ay), rng.uniform(0, 180), 0, 360,
                        float(rng.uniform(0.12, 0.28)), -1, cv2.LINE_AA)
        blob = gauss(blob, 0.004 * S) * (1 - m)
    bleed = gauss(m, 0.0018 * S) * (0.06 * fib) * (1 - m)
    alpha = np.clip(alpha + bleed, 0, 1)
    base_col = hex2rgb({'dark': '#0C1213', 'light': '#F4EEE0', 'mono': '#0B1011'}[variant])
    shade = 0.90 + 0.10 * struct
    rgb = np.clip(base_col[None, None, :] * (shade * (0.95 + 0.06 * dens))[..., None], 0, 1)
    out = rgba_layer(rgb, alpha)
    out = over(out, rgba_layer(base_col, gauss(sp, 0.0008 * S)))
    if style == 'splash':
        out = over(out, rgba_layer(base_col, blob * 0.55))
    if variant == 'mono':
        return rgba_layer(base_col, alpha)
    return out


def solid(mask, variant, seed=61, thicken=0.004, halo=False, grain_mul=1.0):
    """浓墨实笔：墨色饱和、边缘干涩带墨粒，不做飞白。"""
    S = mask.shape[0]
    h, w = mask.shape
    dx = (fbm(mask.shape, max(8, int(0.28 * S)), 3, seed) - 0.5) * 0.008 * S
    dy = (fbm(mask.shape, max(8, int(0.28 * S)), 3, seed + 1) - 0.5) * 0.008 * S
    m = warp(mask, dx, dy)
    t = 0.5 + (fbm(mask.shape, max(8, int(0.12 * S)), 3, seed + 2) - 0.5) * 0.10
    m = smoothstep((m - t) / 0.06)
    m = np.clip(dilate(m, max(1, int(thicken * S))) + m * 0.6, 0, 1)
    d = dist_inside(m)
    # 边缘毛糙：细颗粒在高频噪声处被啃掉一点，形成笔触摩擦感
    fine = fbm((h, w), max(3, int(0.004 * S)), 3, seed + 4)
    rim = smoothstep((0.006 * S - d) / (0.006 * S))
    bite = rim * smoothstep((0.42 - fine) / 0.08)
    alpha = m * (1 - 0.55 * bite)
    # 墨粒：贴边飞出的细碎颗点
    grain_n = fbm((h, w), max(2, int(0.0025 * S)), 2, seed + 5)
    grain = np.clip(dilate(m, max(1, int(0.0035 * S))) - m, 0, 1)
    grain = grain * smoothstep((0.62 - grain_n) / 0.10) * 0.75 * grain_mul
    alpha = np.maximum(alpha, grain)
    # 墨量：中心更浓，边缘略薄，仍保持饱和
    tex = ink_tex(m.shape).mean(2)
    tex = gauss(tex, 0.002 * S)
    shade = 0.93 + 0.07 * (1 - smoothstep(d / (0.05 * S))) * 0.6 + 0.05 * (tex - 0.5)
    base = hex2rgb({'dark': '#0A0F10', 'light': '#F5EEE0', 'mono': '#0A0E0F'}[variant])
    rgb = np.clip(base[None, None, :] * np.clip(shade, 0.88, 1.0)[..., None], 0, 1)
    out = rgba_layer(rgb, np.clip(alpha, 0, 1))
    if halo:
        ring = np.clip(dilate(m, max(1, int(0.0040 * S))) - m, 0, 1)
        ring = gauss(ring, 0.0012 * S) * 0.65
        out = over(rgba_layer(np.array([0.96, 0.90, 0.79], np.float32), ring), out)
    if variant == 'mono':
        return rgba_layer(base, np.clip(alpha, 0, 1))
    return out


def jagged_path(rng, x0, y0, ang, L, steps=14):
    pts = [(x0, y0)]
    st = L / steps
    for _ in range(steps):
        ang += rng.normal(0, 0.18)
        x0 += np.cos(ang) * st
        y0 += np.sin(ang) * st
        pts.append((x0, y0))
    return np.array(pts, np.float32)


def shuimo(mask, variant, mode='wet', seed=21):
    S = mask.shape[0]
    h, w = mask.shape
    amp = {'wet': 0.7, 'dry': 1.35, 'crack': 1.15}[mode]
    dx = (fbm(mask.shape, max(8, int(0.30 * S)), 3, seed) - 0.5) * 0.014 * S * amp
    dy = (fbm(mask.shape, max(8, int(0.30 * S)), 3, seed + 1) - 0.5) * 0.018 * S * amp
    m = warp(mask, dx, dy)
    # 笔压：边缘位置被低频噪声推挤，产生粗细与毛边
    t = 0.5 + (fbm(mask.shape, max(8, int(0.14 * S)), 3, seed + 6) - 0.5) * 0.26 * amp
    m = smoothstep((m - t) / 0.09)
    d = dist_inside(m)
    edge = smoothstep((0.020 * S - d) / (0.020 * S))
    fib = fibers(m, S, seed + 3)
    # 真实水墨质感层：只取高频墨粒，避免大块脏斑
    tex = ink_tex(m.shape)
    luma = tex.mean(2)
    ink = np.clip(0.5 + (luma - gauss(luma, 0.045 * S)) * 2.4, 0, 1)
    holes = smoothstep((0.40 - fib) / 0.055) * (0.22 + 0.78 * edge)
    holes = np.clip(holes * (0.55 + 0.45 * ink), 0, 1)
    cfg = {
        'wet':  (0, 0.004, 0.40, 0.06, 0.05),
        'dry':  (0.003, 0.012, 0.95, 0.80, 0.22),
        'crack': (0.002, 0.009, 0.75, 0.55, 0.12),
    }[mode]
    core_r, band_r, tex_gain, hole_amt, edge_break = cfg
    core = erode(m, int(core_r * S))
    band = np.clip(dilate(m, int(band_r * S)) - core, 0, 1)
    core_amt = {'wet': 0.97, 'dry': 0.88, 'crack': 0.93}[mode]
    alpha = core * core_amt * (1 - hole_amt * holes)
    alpha = np.maximum(alpha, band * ink * tex_gain)
    alpha = alpha * (0.94 + 0.06 * ink)
    alpha = alpha * (1 - edge_break * smoothstep((0.20 - ink) / 0.12) * edge)
    # 笔锋分叉
    split = np.zeros_like(m)
    rng = np.random.default_rng(seed + 9)
    ys, xs = np.where(m > 0.5)
    if len(xs):
        n = {'wet': 2, 'dry': 8, 'crack': 4}[mode]
        for _ in range(n):
            i = rng.integers(len(xs))
            x0, y0 = xs[i], ys[i]
            ang = rng.normal(-1.2, 0.4)
            L = rng.uniform(0.12, 0.34) * S
            x1, y1 = int(x0 + np.cos(ang) * L), int(y0 + np.sin(ang) * L)
            cv2.line(split, (x0, y0), (x1, y1), 1, max(1, int(0.0011 * S)), cv2.LINE_AA)
    alpha = alpha * (1 - (0.20 if mode == 'wet' else 0.45) * gauss(split, 0.0012 * S))
    body = alpha
    # 裂：雷劈断笔，窄缝 + 缝口聚墨
    if mode == 'crack':
        cut = np.zeros_like(m)
        for k in range(2):
            x0 = rng.uniform(0.30, 0.72) * w
            y0 = rng.uniform(-0.08, 0.12) * h
            pts = jagged_path(rng, x0, y0, np.deg2rad(rng.uniform(62, 78)), h * rng.uniform(0.72, 0.95))
            for i in range(len(pts) - 1):
                f = i / (len(pts) - 1)
                th = max(1, int((0.0020 + 0.0080 * np.sin(np.pi * f) ** 0.55) * S))
                cv2.line(cut, tuple(pts[i].astype(int)), tuple(pts[i + 1].astype(int)), 1.0, th, cv2.LINE_AA)
        cut = gauss(cut, 0.0008 * S)
        body = body * (1 - np.clip(cut, 0, 1))
    # 纸纹细颗粒（克制，只做墨面微差）
    body *= np.clip(0.97 + 0.06 * (luma - 0.5), 0.9, 1.0)
    bl = {'wet': 0.008, 'dry': 0.0045, 'crack': 0.006}[mode]
    bleed = gauss(m, bl * S) * (0.22 + 0.14 * fbm(m.shape, 34, 3, seed + 4)) * (1 - m)
    alpha = np.clip(body + bleed, 0, 1)
    base = hex2rgb({'dark': '#101819', 'light': '#F2EBDB', 'mono': '#0C1112'}[variant])
    shade = 0.86 + 0.14 * smoothstep(d / (0.08 * S))
    var = 0.95 + 0.08 * (fib - 0.5)
    rgb = np.clip(base[None, None, :] * (shade * var)[..., None], 0, 1)
    out = rgba_layer(rgb, alpha)
    # 飞墨
    sp = np.zeros((h, w), np.float32)
    rng = np.random.default_rng(seed + 12)
    count = {'wet': 10, 'dry': 46, 'crack': 28}[mode]
    for _ in range(count):
        cx = rng.uniform(0.01, 0.99) * w
        cy = rng.uniform(0.01, 0.99) * h
        r = max(1, int(rng.uniform(0.0010, 0.0050) * S))
        cv2.circle(sp, (int(cx), int(cy)), r, float(rng.uniform(0.2, 0.7)), -1, cv2.LINE_AA)
    sp *= (m < 0.15)
    out = over(out, rgba_layer(base, gauss(sp, 0.001 * S)))
    if variant == 'mono':
        return rgba_layer(base, np.clip(body, 0, 1))
    return out
