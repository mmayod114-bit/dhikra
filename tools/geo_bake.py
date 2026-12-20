#!/usr/bin/env python3
"""يخبز تضاريس ومناطق وطرقًا حقيقية (SRTM/Terrarium + OpenStreetMap) إلى ملفات صغيرة للّعبة.
المخرجات في mirage/data/geo: dem.bin (int16 سم) و lu.bin (uint8) و geo.json."""
import io, json, math, os, sys, time, urllib.request, urllib.parse
import numpy as np
from PIL import Image, ImageDraw

LAT = float(os.environ.get("GEO_LAT", "32.867"))   # أبولونيا/قورينا: ساحل + جرف الجبل الأخضر
LON = float(os.environ.get("GEO_LON", "21.955"))
SCALE = float(os.environ.get("GEO_SCALE", "8"))    # متر حقيقي لكل متر في اللعبة
VS = float(os.environ.get("GEO_VS", "0.22"))        # مقياس الارتفاع الرأسي
GN = 281
SIZE = 1680.0
WL = -3.6
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mirage", "data", "geo")
os.makedirs(OUT, exist_ok=True)
UA = {"User-Agent": "mirage-geo-bake/1.0"}


def get(url, data=None, tries=4):
    for i in range(tries):
        try:
            r = urllib.request.Request(url, data=data, headers=UA)
            return urllib.request.urlopen(r, timeout=120).read()
        except Exception as ex:
            print("retry", i, url[:60], ex)
            time.sleep(4 * (i + 1))
    return None


def mpd(lat):  # متر لكل درجة (طول، عرض)
    return 111320.0 * math.cos(math.radians(lat)), 110574.0


