import json, os, sys, urllib.request
UA = {"User-Agent": "dhikra-game-assets/1.0"}
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=60).read()
out = "squad3d/props/ph"
DEF = os.environ.get("PH_RES", "2k")
ORDER = ["8k", "4k", "2k", "1k"]
ents = []
for l in open("tools/polyhaven_list.txt", encoding="utf-8"):
    w = l.split("#")[0].split()
    if w:
        ents.append((w[0], w[1] if len(w) > 1 else DEF))
for i, res in ents:
    d = f"{out}/{i}"
    if os.path.exists(d):
        print("skip", i); continue
    try:
        g = json.loads(get(f"https://api.polyhaven.com/files/{i}"))["gltf"]
        r = next(x for x in ORDER[ORDER.index(res):] if x in g)
        f = g[r]["gltf"]
        os.makedirs(d, exist_ok=True)
        open(f"{d}/{i}.gltf", "wb").write(get(f["url"]))
        for rel, v in f.get("include", {}).items():
            p = f"{d}/{rel}"
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, "wb").write(get(v["url"]))
        print("ok", i)
    except Exception as e:
        print("fail", i, e)
