#!/usr/bin/env python3
"""ينزّل إضافات GitHub إلى mirage/addons (للمحرك Redot 4.5). يُستدعى من prep.sh ومن اختبار الإضافات.
الاستخدام: install_addons.py [--probe]  (probe: يطبع ملفات الإصدار فقط)"""
import json, os, re, shutil, subprocess, sys, tempfile, zipfile, tarfile

ADDONS = [
    # (اسم, مستودع, نمط اسم الملف المفضّل, فئات للتحقق)
    ("terrain_3d", "TokisanGames/Terrain3D", r"(?i)terrain3d.*\.zip$", ["Terrain3D"]),
    ("godot_voxel", "Zylann/godot_voxel", r"(?i)(extension|gdextension).*\.zip$|godot_voxel.*\.zip$", ["VoxelTerrain"]),
    ("effekseer", "effekseer/EffekseerForGodot4", r"(?i)\.zip$", ["EffekseerEmitter3D"]),
    ("limboai", "limbonaut/limboai", r"(?i)limboai.*gdextension.*\.zip$|limboai.*\.zip$", ["BTPlayer"]),
    ("scatter", "HungryProton/scatter", r"(?i)\.zip$", []),
    ("phantom_camera", "ramokz/phantom-camera", r"(?i)\.zip$", []),
]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mirage")

def gh(*a):
    return subprocess.run(["gh", "api", *a], capture_output=True, text=True)

def main():
    probe = "--probe" in sys.argv
    for name, repo, pat, _ in ADDONS:
        r = gh(f"repos/{repo}/releases?per_page=6")
        try:
            rels = json.loads(r.stdout)
        except Exception:
            print("[addons]", name, "تعذّر جلب الإصدارات", r.stderr[:120]); continue
        rel = next((x for x in rels if not x.get("prerelease") and x.get("assets")), None) or (rels[0] if rels else None)
        if not rel:
            print("[addons]", name, "لا إصدار"); continue
        assets = rel.get("assets", [])
        print(f"[addons] {name} {rel['tag_name']}: " + ", ".join(f"{a['name']}({a['size']//1000000}MB)" for a in assets)[:600])
        if probe:
            continue
        cand = [a for a in assets if re.search(pat, a["name"]) and a["size"] < 400_000_000]
        if not cand:
            # لا أصول جاهزة: نأخذ شيفرة المصدر (إضافات GDScript فقط)
            url = rel.get("zipball_url")
            cand = [{"name": name + "_src.zip", "url": url}]
        a = cand[0]
        tmp = tempfile.mkdtemp()
        zp = os.path.join(tmp, "a.zip")
        with open(zp, "wb") as f:
            res = subprocess.run(["gh", "api", "-H", "Accept: application/octet-stream", a["url"]], stdout=f)
        try:
            with zipfile.ZipFile(zp) as z:
                z.extractall(os.path.join(tmp, "x"))
        except Exception as e:
            print("[addons]", name, "فشل فك الأرشيف", e); continue
        dest = os.path.join(ROOT, "addons")
        os.makedirs(dest, exist_ok=True)
        n = 0
        for dp, dn, fn in os.walk(os.path.join(tmp, "x")):
            if os.path.basename(dp) == "addons":
                for d in os.listdir(dp):
                    shutil.rmtree(os.path.join(dest, d), ignore_errors=True)
                    shutil.copytree(os.path.join(dp, d), os.path.join(dest, d)); n += 1
                break
        print(f"[addons] {name}: ثُبّتت {n} إضافة من {a['name']}")
        shutil.rmtree(tmp, ignore_errors=True)

if __name__ == "__main__":
    main()
