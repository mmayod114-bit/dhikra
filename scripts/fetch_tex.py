import json, os, io, zipfile, urllib.request, urllib.parse
from PIL import Image
H = {"User-Agent": "dhikra-game/1.0"}
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=90).read()
# name -> search query (ambientCG, CC0)
Q = {"wallA": "sandstone", "wallB": "plaster", "wallC": "limestone", "floorA": "paving stones", "floorB": "tiles", "floorC": "marble", "woodA": "planks", "metalA": "copper"}
os.makedirs("godot_game/tex2", exist_ok=True)
for name, q in Q.items():
    try:
        j = json.loads(get("https://ambientcg.com/api/v2/full_json?type=Material&sort=Popular&limit=6&include=downloadData&q=" + urllib.parse.quote(q)))
        for a in j.get("foundAssets", []):
            aid = a["assetId"]
            dl = a["downloadFolders"]["default"]["downloadFiletypeCategories"]["zip"]["downloads"]
            want = "2K-JPG" if name in ("wallA", "wallC", "floorB", "floorC") else "1K-JPG"
            cand = [d for d in dl if d["attribute"] == want] or [d for d in dl if d["attribute"] == "1K-JPG"]
            url = cand[0]["fullDownloadPath"]
            z = zipfile.ZipFile(io.BytesIO(get(url)))
            got = {}
            for n in z.namelist():
                ln = n.lower()
                for suf, key in (("_color.jpg", "c"), ("_normalgl.jpg", "n"), ("_roughness.jpg", "r"), ("_ambientocclusion.jpg", "ao"), ("_displacement.jpg", "h")):
                    if ln.endswith(suf): got[key] = n
            if "c" not in got or "n" not in got: continue
            for key, n in got.items():
                im = Image.open(io.BytesIO(z.read(n))).convert("RGB")
                im.save("godot_game/tex2/%s_%s.jpg" % (name, key), quality=88)
            print("OK", name, aid, sorted(got))
            break
    except Exception as e:
        print("FAIL", name, e)