def dem(lat, lon, half_m, z=12):
    mx, my = mpd(lat)
    la0, la1 = lat - half_m / my, lat + half_m / my
    lo0, lo1 = lon - half_m / mx, lon + half_m / mx

    def tile(la, lo):
        n = 2 ** z
        return (np.asarray(lo) + 180) / 360 * n, (1 - np.arcsinh(np.tan(np.radians(np.asarray(la)))) / np.pi) / 2 * n

    x0, y1 = (float(v) for v in tile(la0, lo0))
    x1, y0 = (float(v) for v in tile(la1, lo1))
    fx, fy = int(math.floor(x0)), int(math.floor(y0))
    big = np.zeros(((int(math.floor(y1)) - fy + 1) * 256, (int(math.floor(x1)) - fx + 1) * 256), np.float32)
    for ty in range(fy, int(math.floor(y1)) + 1):
        for tx in range(fx, int(math.floor(x1)) + 1):
            b = get(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{tx}/{ty}.png")
            if not b:
                sys.exit("DEM tile failed")
            a = np.asarray(Image.open(io.BytesIO(b)).convert("RGB"), np.float32)
            big[(ty - fy) * 256:(ty - fy) * 256 + 256, (tx - fx) * 256:(tx - fx) * 256 + 256] = \
                a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768

    def samp(la, lo):
        x, y = tile(la, lo)
        px = np.clip((x - fx) * 256, 0, big.shape[1] - 1.001)
        py = np.clip((y - fy) * 256, 0, big.shape[0] - 1.001)
        i = px.astype(int)
        j = py.astype(int)
        tx = px - i
        ty = py - j
        return (big[j, i] * (1 - tx) * (1 - ty) + big[j, i + 1] * tx * (1 - ty)
                + big[j + 1, i] * (1 - tx) * ty + big[j + 1, i + 1] * tx * ty)
    return samp


def grid(lat, lon, scale):
    mx, my = mpd(lat)
    half = SIZE * scale / 2
    ii = np.linspace(-half, half, GN)
    LO = lon + ii[None, :] / mx * np.ones((GN, 1))
    LA = lat - ii[:, None] / my * np.ones((1, GN))  # الصف 0 = شمال
    return LA, LO


# 1) مركز الحي: سهل ساحلي ارتفاعه 25-45م قرب البحر (ليتّسق مع منسوب الماء)
samp = dem(LAT, LON, SIZE * SCALE * 1.2)
best = None
for dla in np.linspace(-0.05, 0.05, 41):
    for dlo in np.linspace(-0.05, 0.05, 41):
        la, lo = LAT + dla, LON + dlo
        el = float(samp(np.array([la]), np.array([lo]))[0])
        if 2.2 / VS <= el <= 4.2 / VS:
            ee = float(samp(np.array([la + SIZE * SCALE * 0.4 / 110574.0]), np.array([lo]))[0])
            sc = abs(dla) + abs(dlo) - (1.0 if ee <= 0 else 0)
            if best is None or sc < best[0]:
                best = (sc, la, lo, el)
if best is None:
    best = (0, LAT, LON, float(samp(np.array([LAT]), np.array([LON]))[0]))
_, CLA, CLO, ce = best
print("center", CLA, CLO, "elev", ce)
samp = dem(CLA, CLO, SIZE * SCALE * 0.6)
LA, LO = grid(CLA, CLO, SCALE)
E = samp(LA, LO)
G = np.where(E > 0.5, WL + 0.3 + E * VS, np.minimum(WL + 0.3 + np.maximum(E, -140) * 0.05, WL - 0.3))
G = np.clip(G, -14, 130)
(G * 100).astype("<i2").tofile(os.path.join(OUT, "dem.bin"))
print("h range", float(G.min()), float(G.max()), "land%", float((E > 0.5).mean()))

# 2) OSM: استعمالات الأراضي + الطرق
mx, my = mpd(CLA)
half = SIZE * SCALE / 2
s, w, n, e = CLA - half / my, CLO - half / mx, CLA + half / my, CLO + half / mx
q = f"""[out:json][timeout:120];(
way["landuse"]({s},{w},{n},{e});way["natural"~"wood|scrub|grassland|sand|bare_rock|wetland|heath"]({s},{w},{n},{e});
way["highway"~"motorway|trunk|primary|secondary|tertiary|unclassified|track"]({s},{w},{n},{e}););out geom;"""
raw = None
els = None
for host in ("https://overpass-api.de/api/interpreter", "https://overpass.private.coffee/api/interpreter",
             "https://overpass.kumi.systems/api/interpreter", "https://maps.mail.ru/osm/tools/overpass/api/interpreter"):
    raw = get(host, urllib.parse.urlencode({"data": q}).encode(), tries=2)
    try:
        els = json.loads(raw).get("elements", []) if raw else None
    except Exception:
        els = None
    if els is not None:
        break
raw = els
lu = Image.new("L", (GN, GN), 0)
dr = ImageDraw.Draw(lu)
roads = []
CLS = {"farmland": 1, "orchard": 1, "vineyard": 1, "meadow": 4, "grass": 4, "grassland": 4, "forest": 2, "wood": 2,
       "residential": 3, "commercial": 3, "industrial": 3, "scrub": 5, "heath": 5, "sand": 6, "bare_rock": 7,
       "wetland": 8, "quarry": 7}


def px(lat, lon):  # الصف 0 = شمال
    return (lon - w) / (e - w) * (GN - 1), (n - lat) / (n - s) * (GN - 1)


if raw:
    for el in raw:
        g = el.get("geometry")
        t = el.get("tags", {})
        if not g:
            continue
        if "highway" in t:
            if len(roads) >= 900:
                continue
            pts = []
            for p in g[::max(1, len(g) // 40)] + [g[-1]]:
                x, y = px(p["lat"], p["lon"])
                pts.append([round(x / (GN - 1) * SIZE - SIZE / 2, 1), round(y / (GN - 1) * SIZE - SIZE / 2, 1)])
            hw = t["highway"]
            wd = 7 if hw in ("motorway", "trunk", "primary") else 5 if hw in ("secondary", "tertiary") else 3.2
            if len(pts) > 1:
                roads.append({"w": wd, "p": pts})
        else:
            c = CLS.get(t.get("landuse")) or CLS.get(t.get("natural"))
            if c and len(g) > 2:
                dr.polygon([px(p["lat"], p["lon"]) for p in g], fill=c)
else:
    print("OSM unavailable - DEM only")
if raw is None and os.path.exists(os.path.join(OUT, "geo.json")):
    print("OSM failed - keeping previous roads/landuse")
    sys.exit(0)
np.asarray(lu, np.uint8).tofile(os.path.join(OUT, "lu.bin"))
json.dump({"n": GN, "size": SIZE, "lat": CLA, "lon": CLO, "scale": SCALE, "vs": VS, "roads": roads,
           "src": "Terrarium(SRTM/GEBCO) + (c) OpenStreetMap contributors (ODbL)"},
          open(os.path.join(OUT, "geo.json"), "w"))
print("roads", len(roads), "lu classes", np.bincount(np.asarray(lu).ravel()).tolist())
