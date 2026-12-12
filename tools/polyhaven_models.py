import json, os, sys, urllib.request, zipfile, shutil
H = {"User-Agent": "dhikra-assets/1.0"}
def get(u):
    return json.load(urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=60))
KEEP = ("tree", "plant", "rock", "vegetation", "stone", "ruin", "building", "house", "door", "window", "barrel", "crate", "cart", "market", "lamp", "wall", "arch", "column", "pot", "vase", "bench", "fence", "well", "bush", "shrub", "grass", "flower", "palm", "cactus", "sand", "desert")
BAN = ("animal", "bird", "fish", "human", "person", "dog", "cat", "horse", "bone", "skull", "statue", "figure", "mannequin", "doll", "toy", "music", "instrument", "guitar", "piano", "wine", "beer", "bottle", "alcohol", "cigar", "weapon", "gun", "sword")
allm = get("https://api.polyhaven.com/assets?t=models")
out = "/tmp/ph"; os.makedirs(out, exist_ok=True)
sel = []
for k, v in allm.items():
    txt = " ".join([k] + v.get("categories", []) + v.get("tags", [])).lower()
    if any(b in txt for b in BAN): continue
    if any(w in txt for w in KEEP): sel.append(k)
print("selected", len(sel), file=sys.stderr)
cap = int(sys.argv[1]) if len(sys.argv) > 1 else 120
skip = int(sys.argv[2]) if len(sys.argv) > 2 else 0
def dl(u, fp):
    os.makedirs(os.path.dirname(fp), exist_ok=True)
    open(fp, "wb").write(urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=120).read())
for k in sel[skip:skip + cap]:
    try:
        f = get(f"https://api.polyhaven.com/files/{k}")["gltf"]
        res = "4k" if "4k" in f else sorted(f)[-1]
        g = f[res]["gltf"]
        d = f"{out}/{k}"
        dl(g["url"], f"{d}/{k}.gltf")
        for rel, inc in g.get("include", {}).items(): dl(inc["url"], os.path.join(d, rel))
        with zipfile.ZipFile(f"{out}/{k}.zip", "w", zipfile.ZIP_DEFLATED) as z:
            for r, _, fs in os.walk(d):
                for fn in fs: z.write(os.path.join(r, fn), os.path.relpath(os.path.join(r, fn), d))
        shutil.rmtree(d)
        print("ok", k, res)
    except Exception as e:
        print("fail", k, e, file=sys.stderr)
