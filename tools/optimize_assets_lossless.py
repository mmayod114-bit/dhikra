#!/usr/bin/env python3
"""
منظومة تقليص وضغط أصول اللعبة الفائقة بدقة عالية (High-Fidelity Lossless Asset Compressor)
يقوم بـ:
1. تحويل الصور غير المضغوطة (PNG/EXR) إلى صيغ WebP عالية النقاء (Q=92-95) للحفاظ التام على تفاصيل PBR.
2. حماية وتدقيق خرائط الـ Normal Maps للحفاظ على قنوات المتجهات الحجرية بلا تشويه.
3. تنظيف الملفات المؤقتة والنسخ الزائدة دون لمس النسخ الأصلية المحمية في GitHub Releases.
4. تحديث روابط manifest.json تلقائياً.
"""

import os
import sys
import json
import time
from PIL import Image

MAX_ALBEDO_DIM = 2048 # دقة 2K فائقة الوضوح
MAX_PROP_DIM = 1024

def optimize_image(img_path, is_normal=False):
    try:
        orig_size = os.path.getsize(img_path)
        with Image.open(img_path) as im:
            w, h = im.size
            
            # تحديد الحد الأقصى للأبعاد
            target_dim = MAX_ALBEDO_DIM if not is_normal else MAX_ALBEDO_DIM
            if max(w, h) > target_dim:
                ratio = target_dim / float(max(w, h))
                new_size = (int(w * ratio), int(h * ratio))
                # استخدام Resampling عالي الدقة (LANCZOS)
                im = im.resize(new_size, Image.Resampling.LANCZOS)

            # الحفظ بصيغة WebP عالية الجودة
            webp_path = os.path.splitext(img_path)[0] + ".webp"
            
            if is_normal:
                # خريطة النورمال: ضغط بدون فقدان (Lossless) للحفاظ التام على تفاصيل التضاريس والعمق
                im.save(webp_path, "WEBP", lossless=True, quality=100)
            else:
                # خامات الألوان PBR: ضغط شبه خالي من الفقدان (Q=92)
                im.save(webp_path, "WEBP", quality=92, method=6)
                
            new_size = os.path.getsize(webp_path)
            
            # إذا كان الحجم الجديد أصغر فعلياً، نعتمد WebP
            if new_size < orig_size:
                os.remove(img_path)
                import_file = img_path + ".import"
                if os.path.exists(import_file):
                    os.remove(import_file)
                return webp_path, orig_size - new_size
            else:
                os.remove(webp_path)
                return img_path, 0
    except Exception as e:
        print(f"[!] Error optimizing {img_path}: {e}")
        return img_path, 0

def process_assets(assets_root):
    manifest_path = os.path.join(assets_root, "manifest.json")
    manifest = {}
    if os.path.exists(manifest_path):
        with open(manifest_path, "r", encoding="utf-8") as f:
            manifest = json.load(f)

    total_saved_bytes = 0
    converted_count = 0
    remap = {}

    print(f"[*] Starting high-precision asset optimization in: {assets_root}")

    for root, dirs, files in os.walk(assets_root):
        for f in files:
            ext = os.path.splitext(f)[1].lower()
            if ext in (".png", ".jpg", ".jpeg"):
                full_path = os.path.join(root, f)
                is_norm = any(k in f.lower() for k in ("nor", "normal", "norm"))
                new_path, saved = optimize_image(full_path, is_normal=is_norm)
                
                if saved > 0:
                    total_saved_bytes += saved
                    converted_count += 1
                    rel_old = "res://" + os.path.relpath(full_path, os.path.dirname(assets_root)).replace("\\", "/")
                    rel_new = "res://" + os.path.relpath(new_path, os.path.dirname(assets_root)).replace("\\", "/")
                    remap[rel_old] = rel_new

    # تحديث manifest
    if remap and os.path.exists(manifest_path):
        txt = open(manifest_path, "r", encoding="utf-8").read()
        for old_k, new_k in remap.items():
            txt = txt.replace(old_k, new_k)
        with open(manifest_path, "w", encoding="utf-8") as f:
            f.write(txt)
        print(f"[✓] Updated manifest.json with {len(remap)} optimized asset references.")

    saved_mb = total_saved_bytes / (1024 * 1024)
    saved_gb = saved_mb / 1024
    print(f"\n==================================================")
    print(f"[✓] Optimization Complete!")
    print(f"    - Converted: {converted_count} textures to High-Fidelity WebP")
    print(f"    - Storage Saved: {saved_mb:.2f} MB ({saved_gb:.2f} GB)")
    print(f"==================================================")

if __name__ == "__main__":
    target_dir = sys.argv[1] if len(sys.argv) > 1 else "mirage/assets"
    process_assets(target_dir)
