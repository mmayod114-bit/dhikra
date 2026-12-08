#!/usr/bin/env python3
"""يحوّل حزم Poly Haven (zip من Release) إلى مواد للعبة: يفك، يحذف الممنوع (نباتات/كائنات حية)،
يخفّض الخرائط إلى 2048 jpg، ويضعها في mirage/assets/lib/<اسم>. بعدها يُشغَّل ingest_assets.py.
الاستخدام: python3 tools/pack_assets.py <مجلد_الzip>"""
import os, re, sys, shutil, zipfile, pathlib
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
SRC = pathlib.Path(sys.argv[1]); DST = pathlib.Path("mirage/assets/lib"); MAXR = 2048
BAN = re.compile(r"(moss|weed|plant|grass|leaf|tree|bush|flower|fern|bark)", re.I)
KEEP = re.compile(r"(diff|albedo|color|nor_gl|normal_gl|rough|_ao|arm)", re.I)
SKIP = re.compile(r"(nor_dx|disp|height|spec|metal_)", re.I)
rep = []
for z in sorted(SRC.glob("*.zip")):
    nm = re.sub(r"_[0-9]k(\.\d+)?$", "", z.stem)
    if BAN.search(nm):
        rep.append(f"تخطّي (حيّ/نبات): {nm}"); continue
    tmp = pathlib.Path("/tmp/pk") / nm; shutil.rmtree(tmp, ignore_errors=True); tmp.mkdir(parents=True)
    with zipfile.ZipFile(z) as f: f.extractall(tmp)
    out = DST / nm; shutil.rmtree(out, ignore_errors=True); out.mkdir(parents=True)
    is_model = any(p.suffix.lower() in (".gltf", ".glb") for p in tmp.rglob("*"))
    n = 0
    for p in tmp.rglob("*"):
        if not p.is_file(): continue
        sfx = p.suffix.lower()
        rel = p.relative_to(tmp)
        if sfx in (".jpg", ".jpeg", ".png"):
            if not is_model and (SKIP.search(p.name) or not KEEP.search(p.name)): continue
            im = Image.open(p)
            if max(im.size) > MAXR: im.thumbnail((MAXR, MAXR), Image.LANCZOS)
            if is_model:
                d = out / rel; d.parent.mkdir(parents=True, exist_ok=True)
                im.save(d, quality=90) if sfx != ".png" else im.save(d)
            else:
                nm2 = re.sub(r"_[0-9]k", "", p.stem) + ".jpg"
                im.convert("RGB").save(out / nm2, quality=90)
            n += 1
        elif is_model and sfx in (".gltf", ".glb", ".bin"):
            d = out / rel; d.parent.mkdir(parents=True, exist_ok=True); shutil.copy(p, d)
    rep.append(f"{'نموذج' if is_model else 'مادة'}: {nm} ({n} ملف)")
print("\n".join(rep))
