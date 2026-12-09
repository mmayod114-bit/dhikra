#!/usr/bin/env python3
"""يستقبل خامات/نماذج (zip أو مجلدات) من mirage/assets_src، يفكّها، يتحقق من الأسماء الممنوعة
وكمال خرائط PBR، ويولّد mirage/assets/manifest.json يقرأه mirage/lib/matlib.gd.
الاستخدام: python3 tools/ingest_assets.py [--check] [--strict]"""
import json, os, re, sys, zipfile, shutil, pathlib

SRC = pathlib.Path("mirage/assets_src"); DST = pathlib.Path("mirage/assets/lib")
BANNED = re.compile(r"(animal|bird|cat|dog|horse|human|person|man|woman|skull|bone|blood|statue|figure)", re.I)
MAPS = {"albedo": r"(diff|albedo|color|basecolor)", "normal": r"(nor_gl|normalgl|normal_gl)", "rough": r"rough", "ao": r"(_ao|occlusion)", "disp": r"(disp|height)"}
IMG = (".jpg", ".jpeg", ".png", ".exr", ".hdr", ".webp")

def unzip_all():
    if not SRC.exists(): return
    for z in SRC.rglob("*.zip"):
        out = DST / z.stem
        if out.exists(): continue
        out.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(z) as f: f.extractall(out)
        print("unzipped", z.name)
    for d in [p for p in SRC.iterdir() if p.is_dir()]:
        out = DST / d.name
        if not out.exists():
            shutil.copytree(d, out); print("copied", d.name)

def build():
    man = {"materials": {}, "models": {}, "hdri": {}, "problems": []}
    dirs = sorted(p for p in DST.iterdir() if p.is_dir()) if DST.exists() else []
    for d in dirs:
        if any(BANNED.fullmatch(t) for t in re.split(r'[_\-\s]+', d.name)):
            man["problems"].append("تنبيه (ذو روح محتمل): " + d.name)
        files = [f for f in d.rglob("*") if f.is_file()]
        key = re.sub(r"_[0-9]k(-jpg|-png)?$", "", d.name, flags=re.I)
        rel = lambda f: "res://assets/lib/" + str(f.relative_to(DST)).replace(os.sep, "/")
        gl = [f for f in files if f.suffix.lower() in (".glb", ".gltf")]
        hd = [f for f in files if f.suffix.lower() in (".hdr", ".exr")]
        if len(gl) > 3 and not any(f.suffix.lower() in IMG for f in files):
            # حزمة دُفعات نماذج (batch): كل GLB نموذج مستقل مفتاحه اسم الملف
            for g in gl:
                st = re.sub(r"^aaaa_(\d+_)?", "", g.stem)
                if any(BANNED.fullmatch(t) for t in re.split(r'[_\-\s]+', st)):
                    man["problems"].append("تنبيه (ذو روح محتمل): " + g.name)
                man["models"][st] = rel(g)
            continue
        if gl:
            man["models"][key] = rel(gl[0])
            m = {}
            for k, pat in MAPS.items():
                for f in files:
                    if f.suffix.lower() in IMG and re.search(pat, f.stem, re.I):
                        m[k] = rel(f); break
            if m: man["materials"][key] = m
        elif hd and not any(re.search(MAPS["albedo"], f.stem, re.I) for f in files):
            man["hdri"][key] = rel(hd[0])
        else:
            m = {}
            for k, pat in MAPS.items():
                for f in files:
                    if f.suffix.lower() in IMG and re.search(pat, f.stem, re.I):
                        m[k] = rel(f); break
            if "normal" not in m:
                for f in files:
                    if f.suffix.lower() in IMG and re.search("normal", f.stem, re.I) and not re.search("dx", f.stem, re.I):
                        m["normal"] = rel(f); break
            miss = [k for k in ("albedo", "normal", "rough") if k not in m]
            if miss: man["problems"].append(f"{d.name}: ينقص {miss}")
            man["materials"][key] = m
    pathlib.Path("mirage/assets").mkdir(parents=True, exist_ok=True)
    pathlib.Path("mirage/assets/manifest.json").write_text(json.dumps(man, ensure_ascii=False, indent=1), encoding="utf8")
    print(f"مواد {len(man['materials'])} | نماذج {len(man['models'])} | HDRI {len(man['hdri'])} | مشاكل {len(man['problems'])}")
    for p in man["problems"]: print(" ⚠", p)
    return man

if __name__ == "__main__":
    if "--check" not in sys.argv: unzip_all()
    man = build()
    sys.exit(1 if man["problems"] and "--strict" in sys.argv else 0)
