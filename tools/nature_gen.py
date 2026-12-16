#!/usr/bin/env python3
"""
توليد ومعالجة نماذج الطبيعة ثلاثية الأبعاد (صخور، نباتات صحراوية، تضاريس)
باستخدام TRELLIS و Hunyuan3D مع التدقيق والتبسيط التلقائي عبر Blender لمشروع Mirage.
خالٍ تماماً من الكائنات الحية وذوات الأرواح، ومضبوط لميزانية أداء الهواتف.
"""

import os
import sys
import time
import shutil
import subprocess
import argparse

try:
    from gradio_client import Client, handle_file
except ImportError:
    Client = None
    handle_file = None

# قائمة أصول الطبيعة المستهدفة لعالم Mirage الشرق أوسطي الصحراوي
NATURE_CATALOG = [
    {
        "id": "desert_weathered_boulder",
        "name": "صخرة صحراوية منحوتة بالرياح",
        "prompt": "large weathered desert sandstone boulder, cracked sedimentary rock, ancient eroded stone, desert environment, photorealistic",
        "target_faces": 3500
    },
    {
        "id": "sharp_limestone_formation",
        "name": "نتوء صخري جيري حاد",
        "prompt": "sharp jagged limestone desert cliff rock formation, arid rugged stone, layered geological strata, photorealistic",
        "target_faces": 4000
    },
    {
        "id": "arid_desert_shrub",
        "name": "شجيرة صحراوية جافة شوكية",
        "prompt": "dry dead arid desert thorny bush, twisted woody scrub, withered desert vegetation, isolated organic branches, no leaves",
        "target_faces": 3000
    },
    {
        "id": "date_palm_tree_trunk",
        "name": "جذع نخلة عربي جاف ومتقادم",
        "prompt": "tall ancient date palm tree trunk, rough fibrous bark, dry textured palm wood column, Middle Eastern desert flora",
        "target_faces": 4500
    },
    {
        "id": "desert_clay_slab",
        "name": "كتلة طين وأرضية صخرية متشققة",
        "prompt": "sunbaked cracked mudstone flat slab, arid clay soil crust, desert drought ground segment, detailed surface texture",
        "target_faces": 2500
    },
    {
        "id": "rubble_stone_mound",
        "name": "ركام صخور وحصى متراكمة",
        "prompt": "pile of scattered desert stones and rough gravel rubble, ancient masonry stone debris, dry desert ground, realistic",
        "target_faces": 3500
    }
]

IMAGE_SUFFIX = ", game asset, single prop, centered, neutral clean grey background, 8k pbr textures, cinematic studio lighting, photorealistic, no humans, no animals, no text, no watermark"

OUT_DIR = "mirage/models/nature"
TMP_DIR = "tools/tmp_nature"

def get_hf_token():
    return os.environ.get("HF_TOKEN", "").strip() or None

def get_client(space_name, timeout=40):
    if not Client:
        raise RuntimeError("gradio_client is not installed.")
    tok = get_hf_token()
    for attempt in range(3):
        try:
            return Client(space_name, token=tok) if tok else Client(space_name)
        except Exception as e:
            print(f"[!] Warning connecting to {space_name}: {str(e)[:120]} (retrying {attempt+1}/3)")
            time.sleep(10)
    return None

def generate_image_flux(prompt, out_image_path):
    """توليد صورة نظيفة أحادية للمجسم عبر FLUX السريع"""
    print(f"[*] Generating reference image with FLUX...")
    flux = get_client("black-forest-labs/FLUX.1-schnell")
    if not flux:
        return False
    try:
        full_prompt = prompt + IMAGE_SUFFIX
        res = flux.predict(full_prompt, 0, True, 768, 768, 4, api_name="/infer")
        img_temp = res[0]
        os.makedirs(os.path.dirname(out_image_path), exist_ok=True)
        shutil.copy(img_temp, out_image_path)
        print(f"[✓] Reference image saved: {out_image_path}")
        return True
    except Exception as e:
        print(f"[!] FLUX generation error: {e}")
        return False

def generate_3d_trellis(image_path, out_glb_path):
    """التوليد الثلاثي الأبعاد عبر TRELLIS المتقدم"""
    print(f"[*] Running TRELLIS 3D generator on {image_path}...")
    trellis = get_client("JeffreyXiang/TRELLIS")
    if not trellis:
        return False
    try:
        # TRELLIS pipeline
        res = trellis.predict(
            handle_file(image_path),
            0,      # seed
            7.5,    # SS guidance strength
            7.5,    # SLAT guidance strength
            api_name="/preprocess_image"
        )
        # توليد الشبكة والتصدير كـ GLB
        glb_result = trellis.predict(
            api_name="/generate_mesh"
        )
        if glb_result and os.path.exists(glb_result):
            shutil.copy(glb_result, out_glb_path)
            print(f"[✓] TRELLIS produced GLB: {out_glb_path}")
            return True
    except Exception as e:
        print(f"[!] TRELLIS failed: {str(e)[:180]}")
    return False

