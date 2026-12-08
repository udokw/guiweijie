"""Procedural logo renderer for the single glyph 劫 / lockup 归位·劫.
Base outlines: Noto Serif SC / Noto Sans SC (SIL OFL 1.1), re-drawn per direction.
"""
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFont

SERIF = r"C:\Windows\Fonts\NotoSerifSC-VF.ttf"
SANS = r"C:\Windows\Fonts\NotoSansSC-VF.ttf"


# ---------------------------------------------------------------- utilities
def hex2rgb(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def smoothstep(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def fbm(shape, scale, octaves=4, seed=0, persistence=0.55):
    rng = np.random.default_rng(seed)
    h, w = shape
    out = np.zeros(shape, np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        s = max(2, int(scale / (2 ** o)))
        small = rng.random((max(2, h // s), max(2, w // s))).astype(np.float32)
        n = cv2.resize(small, (w, h), interpolation=cv2.INTER_CUBIC)
        out += n * amp
        total += amp
        amp *= persistence
    out /= total
    out -= out.min()
    out /= (out.max() + 1e-6)
    return out


def streak_noise(shape, axis_scale=10, seed=0, octaves=3):
    """Elongated noise: axis_scale 1 => isotropic-ish, large => streaky."""
    h, w = shape
    rng = np.random.default_rng(seed)
    out = np.zeros(shape, np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        k = 2 ** o
        sh = max(3, h // (axis_scale * k))
        sw = max(3, w // (axis_scale * k))
        small = rng.random((sh, sw)).astype(np.float32)
        n = cv2.resize(small, (w, h), interpolation=cv2.INTER_CUBIC)
        out += n * amp
        tot += amp
        amp *= 0.6
    out /= tot
    out -= out.min()
    out /= (out.max() + 1e-6)
    return out


def gauss(a, sigma):
    if sigma <= 0:
        return a
    return cv2.GaussianBlur(a, (0, 0), sigma)


def dilate(m, r):
    if r <= 0:
        return m
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
    return cv2.dilate(m, k)


def erode(m, r):
    if r <= 0:
        return m
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
    return cv2.erode(m, k)


def close(m, r):
    if r <= 0:
        return m
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
    return cv2.morphologyEx(m, cv2.MORPH_CLOSE, k)


def dist_inside(m):
    return cv2.distanceTransform((np.clip(m, 0, 1) * 255).astype(np.uint8), cv2.DIST_L2, 5).astype(np.float32)


def warp(m, dx, dy):
    h, w = m.shape
    xx, yy = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32))
    return cv2.remap(m, xx + dx, yy + dy, interpolation=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=0)


def rgba_layer(rgb, alpha):
    h, w = alpha.shape
    out = np.zeros((h, w, 4), np.float32)
    if np.ndim(rgb) == 1:
        out[..., :3] = rgb
    else:
        out[..., :3] = rgb
    out[..., 3] = np.clip(alpha, 0, 1)
    return out


def over(dst, src):
    sa = src[..., 3:4]
    da = dst[..., 3:4]
    out_a = sa + da * (1 - sa)
    rgb = (src[..., :3] * sa + dst[..., :3] * da * (1 - sa)) / np.maximum(out_a, 1e-6)
    out = dst.copy()
    out[..., :3] = rgb
    out[..., 3] = out_a[..., 0]
    return out


def fit_mask(mask, target_h, target_w=None):
    h, w = mask.shape
    s = target_h / h
    nw = int(round(w * s)) if target_w is None else target_w
    nh = int(round(h * s))
    return cv2.resize(mask, (nw, nh), interpolation=cv2.INTER_CUBIC), s


def render_text_mask(text, path, wght, px, tracking=0, align='left'):
    """Render text into a tight float mask."""
    f = ImageFont.truetype(path, px)
    try:
        f.set_variation_by_axes([wght])
    except Exception:
        pass
    probe = Image.new("L", (10, 10), 0)
    d = ImageDraw.Draw(probe)
    boxes = [d.textbbox((0, 0), ch, font=f) for ch in text]
    widths = [b[2] - b[0] for b in boxes]
    total = sum(widths) + tracking * (len(text) - 1)
    pad = int(px * 0.4)
    W = int(total) + pad * 2
    H = int(px * 2.2)
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    x = pad
    for ch, b, wd in zip(text, boxes, widths):
        d.text((x - b[0], H / 2 - (b[1] + b[3]) / 2), ch, font=f, fill=255)
        x += wd + tracking
    a = np.array(img, np.float32) / 255.0
    ys, xs = np.where(a > 0.06)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def place(canvas, layer, x, y):
    ch, cw = canvas.shape[:2]
    lh, lw = layer.shape[:2]
    sx0, sy0 = max(0, -x), max(0, -y)
    dx0, dy0 = max(0, x), max(0, y)
    w = min(lw - sx0, cw - dx0)
    h = min(lh - sy0, ch - dy0)
    if w <= 0 or h <= 0:
        return canvas
    region = canvas[dy0:dy0 + h, dx0:dx0 + w]
    canvas[dy0:dy0 + h, dx0:dx0 + w] = over(region, layer[sy0:sy0 + h, sx0:sx0 + w])
    return canvas


def add_grain(rgb, amount=0.012, seed=3):
    rng = np.random.default_rng(seed)
    n = rng.normal(0, amount, rgb.shape[:2]).astype(np.float32)
    return np.clip(rgb + n[..., None], 0, 1)


def vignette(shape, strength=0.35, power=1.6):
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = w / 2, h / 2
    r = np.sqrt(((xx - cx) / (w / 2)) ** 2 + ((yy - cy) / (h / 2)) ** 2) / 1.414
    v = 1 - strength * np.clip(r, 0, 1) ** power
    return v.astype(np.float32)


def meander_pattern(shape, cell, lw, seed=7):
    """Square-spiral 雷纹 tile, returns float mask."""
    h, w = shape
    tile = np.zeros((cell, cell), np.uint8)
    def spiral(n, margin):
        pts = []
        x0, y0 = margin, margin
        x1, y1 = cell - margin, cell - margin
        while x1 - x0 > cell * 0.06 and y1 - y0 > cell * 0.06:
            pts += [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
            x0 += margin * 0.55; y0 += margin * 0.55
            x1 -= margin * 0.55; y1 -= margin * 0.55
        return np.array(pts, np.int32)
    pts = spiral(3, cell * 0.10)
    cv2.polylines(tile, [pts.reshape(-1, 1, 2)], False, 255, max(1, int(lw)), lineType=cv2.LINE_AA)
    reps_y = int(np.ceil(h / cell)) + 1
    reps_x = int(np.ceil(w / cell)) + 1
    big = np.tile(tile, (reps_y, reps_x))[:h, :w].astype(np.float32) / 255.0
    return big


# ---------------------------------------------------------------- base glyph
def glyph_mask(wght=780, px=1500, stretch_x=1.0, stretch_y=1.0, square=0, thicken=0, path=SERIF):
    m = render_text_mask("劫", path, wght, px)
    if stretch_x != 1.0 or stretch_y != 1.0:
        m = cv2.resize(m, (int(m.shape[1] * stretch_x), int(m.shape[0] * stretch_y)), interpolation=cv2.INTER_CUBIC)
    if thicken:
        m = np.clip(dilate(m, thicken) + m, 0, 1)
    if square:
        m = close(m, square)
    return m


def text_mask(text, weight=420, px=520, tracking=0, sans=False):
    return render_text_mask(text, SANS if sans else SERIF, weight, px, tracking)
