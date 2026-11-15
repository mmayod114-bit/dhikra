import json, os, urllib.request
H = {"User-Agent": "dhikra-game/1.0"}
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=90).read()
A = json.loads(get("https://api.polyhaven.com/assets?t=textures"))
want = {"sandstone": 2, "stone_tiles": 2, "marble": 2, "plaster": 2, "terracotta": 2, "brass": 1, "copper": 1, "bronze": 1, "rough_wood": 1, "cobblestone": 2, "limestone": 2, "mosaic": 2, "stone_wall": 2, "wood_planks": 1, "patterned": 1, "tiles": 2}
os.makedirs("godot_game/tex3", exist_ok=True)
used = set()
for kw, cnt in want.items():
    got = 0
    for k, v in A.items():
        if got >= cnt: break
        if k in used: continue
        txt = (k + " " + " ".join(v.get("tags", []))).lower()
        if kw not in txt: continue
        try:
            f = json.loads(get("https://api.polyhaven.com/files/" + k))
            for key, m in (("c", "Diffuse"), ("n", "nor_gl"), ("r", "Rough"), ("ao", "AO")):
                if m in f:
                    open("godot_game/tex3/%s_%s.jpg" % (k, key), "wb").write(get(f[m]["2k"]["jpg"]["url"]))
            used.add(k); got += 1
            print("OK", kw, k)
        except Exception as e:
            print("FAIL", k, e)
