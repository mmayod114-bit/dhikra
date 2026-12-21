#!/usr/bin/env python3
"""Find Poly Haven models for caves/tunnels/arches/rock formations; zip each (gltf+bin+textures) to out/<id>.zip and print a report."""
import json, os, re, sys, urllib.request, zipfile, io
KW = re.compile(r"cave|tunnel|arch|grotto|mine|cliff|canyon|rock_formation|stalag|crypt|cellar|sewer|pipe|culvert|bunker|ruin|ravine|overhang|boulder|mountain", re.I)
OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
os.makedirs(OUT, exist_ok=True)
H = {"User-Agent": "mirage-bake"}
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=60).read()
A = json.loads(get("https://api.polyhaven.com/assets?t=models"))
hits = {k: v for k, v in A.items() if KW.search(k) or KW.search(" ".join(v.get("tags", []) + v.get("categories", [])))}
print("MODELS_TOTAL", len(A), "HITS", len(hits))
ok = []
for k, v in sorted(hits.items()):
    try:
        f = json.loads(get(f"https://api.polyhaven.com/files/{k}"))
        g = f["gltf"].get("2k") or f["gltf"].get("1k") or f["gltf"][sorted(f["gltf"])[0]]
        g = g["gltf"]
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
            z.writestr(f"{k}.gltf", get(g["url"]))
            for rel, inc in g.get("include", {}).items():
                z.writestr(rel, get(inc["url"]))
        open(f"{OUT}/{k}.zip", "wb").write(buf.getvalue())
        ok.append(k)
        print("OK", k, len(buf.getvalue()) // 1024, "KB", v.get("tags", [])[:5])
    except Exception as e:
        print("FAIL", k, e)
json.dump(ok, open(f"{OUT}/list.json", "w"))
