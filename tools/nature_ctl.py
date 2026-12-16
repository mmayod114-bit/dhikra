#!/usr/bin/env python3
"""
أداة التحكم والتقدير المباشر لمنظومة توليد الطبيعة (Nature Generation Controller & ETA Estimator)
تتيح فحص الأصول المولدة، حساب الوقت التقريبي للإنجاز (ETA)، وتوجيه أوامر التوليد بدقة.
"""

import os
import sys
import json
import time
import argparse
from pathlib import Path

# استيراد الكتالوج من nature_gen
sys.path.insert(0, os.path.dirname(__file__))
try:
    from nature_gen import NATURE_CATALOG, OUT_DIR
except ImportError:
    NATURE_CATALOG = []
    OUT_DIR = "mirage/models/nature"

# تقديرات زمنية متوسطة بالثواني للمراحل
TIME_PER_FLUX_IMAGE = 15      # توليد الصورة المرجعية
TIME_PER_3D_GEN = 75         # توليد النموذج 3D بـ TRELLIS / Hunyuan3D
TIME_PER_BLENDER_CLEAN = 25  # المعالجة، تقليص المضلعات والتصادم بـ Blender
PAUSE_BETWEEN_BATCHES = 15   # حماية المعدل والحصة

TOTAL_PER_MODEL_SEC = TIME_PER_FLUX_IMAGE + TIME_PER_3D_GEN + TIME_PER_BLENDER_CLEAN

def get_asset_status():
    status_list = []
    out_path = Path(OUT_DIR)
    
    for item in NATURE_CATALOG:
        asset_id = item["id"]
        glb_file = out_path / f"{asset_id}.glb"
        exists = glb_file.exists() and glb_file.stat().st_size > 10000
        size_kb = (glb_file.stat().st_size // 1024) if exists else 0
        
        status_list.append({
            "id": asset_id,
            "name": item["name"],
            "target_faces": item["target_faces"],
            "exists": exists,
            "size_kb": size_kb
        })
    return status_list

def estimate_eta(limit=1, item_id="all"):
    status = get_asset_status()
    pending = [s for s in status if not s["exists"]]
    
    if item_id != "all":
        pending = [s for s in pending if s["id"] == item_id]
        
    to_process_count = min(len(pending), limit)
    
    if to_process_count == 0:
        return {
            "to_process": 0,
            "total_sec": 0,
            "eta_str": "0 دقيقة (جميع النماذج جاهزة بالفعل)",
            "pending_items": []
        }
        
    total_sec = (to_process_count * TOTAL_PER_MODEL_SEC) + (max(0, to_process_count - 1) * PAUSE_BETWEEN_BATCHES)
    minutes = total_sec // 60
    seconds = total_sec % 60
    
    eta_str = f"~{minutes} دقيقة و {seconds} ثانية" if minutes > 0 else f"~{seconds} ثانية"
    
    return {
        "to_process": to_process_count,
        "total_sec": total_sec,
        "eta_str": eta_str,
        "pending_items": [p["id"] for p in pending[:to_process_count]]
    }

def print_status_report(limit=2, item_id="all"):
    status = get_asset_status()
    print("==================================================")
    print("    تقرير حالة كتالوج نماذج الطبيعة (Mirage Nature)")
    print("==================================================")
    
    ready_count = 0
    for s in status:
        state_icon = "[✓] جاهز" if s["exists"] else "[ ] قيد الانتظار"
        size_info = f"({s['size_kb']} KB)" if s["exists"] else f"(المستهدف: {s['target_faces']} وجه)"
        print(f" {state_icon} | {s['id']:<28} | {s['name']} {size_info}")
        if s["exists"]:
            ready_count += 1
            
    print("--------------------------------------------------")
    print(f"الإجمالي: {ready_count}/{len(status)} جاهز")
    
    eta_info = estimate_eta(limit, item_id)
    print(f"\n[⏱] التقدير المباشر للجولة القادمة ({eta_info['to_process']} عناصر):")
    print(f"    - الوقت التقريبي للإنجاز (ETA): {eta_info['eta_str']}")
    if eta_info['pending_items']:
        print(f"    - النماذج المستهدفة: {', '.join(eta_info['pending_items'])}")
    print("==================================================")

def main():
    parser = argparse.ArgumentParser(description="Nature Generator Controller & ETA Estimator")
    parser.add_argument("--status", action="store_true", help="Print asset status and ETA")
    parser.add_argument("--item", default="all", help="Target item ID")
    parser.add_argument("--limit", type=int, default=2, help="Batch limit")
    parser.add_argument("--json", action="store_true", help="Output in JSON format")
    args = parser.parse_args()

    if args.json:
        eta_data = estimate_eta(args.limit, args.item)
        print(json.dumps(eta_data, ensure_ascii=False, indent=2))
    else:
        print_status_report(args.limit, args.item)

if __name__ == "__main__":
    main()
