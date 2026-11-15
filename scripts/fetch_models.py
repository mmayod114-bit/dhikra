import json, os, urllib.request
H = {"User-Agent": "dhikra-game/1.0"}
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=60).read()
A = json.loads(get("https://api.polyhaven.com/assets?t=models"))
want = ["crate", "barrel", "vase", "lantern", "chest", "table", "shelf", "bench", "pot", "jar", "bottle", "lamp", "candle", "chair", "stool", "cabinet", "book", "scroll", "brass", "bucket", "tool"]
ban = ["plant", "fern", "flower", "tree", "bush", "grass", "animal", "skull", "bone", "statue", "bust", "doll", "figure", "mannequin", "head", "hand", "face", "cactus", "leaf", "moss", "wine", "beer", "cross", "pumpkin", "food", "fruit", "bread"]
print("TOTAL", len(A))
sel = []
for k, v in A.items():
    txt = (k + " " + v.get("name", "") + " " + " ".join(v.get("tags", [])) + " " + " ".join(v.get("categories", []))).lower()
    if any(b in txt for b in ban): continue
    if any(w in txt for w in want): sel.append(k)
print("CAND", sel)
n = 0
for k in sel[:18]:
    try:
        f = json.loads(get("https://api.polyhaven.com/files/" + k))
        g = f["gltf"]["1k"]["gltf"]
        d = "godot_game/models/" + k
        os.makedirs(d, exist_ok=True)
        open(d + "/" + k + ".gltf", "wb").write(get(g["url"]))
        for rel, inc in g.get("include", {}).items():
            p = os.path.join(d, rel)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, "wb").write(get(inc["url"]))
        n += 1
        print("OK", k)
    except Exception as e:
        print("FAIL", k, e)
print("DONE", n)
