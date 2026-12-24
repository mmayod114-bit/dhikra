#!/usr/bin/env python3
"""Download approved assets (mirage/data/approved_assets.json) from release assets into mirage/assets/lib."""
import json, os, subprocess, zipfile
for a in json.load(open("mirage/data/approved_assets.json", encoding="utf-8")):
    tag, zname = ("assetssk", f"sk_{a['id']}.zip") if a["source"] == "sketchfab" else (a.get("release", "assetsph"), f"{a['id']}.zip")
    tag = a.get("release", tag)
    dst = f"mirage/assets/lib/{'sk' if a['source'] == 'sketchfab' else 'ph'}_{a['id']}"
    if os.path.isdir(dst):
        continue
    r = subprocess.run(["gh", "release", "download", tag, "-p", zname, "-D", "/tmp/imp", "--clobber"])
    if r.returncode:
        print("MISSING", a["id"]); continue
    with zipfile.ZipFile(f"/tmp/imp/{zname}") as z:
        z.extractall(dst)
    os.remove(f"/tmp/imp/{zname}")
    print("IMPORTED", a["category"], a["title"])

# خامة رصف الشارع (ambientCG, CC0)
if not os.path.isdir("mirage/assets/tex_street"):
    if subprocess.run(["gh", "release", "download", "mass-4", "-p", "acg_PavingStones031.zip", "-D", "/tmp/imp", "--clobber"]).returncode == 0:
        with zipfile.ZipFile("/tmp/imp/acg_PavingStones031.zip") as z:
            z.extractall("mirage/assets/tex_street", [n for n in z.namelist() if n.lower().endswith(".jpg")])

with open("mirage/data/CREDITS.txt", "w", encoding="utf-8") as c:
    for a in json.load(open("mirage/data/approved_assets.json", encoding="utf-8")):
        c.write(f"{a['title']} | {a.get('author', 'Poly Haven')} | {a['license']} | {a.get('url', 'https://polyhaven.com/a/' + a['id'])}\n")