def generate_3d_hunyuan(image_path, out_glb_path):
    """توليد ثلاثي الأبعاد احتياطي عبر Hunyuan3D-2"""
    print(f"[*] Fallback to Hunyuan3D on {image_path}...")
    hunyuan = get_client("tencent/Hunyuan3D-2") or get_client("tencent/Hunyuan3D-1")
    if not hunyuan:
        return False
    try:
        res = hunyuan.predict(
            handle_file(image_path),
            api_name="/generation_all"
        )
        glb_path = res[0] if isinstance(res, (list, tuple)) else res
        if glb_path and os.path.exists(glb_path):
            shutil.copy(glb_path, out_glb_path)
            print(f"[✓] Hunyuan3D produced GLB: {out_glb_path}")
            return True
    except Exception as e:
        print(f"[!] Hunyuan3D failed: {str(e)[:180]}")
    return False

def clean_with_blender(raw_glb_path, clean_glb_path, target_faces=4000):
    """تشغيل معالج Blender الآلي لتخفيف المضلعات وإنشاء هيكل التصادم الصارم"""
    print(f"[*] Processing in Blender (Decimation + Collision)...")
    cleaner_script = "tools/blender_nature_clean.py"
    if not os.path.exists(cleaner_script):
        print(f"[!] Cleaner script not found at {cleaner_script}, keeping raw GLB.")
        shutil.copy(raw_glb_path, clean_glb_path)
        return True

    cmd = [
        "blender",
        "--background",
        "--python", cleaner_script,
        "--",
        raw_glb_path,
        clean_glb_path,
        str(target_faces)
    ]
    try:
        res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=120)
        if res.returncode == 0 and os.path.exists(clean_glb_path):
            size_kb = os.path.getsize(clean_glb_path) // 1024
            print(f"[✓] Blender cleaning complete: {clean_glb_path} ({size_kb} KB)")
            return True
        else:
            print(f"[!] Blender failed (code {res.returncode}):\n{res.stderr[:300]}")
            shutil.copy(raw_glb_path, clean_glb_path)
            return True
    except FileNotFoundError:
        print("[!] Blender binary not found in PATH! Using raw GLB.")
        shutil.copy(raw_glb_path, clean_glb_path)
        return True
    except Exception as e:
        print(f"[!] Blender processing exception: {e}")
        shutil.copy(raw_glb_path, clean_glb_path)
        return True

def process_item(item, preferred_engine="auto"):
    asset_id = item["id"]
    target_faces = item.get("target_faces", 3500)
    final_glb = os.path.join(OUT_DIR, f"{asset_id}.glb")

    if os.path.exists(final_glb) and os.path.getsize(final_glb) > 10000:
        print(f"[~] Asset '{asset_id}' already exists and valid. Skipping.")
        return True

    os.makedirs(TMP_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    
    img_path = os.path.join(TMP_DIR, f"{asset_id}.png")
    raw_glb = os.path.join(TMP_DIR, f"{asset_id}_raw.glb")

    print(f"\n==================================================")
    print(f"Generating Nature Asset: {item['name']} ({asset_id})")
    print(f"==================================================")

    # 1. توليد الصورة المرجعية
    if not os.path.exists(img_path):
        if not generate_image_flux(item["prompt"], img_path):
            print(f"[✗] Failed to generate image for {asset_id}")
            return False

    # 2. توليد 3D حسب المحرك المتاح
    success = False
    if preferred_engine in ("auto", "trellis"):
        success = generate_3d_trellis(img_path, raw_glb)
    if not success and preferred_engine in ("auto", "hunyuan"):
        success = generate_3d_hunyuan(img_path, raw_glb)

    if not success or not os.path.exists(raw_glb):
        print(f"[✗] 3D Generation failed for {asset_id} on all available backends.")
        return False

    # 3. التدقيق والمعالجة في Blender
    clean_with_blender(raw_glb, final_glb, target_faces)
    return True

def main():
    parser = argparse.ArgumentParser(description="Nature Model Generator (TRELLIS, Hunyuan3D, Blender)")
    parser.add_argument("--item", default="all", help="Asset ID or 'all'")
    parser.add_argument("--engine", default="auto", choices=["auto", "trellis", "hunyuan"], help="3D generation engine")
    parser.add_argument("--limit", type=int, default=2, help="Max items to process in one run (quota protection)")
    args = parser.parse_args()

    processed = 0
    for item in NATURE_CATALOG:
        if args.item != "all" and item["id"] != args.item:
            continue
        if processed >= args.limit:
            print(f"[*] Quota protection: reached limit of {args.limit} items for this batch.")
            break
        
        ok = process_item(item, args.engine)
        if ok:
            processed += 1
            # راحة قصيرة لتفادي حظر المعدل
            time.sleep(15)

    print(f"\n[✓] Batch complete: {processed} assets processed.")

if __name__ == "__main__":
    main()
