#!/usr/bin/env python3
"""يفك حزم Poly Haven (zip من Release) كما هي بلا أي تحويل أو حذف إلى mirage/assets/lib/<اسم>.
الاستخدام: python3 tools/pack_assets.py <مجلد_الzip>"""
import re, sys, shutil, zipfile, pathlib
SRC = pathlib.Path(sys.argv[1]); DST = pathlib.Path("mirage/assets/lib")
for z in sorted(SRC.glob("*.zip")):
    nm = re.sub(r"(\.\d+)$", "", z.stem)
    out = DST / nm; shutil.rmtree(out, ignore_errors=True); out.mkdir(parents=True)
    with zipfile.ZipFile(z) as f: f.extractall(out)
    print("فُكّت:", nm, sum(1 for p in out.rglob("*") if p.is_file()), "ملف")
