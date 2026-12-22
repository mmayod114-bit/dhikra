#!/usr/bin/env python3
"""Search Sketchfab (CC0, downloadable, light) for caves/tunnels/rocks; download glTF zips to out/ and write out/list.json.
Token is read from env SKETCHFAB_TOKEN and never printed."""
import json, os, sys, time, urllib.request, urllib.parse, urllib.error
OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
PER = int(sys.argv[2]) if len(sys.argv) > 2 else 3
os.makedirs(OUT, exist_ok=True)
TOK = os.environ.get("SKETCHFAB_TOKEN", "")
Q = ["cave", "cave entrance", "tunnel", "mine tunnel", "rock arch", "cliff rock face", "canyon", "catacomb", "underground cellar", "stone ruins", "rock formation", "boulder"]
BAN = ("skull", "human", "character", "animal", "dragon", "person", "girl", "man ", "woman", "zombie", "monster", "creature", "bone", "statue", "figure", "buddha", "guardian", "sculpture", "bust", "deity", "idol", "skeleton", "vessel", "meteorite", "fossil", "point cloud")

def get(url, auth=False):
    h = {"User-Agent": "mirage-bake"}
    if auth: h["Authorization"] = "Token " + TOK
    return urllib.request.urlopen(urllib.request.Request(url, headers=h), timeout=90)

picked, seen = [], set()
for q, lic in [(q, l) for q in Q for l in ("by", "cc0")]:
    p = urllib.parse.urlencode({"type": "models", "q": q, "downloadable": "true", "license": lic, "sort_by": "-likeCount",
                                "archives_max_face_count": 120000, "archives_flag": "gltf", "count": 40})
    try:
        r = json.load(get("https://api.sketchfab.com/v3/search?" + p))
    except Exception as e:
        print("SEARCH_FAIL", q, e); continue
    n = 0
    for m in r.get("results", []):
        nm = m["name"].lower()
        if m["uid"] in seen or any(b in nm for b in BAN) or m.get("isAgeRestricted"):
            continue
        seen.add(m["uid"]); picked.append((q, m)); n += 1
        if n >= PER: break
print("CANDIDATES", len(picked), "TOKEN_PRESENT", bool(TOK))
ok = []
for q, m in picked:
    uid = m["uid"]
    row = {"id": uid, "title": m["name"], "category": q, "license": (m.get("license") or {}).get("label", lic.upper()),
           "author": m.get("user", {}).get("displayName", ""), "faces": m.get("faceCount"), "url": m.get("viewerUrl")}
    if not TOK:
        print("LIST", q, "|", m["name"], m.get("faceCount"), row["author"]); continue
    try:
        d = json.load(get(f"https://api.sketchfab.com/v3/models/{uid}/download", auth=True))
        z = d["gltf"]["url"]; size = d["gltf"].get("size", 0)
        if size > 60_000_000:
            print("SKIP_BIG", m["name"], size // 1_000_000, "MB"); continue
        data = get(z).read()
        open(f"{OUT}/sk_{uid}.zip", "wb").write(data)
        row["sizeMB"] = round(len(data) / 1e6, 1); row["formats"] = ["glTF"]
        ok.append(row); print("OK", q, "|", m["name"], row["sizeMB"], "MB", row["author"])
        time.sleep(2)
    except urllib.error.HTTPError as e:
        print("FAIL", m["name"], e.code)
    except Exception as e:
        print("FAIL", m["name"], str(e)[:80])
json.dump(ok, open(f"{OUT}/list.json", "w"), ensure_ascii=False)
print("DOWNLOADED", len(ok))
