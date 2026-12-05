import json, os, sys, urllib.request
UA = {"User-Agent": "dhikra-game-assets/1.0"}
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=60).read()
out = "squad3d/props/ph"
res = os.environ.get("PH_RES", "1k")
ids = [l.split("#")[0].strip() for l in open("tools/polyhaven_list.txt", encoding="utf-8")]
ids = [i for i in ids if i]
for i in ids:
    d = f"{out}/{i}"
    if os.path.exists(d):
        print("skip", i); continue
    try:
        f = json.loads(get(f"https://api.polyhaven.com/files/{i}"))["gltf"][res]["gltf"]
        os.makedirs(d, exist_ok=True)
        open(f"{d}/{i}.gltf", "wb").write(get(f["url"]))
        for rel, v in f.get("include", {}).items():
            p = f"{d}/{rel}"
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, "wb").write(get(v["url"]))
        print("ok", i)
    except Exception as e:
        print("fail", i, e)
