#!/usr/bin/env python3
"""يولّد خامات أزرار اللمس (معدن + زجاج + أيقونات). الاستعمال: gen_buttons.py <مجلد game-icons>"""
import sys, io, glob, os
import numpy as np, cairosvg
from PIL import Image, ImageFilter
OUT = os.path.join(os.path.dirname(__file__), "..", "mirage", "assets", "ui")
GOLD = np.array([205, 158, 82]) / 255.0
STEEL = np.array([112, 118, 122]) / 255.0

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def over(dst, rgb, a):
    a = a[..., None]
    oa = a + dst[..., 3:] * (1 - a)
    dst[..., :3] = (rgb * a + dst[..., :3] * dst[..., 3:] * (1 - a)) / np.maximum(oa, 1e-6)
    dst[..., 3:] = oa

def grid(n):
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
    return x * 1.25, y * 1.25   # نصف قطر الزر = 1، والهامش للظل

def button(size, metal, rim, teeth, accent):
    n = size * 2
    x, y = grid(n); r = np.hypot(x, y); th = np.arctan2(y, x); px = 2.5 / n
    img = np.zeros((n, n, 4))
    sr = np.hypot(x, y - 0.07)
    over(img, np.zeros(3), 0.55 * (1 - smooth(0.88, 1.2, sr)))
    L = np.array([-0.45, -0.72, 0.53]); L /= np.linalg.norm(L)
    H = L + [0, 0, 1]; H /= np.linalg.norm(H)
    rng = np.random.default_rng(7)
    grain = rng.normal(0, 1, (n // 8, n // 8))
    grain = np.array(Image.fromarray(grain.astype(np.float32), "F").resize((n, n), Image.BICUBIC))
    def metal_band(r0, r1, col, notch):
        u = (r - r0) / (r1 - r0) * 2 - 1
        slope = np.clip(u, -0.97, 0.97)
        nz = np.sqrt(1 - slope ** 2)
        nx, ny = slope * np.cos(th), slope * np.sin(th)
        if notch:
            k = np.cos(th * notch) * (np.abs(u) < 0.45) * 0.5
            nx, ny = nx - k * np.sin(th), ny + k * np.cos(th)
        ln = np.sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / ln, ny / ln, nz / ln
        dif = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
        spec = np.clip(nx * H[0] + ny * H[1] + nz * H[2], 0, 1) ** 38
        env = 0.5 + 0.5 * np.sin(ny * 4.2 + nx * 1.5)  # انعكاس سماء/أرض
        c = col * (0.2 + 0.75 * dif + 0.28 * env)[..., None] + spec[..., None] * np.array([1.0, 0.93, 0.76]) * 0.85
        c = np.clip(c + grain[..., None] * 0.018, 0, 1)
        over(img, c, smooth(r0 - px, r0 + px, r) * (1 - smooth(r1 - px, r1 + px, r)))
    over(img, np.array([0.035, 0.028, 0.022]), 1 - smooth(1 - px, 1 + px, r))
    metal_band(1 - rim, 0.985, metal, 0)
    inner = 1 - rim - 0.035
    if teeth:
        metal_band(inner - 0.075, inner, metal * 0.82, teeth)
        inner -= 0.105
    else:
        inner -= 0.01
    metal_band(inner - 0.032, inner, metal, 0)
    fr = inner - 0.032
    d = np.clip(r / fr, 0, 1)
    face = np.array([0.085, 0.145, 0.165]) * (1.25 - d ** 2)[..., None] + np.array([0.012, 0.018, 0.024])
    face += accent * (0.30 * smooth(0.55, 1.0, d) * smooth(-0.2, 0.9, y / fr))[..., None]
    face *= (1 - 0.55 * smooth(0.82, 1.0, d) * smooth(0.3, -0.8, y / fr))[..., None]
    # زخرفة نجمة ثمانية خافتة
    star = fr * (0.66 + 0.07 * np.abs(np.cos(th * 4)) ** 3)
    face += GOLD * (0.11 * np.exp(-((r - star) / 0.009) ** 2))[..., None]
    over(img, np.clip(face, 0, 1), 0.93 * (1 - smooth(fr - px, fr + px, r)))
    gl = (1 - smooth(-0.04, 0.04, np.hypot(x / 0.92, (y + 0.42 * fr) / 0.62) - fr * 0.82))
    over(img, np.ones(3), gl * 0.17 * smooth(0.12, -0.85, y / fr) * (r < fr))
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").resize((size, size), Image.LANCZOS)

def glow(size, color):
    x, y = grid(size); r = np.hypot(x, y)
    a = np.exp(-((r - 0.98) / 0.085) ** 2) + 0.35 * np.exp(-((r - 0.7) / 0.28) ** 2)
    a *= 1 - smooth(1.16, 1.25, r)
    img = np.zeros((size, size, 4)); img[..., :3] = color; img[..., 3] = np.clip(a, 0, 1)
    return Image.fromarray((img * 255).astype(np.uint8), "RGBA")

def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" fill="none" stroke="#fff" stroke-width="52" stroke-linejoin="miter">{body}</svg>'
OWN = {
    "dash": '<path d="M150 96L310 256 150 416M300 96L460 256 300 416"/><path stroke-width="34" d="M24 186h110M0 256h170M24 326h110"/>',
    "jump": '<path d="M96 240L256 90 416 240M96 370L256 220 416 370"/><path stroke-width="36" d="M110 450h292"/>',
    "ctx": '<path stroke-width="38" d="M256 46L466 256 256 466 46 256Z"/><path fill="#fff" stroke="none" d="M256 156l100 100-100 100-100-100z"/>',
    "close": '<path d="M120 120l272 272M392 120L120 392"/>',
    "more": '<g fill="#fff" stroke="none"><circle cx="106" cy="256" r="50"/><circle cx="256" cy="256" r="50"/><circle cx="406" cy="256" r="50"/></g>',
    "map": '<path stroke-width="32" d="M52 108l136-52 136 52 136-52v348l-136 52-136-52-136 52zM188 56v348M324 108v348"/>',
    "guard": '<path stroke-width="34" d="M256 40l176 66v128c0 114-72 196-176 238C152 430 80 348 80 234V106Z"/><path fill="#fff" stroke="none" d="M256 116l106 40v84c0 70-40 122-106 150z"/>',
}
GI = {"slash": "broadsword", "stealth": "plain-dagger", "grap": "grapple", "fire": "crosshair", "smoke": "smoke-bomb",
      "focus": "hourglass", "scan": "radar-sweep", "mode": "cycle", "wpn": "switch-weapon", "take": "wooden-crate",
      "use": "lorc/cog", "view": "binoculars", "sky": "sun-cloud"}

def icon(src, size=192):
    n = size
    if src.startswith("<svg"):
        png = cairosvg.svg2png(bytestring=src.encode(), output_width=n - 24, output_height=n - 24)
    else:
        s = open(src).read().replace('<path d="M0 0h512v512H0z"/>', "")
        png = cairosvg.svg2png(bytestring=s.encode(), output_width=n - 24, output_height=n - 24)
    m = Image.new("L", (n, n), 0); m.paste(Image.open(io.BytesIO(png)).convert("RGBA").getchannel("A"), (12, 12))
    a = np.array(m, float) / 255
    b = np.array(m.filter(ImageFilter.GaussianBlur(2.2)), float) / 255
    gy, gx = np.gradient(b)
    bevel = np.clip((gx + gy) * 5.5, -1, 1)
    t = np.linspace(0, 1, n)[:, None, None]
    col = np.array([1.0, 0.98, 0.91]) * (1 - t) + np.array([0.90, 0.72, 0.43]) * t
    col = np.clip(np.repeat(col, n, 1) + bevel[..., None] * 0.35, 0, 1)
    img = np.zeros((n, n, 4))
    sh = np.array(m.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(4)), float) / 255
    over(img, np.zeros(3), np.roll(sh, 5, 0) * 0.85)
    over(img, col, a)
    return Image.fromarray((img * 255).astype(np.uint8), "RGBA")

button(384, GOLD, 0.13, 36, np.array([0.1, 0.75, 0.68])).save(f"{OUT}/btn_main.png")
button(256, GOLD * 0.93, 0.13, 0, np.array([0.55, 0.38, 0.12])).save(f"{OUT}/btn_orbit.png")
button(192, STEEL, 0.14, 0, np.array([0.1, 0.4, 0.45])).save(f"{OUT}/btn_small.png")
glow(256, np.array([0.36, 0.95, 0.88])).save(f"{OUT}/glow_teal.png")
glow(256, np.array([1.0, 0.78, 0.32])).save(f"{OUT}/glow_gold.png")
for k, v in OWN.items():
    icon(svg(v)).save(f"{OUT}/ic_{k}.png")
for k, v in GI.items():
    icon(glob.glob(f"{sys.argv[1]}/{v if "/" in v else "*/" + v}.svg")[0]).save(f"{OUT}/ic_{k}.png")
print("ok", len(os.listdir(OUT)))

def panel(w=192, h=96):
    """لوحة 9-شرائح: إطار ذهبي مشطوف الزوايا وزجاج داكن"""
    k = 2; W, H = w * k, h * k
    y, x = np.mgrid[0:H, 0:W] + 0.5
    ex, ey = np.minimum(x, W - x) - 8 * k, np.minimum(y, H - y) - 8 * k
    d = np.minimum(np.minimum(ex, ey), (ex + ey - 14 * k) / 2 ** 0.5)   # المسافة إلى الحافة
    img = np.zeros((H, W, 4))
    over(img, np.zeros(3), 0.5 * smooth(-8 * k, 0, d))
    t = (y / H)[..., None]
    face = np.array([0.075, 0.125, 0.145]) * (1 - t) + np.array([0.02, 0.032, 0.042]) * t
    over(img, face, 0.9 * smooth(0, k, d))
    gold = GOLD * (1.35 - 0.8 * t)
    over(img, np.clip(gold, 0, 1), smooth(0, k, d) * (1 - smooth(2.2 * k, 3.2 * k, d)))
    over(img, GOLD, 0.35 * smooth(6 * k, 7 * k, d) * (1 - smooth(7.4 * k, 8.4 * k, d)))
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").resize((w, h), Image.LANCZOS)

panel().save(f"{OUT}/panel.png")
