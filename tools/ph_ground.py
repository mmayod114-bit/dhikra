#!/usr/bin/env python3
"""ينزّل خامات أرض Poly Haven (ألبيدو/نورمال/خشونة) مباشرة من واجهة PH إلى mirage/assets/lib/phg_<role>/.
يختار تلقائيًا من القائمة الفعلية حسب الأدوار: عشب، عشب جاف، صخر، صخر متشقق، رمل، طين، حصى."""
import io, json, os, sys, urllib.request
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mirage", "assets", "lib")
RES = os.environ.get("PHG_RES", "2k")
UA = {"User-Agent": "mirage-phg/1.0"}
def jget(u):
    return json.loads(urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=60).read())
def raw(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=180).read()
allt = jget("https://api.polyhaven.com/assets?t=textures")
def score(i, kw_id, kw_tag=()):
    meta = allt[i]; tags = " ".join(meta.get("tags", []) + meta.get("categories", []))
    s = 0
    for k, w in kw_id.items():
        if k in i: s += w
    for k in kw_tag:
        if k in tags: s += 1
    return s
ROLES = {
    "forest": ({"leaves": 6, "forest": 5, "forrest": 5, "snow": -9, "brick": -9}, ("ground", "forest")),
    "grass_a": ({"grass": 5, "aerial": 1, "leaf": -3, "snow": -9, "path": -1}, ("grass", "ground")),
    "grass_b": ({"dry": 4, "grass": 3, "arid": 3, "field": 2, "snow": -9}, ("grass", "dry")),
    "rock_a": ({"rock_": 4, "rocky": 3, "cliff": 3, "boulder": 2, "wall": 1, "snow": -9, "brick": -9}, ("rock", "outdoor")),
    "rock_b": ({"cracked": 4, "sandstone": 4, "rock": 2, "cliff": 2, "layered": 3, "brick": -9, "snow": -9}, ("rock",)),
    "sand": ({"sand": 5, "coast": 3, "desert": 3, "beach": 3, "rock": -1, "snow": -9}, ("sand",)),
    "mud": ({"mud": 5, "soil": 4, "dirt": 4, "ground": 2, "brown": 1, "leaves": -2, "snow": -9, "brick": -9}, ("mud", "soil", "dirt")),
    "gravel": ({"gravel": 5, "pebbles": 4, "stones": 3, "riverbed": 3, "snow": -9, "brick": -9}, ("gravel", "stones")),
}
used = set(); ok = 0
for role, (kw, tags) in ROLES.items():
    cand = sorted(allt, key=lambda i: (-score(i, kw, tags), i))
    cand = [i for i in cand if i not in used and score(i, kw, tags) > 0][:4]
    for tid in cand:
        try:
            f = jget(f"https://api.polyhaven.com/files/{tid}")
            def pick(key, exts):
                d = f.get(key, {}).get(RES) or f.get(key, {}).get("1k") or {}
                for e in exts:
                    if e in d: return e, d[e]["url"]
                return None, None
            out = os.path.join(ROOT, "phg_" + role); os.makedirs(out, exist_ok=True)
            e, u = pick("Diffuse", ["jpg", "png"])
            if not u: continue
            open(os.path.join(out, "albedo." + e), "wb").write(raw(u))
            e, u = pick("nor_gl", ["png", "jpg"])
            if u: open(os.path.join(out, "normal." + e), "wb").write(raw(u))
            e, u = pick("Rough", ["jpg", "png"])
            if u: open(os.path.join(out, "rough." + e), "wb").write(raw(u))
            open(os.path.join(out, "source.txt"), "w").write(tid)
            used.add(tid); ok += 1; print("phg", role, "<-", tid); break
        except Exception as ex:
            print("fail", tid, ex)
print("phg roles", ok, "/", len(ROLES))
