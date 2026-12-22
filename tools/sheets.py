#!/usr/bin/env python3
"""Contact sheets (numbered thumbnails) of every fetched model, for visual rule review. Output: sheets/*.jpg + index.json"""
import io, json, os, subprocess, time, urllib.request, urllib.parse
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw

REPO = os.environ["GITHUB_REPOSITORY"]
def gh(*a): return subprocess.run(["gh", *a], capture_output=True, text=True).stdout
def get(u, tries=4):
    for i in range(tries):
        try:
            return urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "mirage-bake"}), timeout=40).read()
        except Exception:
            time.sleep(3 * (i + 1) ** 2)
    return None

os.makedirs("cats", exist_ok=True); os.makedirs("sheets", exist_ok=True)
rows = {}
for tag in gh("api", "--paginate", f"repos/{REPO}/releases", "--jq", ".[].tag_name").split():
    if not (tag.startswith("mass-") or tag == "assetssk"): continue
    d = f"cats/{tag}"
    subprocess.run(["gh", "release", "download", tag, "-p", "catalog*.json", "-D", d, "--clobber"], capture_output=True)
    for f in os.listdir(d) if os.path.isdir(d) else []:
        for r in json.load(open(f"{d}/{f}", encoding="utf-8")):
            if r.get("category") != "textures": rows[r["id"]] = r
items = sorted(rows.values(), key=lambda r: (r["source"], r.get("category", ""), r["id"]))

def thumb(r):
    if r["source"] == "polyhaven":
        b = get(f"https://cdn.polyhaven.com/asset_img/thumbs/{r['id']}.png?height=160")
    else:
        m = get("https://sketchfab.com/oembed?url=" + urllib.parse.quote(f"https://sketchfab.com/models/{r['id']}", safe=""))
        b = get(json.loads(m)["thumbnail_url"]) if m else None
    try:
        im = Image.open(io.BytesIO(b)).convert("RGB"); im.thumbnail((192, 144)); return im
    except Exception:
        return None

with ThreadPoolExecutor(4) as ex:
    thumbs = list(ex.map(thumb, items))
COLS, ROWS, W, H = 8, 10, 192, 144
N = COLS * ROWS
for s in range(0, len(items), N):
    sheet = Image.new("RGB", (COLS * W, ROWS * H), "white")
    dr = ImageDraw.Draw(sheet)
    for k, im in enumerate(thumbs[s:s + N]):
        x, y = (k % COLS) * W, (k // COLS) * H
        if im: sheet.paste(im, (x + (W - im.width) // 2, y))
        dr.rectangle([x, y, x + 34, y + 13], fill="black"); dr.text((x + 3, y + 1), str(s + k), fill="yellow")
    sheet.save(f"sheets/s{s // N:02d}.jpg", quality=80)
json.dump([[r["id"], r["title"], r["source"]] for r in items], open("sheets/index.json", "w"), ensure_ascii=False)
print("ITEMS", len(items), "MISSING_THUMB", sum(t is None for t in thumbs))
