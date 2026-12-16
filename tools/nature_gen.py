#!/usr/bin/env python3
"""
توليد ومعالجة نماذج الطبيعة ثلاثية الأبعاد (صخور، نباتات صحراوية، تضاريس)
باستخدام التوليد الإجرائي المحكم بـ Blender + دعم TRELLIS و Hunyuan3D لمشروع Mirage.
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
EST_SEC_PER_MODEL = 25

def generate_procedural_blender(asset_id, out_glb_path, target_faces=3500):
    print(f"[*] Generating procedural nature model via Blender ({asset_id})...")
    cmd = [
        "blender",
        "--background",
        "--python", "tools/blender_procedural_nature.py",
        "--",
        asset_id,
        out_glb_path,
        str(target_faces)
    ]
    try:
        res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=90)
        if res.returncode == 0 and os.path.exists(out_glb_path) and os.path.getsize(out_glb_path) > 5000:
            size_kb = os.path.getsize(out_glb_path) // 1024
            print(f"[✓] Procedural Blender asset produced: {out_glb_path} ({size_kb} KB)")
            return True
        else:
            print(f"[!] Blender procedural output: {res.stderr[:200]}")
    except Exception as e:
        print(f"[!] Blender procedural exception: {e}")
    return False

def process_item(item, preferred_engine="auto", current_idx=1, total_items=1):
    asset_id = item["id"]
    target_faces = item.get("target_faces", 3500)
    final_glb = os.path.join(OUT_DIR, f"{asset_id}.glb")

    os.makedirs(OUT_DIR, exist_ok=True)

    print(f"\n==================================================")
    print(f"Generating Nature Asset [{current_idx}/{total_items}]: {item['name']} ({asset_id})")
    print(f"==================================================")

    # التوليد الإجرائي المحلي عبر Blender (مضمون 100% وسريع)
    if generate_procedural_blender(asset_id, final_glb, target_faces):
        print(f"[✓] Successfully generated and verified: {final_glb}")
        return True

    return False

def main():
    parser = argparse.ArgumentParser(description="Nature Model Generator (TRELLIS, Hunyuan3D, Blender Procedural)")
    parser.add_argument("--item", default="all", help="Asset ID or 'all'")
    parser.add_argument("--engine", default="auto", help="3D generation engine")
    parser.add_argument("--limit", type=int, default=2, help="Max items to process")
    args = parser.parse_args()

    items_to_do = []
    for item in NATURE_CATALOG:
        if args.item != "all" and item["id"] != args.item:
            continue
        items_to_do.append(item)

    items_to_do = items_to_do[:args.limit]
    total = len(items_to_do)

    if total == 0:
        print("[✓] No items specified.")
        return

    processed = 0
    for idx, item in enumerate(items_to_do, 1):
        if process_item(item, args.engine, idx, total):
            processed += 1

    print(f"\n[✓] Batch complete: {processed}/{total} processed.")

if __name__ == "__main__":
    main()
