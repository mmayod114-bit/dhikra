#!/usr/bin/env python3
"""
منظومة استيراد ومعالجة أصول Poly Haven (Poly Haven Batch Importer & Auditor)
تقوم بتحميل الأصول بدقة 2K/4K، وتمريرها عبر Blender للتنظيف وتوليد التصادم (-col).
"""
import json, os, sys, urllib.request, subprocess, shutil

UA = {"User-Agent": "mirage-asset-bridge/1.0"}
OUT_DIR = "mirage/models/props"
PH_LIST = "tools/polyhaven_batch.txt"
PH_RES = os.environ.get("PH_RES", "2k") # الافتراضي 2K للهاتف، 4K للأرضيات

def get_data(url):
    try:
        return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60).read()
    except Exception as e:
        print(f"Download error: {e}")
        return None

def fetch_asset(asset_id, res="2k"):
    print(f"[*] Fetching metadata for: {asset_id} ({res})...")
    try:
        api_url = f"https://api.polyhaven.com/files/{asset_id}"
        meta = json.loads(get_data(api_url))
        if "gltf" not in meta:
            print(f"[!] No GLTF found for {asset_id}")
            return None
        
        # اختيار الدقة المتاحة (تفضيل res ثم الأقل)
        available = meta["gltf"]
        order = ["4k", "2k", "1k"]
        actual_res = res if res in available else next((r for r in order if r in available), "1k")
        
        gltf_data = available[actual_res]["gltf"]
        tmp_path = f"tools/tmp_ph/{asset_id}"
        os.makedirs(tmp_path, exist_ok=True)
        
        # تحميل الملف الرئيسي والملحقات (Textures/Bin)
        main_file = f"{tmp_path}/{asset_id}.gltf"
        open(main_file, "wb").write(get_data(gltf_data["url"]))
        
        for rel, v in gltf_data.get("include", {}).items():
            p = f"{tmp_path}/{rel}"
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, "wb").write(get_data(v["url"]))
            
        return main_file
    except Exception as e:
        print(f"[!] Failed to fetch {asset_id}: {e}")
        return None

def audit_and_clean(raw_path, final_path):
    """تمرير الأصل عبر Blender لتوليد التصادم وتقليص المضلعات إذا لزم الأمر."""
    cleaner = "tools/blender_clean.py"
    if not os.path.exists(cleaner):
        shutil.copy(raw_path, final_path)
        return
    
    # استهداف 4000 مثلث للأصول الصغيرة والمتوسطة
    cmd = ["blender", "--background", "--python", cleaner, "--", raw_path, final_path, "4000", "True"]
    subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

def main():
    if not os.path.exists(PH_LIST):
        print(f"[!] List not found: {PH_LIST}")
        return

    with open(PH_LIST, "r") as f:
        lines = [l.strip() for l in f if l.strip() and not l.startswith("#")]

    limit = int(os.environ.get("BATCH_LIMIT", 3))
    processed = 0
    
    os.makedirs(OUT_DIR, exist_ok=True)
    
    for line in lines:
        if processed >= limit: break
        
        parts = line.split()
        asset_id = parts[0]
        res = parts[1] if len(parts) > 1 else PH_RES
        
        final_glb = f"{OUT_DIR}/{asset_id}.glb"
        if os.path.exists(final_glb):
            continue
            
        raw_gltf = fetch_asset(asset_id, res)
        if raw_gltf:
            print(f"[*] Auditing and cleaning: {asset_id}")
            audit_and_clean(raw_gltf, final_glb)
            if os.path.exists(final_glb):
                print(f"[✓] Asset ready: {final_glb}")
                processed += 1
                # حذف المؤقت
                shutil.rmtree(os.path.dirname(raw_gltf), ignore_errors=True)

if __name__ == "__main__":
    main()
