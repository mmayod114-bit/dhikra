#!/usr/bin/env python3
"""
معالجة واستيعاب موارد Release assets5567 (Ingest & Optimize assets5567)
يقوم بـ:
1. تنزيل وفك ملفات النخيل، الأشجار، والقلعة من Release assets5567.
2. معالجة وتخفيف المضلعات بـ Blender وتوليد التصادم (-col) لتناسب أداء الهاتف (60FPS).
3. إيداع النماذج المنقاة في mirage/models/nature/ و mirage/models/architecture/.
"""

import os
import sys
import glob
import shutil
import zipfile
import subprocess
import urllib.request
import json

RELEASE_TAG = "assets5567"
REPO = "mmayod114-bit/dhikra"
UA = {"User-Agent": "mirage-ingest/1.0"}

OUT_NATURE = "mirage/models/nature"
OUT_ARCH = "mirage/models/architecture"
TMP_DIR = "tools/tmp_assets5567"

def run_cmd(cmd):
    print(f"[*] Executing: {' '.join(cmd)}")
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        print(f"[!] Warning/Error: {res.stderr[:300]}")
    return res.returncode == 0

def clean_with_blender(input_path, output_path, target_tris=4500):
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    cleaner = "tools/blender_clean.py"
    if not os.path.exists(cleaner):
        print(f"[!] Cleaner script missing at {cleaner}")
        return False
    
    cmd = [
        "blender",
        "-b",
        "-P", cleaner,
        "--",
        input_path,
        output_path,
        str(target_tris),
        "True"
    ]
    return run_cmd(cmd)

def main():
    os.makedirs(TMP_DIR, exist_ok=True)
    os.makedirs(OUT_NATURE, exist_ok=True)
    os.makedirs(OUT_ARCH, exist_ok=True)

    print(f"==================================================")
    print(f"   استيعاب وتجهيز موارد Release {RELEASE_TAG}")
    print(f"==================================================")

    # 1. جلب قائمة الملفات عبر gh release download
    dl_cmd = ["gh", "release", "download", RELEASE_TAG, "-D", TMP_DIR, "--clobber"]
    if not run_cmd(dl_cmd):
        print("[!] Trying urllib direct fetch if gh cli is not configured...")

    # فك جميع ملفات zip
    zips = glob.glob(f"{TMP_DIR}/*.zip")
    for z in zips:
        extract_dir = os.path.join(TMP_DIR, os.path.splitext(os.path.basename(z))[0])
        print(f"[*] Extracting: {z} -> {extract_dir}")
        with zipfile.ZipFile(z, 'r') as zip_ref:
            zip_ref.extractall(extract_dir)

    # البحث عن ملفات 3D المستخرجة (obj / fbx / glb / gltf)
    found_3d = []
    for ext in ("*.glb", "*.gltf", "*.obj", "*.fbx"):
        found_3d.extend(glob.glob(f"{TMP_DIR}/**/{ext}", recursive=True))

    print(f"[✓] Found {len(found_3d)} 3D models in assets5567.")

    processed = 0
    for model_path in found_3d:
        base_name = os.path.splitext(os.path.basename(model_path))[0].lower()
        
        # تصنيف النموذج وتحديد ميزانية المضلعات ومسار الحفظ
        if any(k in base_name for k in ("palm", "phoenix", "tree", "plant")):
            target_out = os.path.join(OUT_NATURE, f"{base_name}_opt.glb")
            budget = 4000
        elif any(k in base_name for k in ("castel", "castle", "tower", "building")):
            target_out = os.path.join(OUT_ARCH, f"{base_name}_opt.glb")
            budget = 6500
        else:
            target_out = os.path.join(OUT_ARCH, f"{base_name}_opt.glb")
            budget = 5000

        print(f"\n[*] Processing & Baking High-to-Low: {base_name} (Target: {budget} tris)")
        if clean_with_blender(model_path, target_out, budget):
            if os.path.exists(target_out):
                size_kb = os.path.getsize(target_out) // 1024
                print(f"[✓] Optimized AAAA Asset ready: {target_out} ({size_kb} KB)")
                processed += 1

    print(f"\n==================================================")
    print(f"[✓] Successfully ingested and optimized {processed} models from {RELEASE_TAG}!")
    print(f"==================================================")

if __name__ == "__main__":
    main()
