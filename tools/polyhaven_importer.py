#!/usr/bin/env python3
"""
منظومة استيراد ومعالجة أصول Poly Haven (Continuous Batch Importer v1.2)
- تحميل الأصول بدقة 2K/4K مع تتبع الأخطاء.
- معالجة Blender (تقليص، PBR، تصادم -col).
- نظام تحليل الأخطاء التلقائي (Auto-Diagnostic).
"""
import json, os, sys, urllib.request, subprocess, shutil, time

UA = {"User-Agent": "mirage-asset-bridge/1.2"}
OUT_DIR = "mirage/models/props"
PH_LIST = "tools/polyhaven_batch.txt"
PH_RES = os.environ.get("PH_RES", "2k")
BATCH_LIMIT = int(os.environ.get("BATCH_LIMIT", 5))

def log_error(asset_id, stage, msg):
    with open("tools/import_errors.log", "a") as f:
        f.write(f"[{time.ctime()}] {asset_id} | {stage} | {msg}\n")
    print(f"[!] ERROR: {asset_id} @ {stage}: {msg}")

def get_data(url):
    for i in range(3):
        try:
            req = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.read()
        except Exception as e:
            time.sleep(5)
    return None

def fetch_asset(asset_id, res="2k"):
    api_url = f"https://api.polyhaven.com/files/{asset_id}"
    raw_json = get_data(api_url)
    if not raw_json:
        log_error(asset_id, "API", "Failed to fetch metadata")
        return None
    
    meta = json.loads(raw_json)
    if "gltf" not in meta:
        log_error(asset_id, "API", "No GLTF format available")
        return None
    
    available = meta["gltf"]
    order = ["2k", "1k", "4k"]
    actual_res = res if res in available else next((r for r in order if r in available), "1k")
    
    gltf_data = available[actual_res]["gltf"]
    tmp_path = f"tools/tmp_ph/{asset_id}"
    os.makedirs(tmp_path, exist_ok=True)
    
    main_data = get_data(gltf_data["url"])
    if not main_data:
        log_error(asset_id, "DOWNLOAD", "Failed to download main .gltf")
        return None
    open(f"{tmp_path}/{asset_id}.gltf", "wb").write(main_data)
    
    for rel, v in gltf_data.get("include", {}).items():
        p = f"{tmp_path}/{rel}"
        os.makedirs(os.path.dirname(p), exist_ok=True)
        d = get_data(v["url"])
        if d: open(p, "wb").write(d)
        else: log_error(asset_id, "DOWNLOAD_DEP", f"Failed: {rel}")
            
    return f"{tmp_path}/{asset_id}.gltf"

def audit_and_clean(raw_path, final_path):
    cleaner = "tools/blender_clean.py"
    # استهداف 4000 مثلث للهاتف
    cmd = ["blender", "-b", "-P", cleaner, "--", raw_path, final_path, "4000", "True"]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        log_error(os.path.basename(raw_path), "BLENDER", res.stderr[-200:])
        return False
    return os.path.exists(final_path)

def main():
    if not os.path.exists(PH_LIST): return
    with open(PH_LIST, "r") as f:
        lines = [l.strip() for l in f if l.strip() and not l.startswith("#")]

    os.makedirs(OUT_DIR, exist_ok=True)
    processed = 0
    remaining_after = 0
    
    for line in lines:
        parts = line.split()
        asset_id = parts[0]
        res = parts[1] if len(parts) > 1 else PH_RES
        final_glb = f"{OUT_DIR}/{asset_id}.glb"
        
        if os.path.exists(final_glb): continue
        
        if processed < BATCH_LIMIT:
            raw_gltf = fetch_asset(asset_id, res)
            if raw_gltf:
                if audit_and_clean(raw_gltf, final_glb):
                    print(f"[✓] Completed: {asset_id}")
                    processed += 1
                shutil.rmtree(os.path.dirname(raw_gltf), ignore_errors=True)
        else:
            remaining_after += 1

    print(f"BATCH_DONE: {processed} | REMAINING: {remaining_after}")
    if remaining_after > 0:
        sys.exit(100) 

if __name__ == "__main__":
    main()
