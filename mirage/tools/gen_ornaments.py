# زخارف مرسومة بالكود (زليج نجمي، جصّ منقوش، باب خشب مطعّم) تُلصق على المباني
from PIL import Image, ImageDraw, ImageFilter
import math, random
OUT = "assets/buildings/"
S = 4

def star(d, cx, cy, r, fill, line, w, n=8, k=0.54):
    pts = [(cx + (r if i % 2 == 0 else r*k) * math.cos(i*math.pi/n), cy + (r if i % 2 == 0 else r*k) * math.sin(i*math.pi/n)) for i in range(2*n)]
    d.polygon(pts, fill=fill); d.line(pts + pts[:1], fill=line, width=w, joint="curve")

def noise(im, a):
    r = random.Random(5); n = Image.effect_noise(im.size, 40).convert("RGB")
    return Image.blend(im, Image.composite(im, n, Image.new("L", im.size, 225)), a)

def done(im, name, size):
    noise(im.resize(size, Image.LANCZOS), 0.5).save(OUT + name)

# إفريز زليج (يتكرر أفقيًا)
W, H = 512*S, 128*S
im = Image.new("RGB", (W, H), (236, 224, 196)); d = ImageDraw.Draw(im)
ink = (40, 34, 30)
for i in range(5):
    cx = i*128*S
    star(d, cx, H//2, 52*S, (24, 96, 128), ink, 3*S)
    star(d, cx, H//2, 30*S, (214, 158, 52), ink, 2*S)
    star(d, cx, H//2, 14*S, (150, 52, 40), ink, 2*S, 8, 0.7)
    star(d, cx+64*S, H//2, 26*S, (150, 52, 40), ink, 2*S, 4, 0.45)
    for y in (24*S, H-24*S):
        star(d, cx+64*S, y, 15*S, (38, 128, 112), ink, 2*S)
for y in (0, H-10*S):
    d.rectangle([0, y, W, y+10*S], fill=(24, 60, 104))
    for x in range(0, W, 32*S):
        d.polygon([(x, y+5*S), (x+8*S, y), (x+16*S, y+5*S), (x+8*S, y+10*S)], fill=(214, 158, 52))
done(im, "orn_zellij.png", (512, 128))

# جصّ منقوش: تشابك أقواس ونجوم ببروز (ظل وضوء)
im = Image.new("RGB", (W, H), (222, 200, 160)); d = ImageDraw.Draw(im)
def carve(draw):
    for off, col in [(3*S, (140, 112, 76)), (-2*S, (252, 238, 206)), (0, (226, 204, 164))]:
        draw(off, col)
def motif(off, col):
    for i in range(9):
        cx = i*64*S + off; cy = H//2 + off
        d.ellipse([cx-42*S, cy-42*S, cx+42*S, cy+42*S], outline=col, width=5*S)
        d.polygon([(cx, cy-26*S), (cx+9*S, cy-9*S), (cx+26*S, cy), (cx+9*S, cy+9*S), (cx, cy+26*S), (cx-9*S, cy+9*S), (cx-26*S, cy), (cx-9*S, cy-9*S)], outline=col, width=4*S)
    for y in (8*S, H-8*S):
        d.line([0, y+off, W, y+off], fill=col, width=6*S)
        for x in range(0, W, 32*S):
            d.arc([x+off, y-10*S+off, x+32*S+off, y+10*S+off], 0 if y < H//2 else 180, 180 if y < H//2 else 360, fill=col, width=3*S)
carve(motif)
done(im, "orn_stucco.png", (512, 128))

# باب خشب مطلي مطعّم بالنحاس
W, H = 256*S, 384*S
im = Image.new("RGB", (W, H), (28, 92, 104)); d = ImageDraw.Draw(im)
for x in range(0, W, 32*S):
    d.line([x, 0, x, H], fill=(14, 48, 56), width=3*S)
d.rectangle([10*S, 10*S, W-10*S, H-10*S], outline=(196, 150, 72), width=8*S)
for cy in (96*S, 288*S):
    star(d, W//2, cy, 72*S, (40, 112, 118), (196, 150, 72), 5*S)
    star(d, W//2, cy, 30*S, (150, 58, 40), (196, 150, 72), 4*S)
for x in range(34*S, W-20*S, 38*S):
    for y in (32*S, 192*S, H-32*S):
        d.ellipse([x-7*S, y-7*S, x+7*S, y+7*S], fill=(214, 168, 84), outline=(90, 60, 24), width=2*S)
done(im, "orn_door.png", (256, 384))
