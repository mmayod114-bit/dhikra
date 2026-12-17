#!/usr/bin/env python3
"""
منظومة استيراد ومعالجة أصول Poly Haven (Continuous Batch Importer)
- تحميل الأصول بدقة 2K/4K.
- معالجة Blender (تقليص، PBR، تصادم -col).
- دعم الطابور الآلي المستمر.
"""
import json, os, sys, urllib.request, subprocess, shutil, time

UA = {"User-Agent": "mirage-asset-bridge/1.1"}
OUT_DIR = "mirage/models/props"
PH_LIST = "tools/polyhaven_batch.txt"
PH_RES = os.environ.get("PH_RES", "2k")
BATCH_LIMIT = int(os.environ.get("BATCH_LIMIT", 3))

def get_data(url):
    for i in range(3):
        try:
            req = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.read()
        except Exception as e:
            print(f"Attempt {i+1} fail: {url} -> {e}")
            time.sleep(5)
    return None

def fetch_asset(asset_id, res="2k"):
    print(f"[*] Fetching: {asset_id}...")
    api_url = f"https://api.polyhaven.com/files/{asset_id}"
    raw_json = get_data(api_url)
    if not raw_json: return None
    
    meta = json.loads(raw_json)
    if "gltf" not in meta: return None
    
    available = meta["gltf"]
    order = ["2k", "1k", "4k"]
    actual_res = res if res in available else next((r for r in order if r in available), "1k")
    
    gltf_data = available[actual_res]["gltf"]
    tmp_path = f"tools/tmp_ph/{asset_id}"
    os.makedirs(tmp_path, exist_ok=True)
    
    # Download main .gltf
    main_data = get_data(gltf_data["url"])
    if not main_data: return None
    open(f"{tmp_path}/{asset_id}.gltf", "wb").write(main_data)
    
    # Download dependencies
    for rel, v in gltf_data.get("include", {}).items():
        p = f"{tmp_path}/{rel}"
        os.makedirs(os.path.dirname(p), exist_ok=True)
        d = get_data(v["url"])
        if d: open(p, "wb").write(d)
            
    return f"{tmp_path}/{asset_id}.gltf"

def audit_and_clean(raw_path, final_path):
    cleaner = "tools/blender_clean.py"
    # استهداف 4000 مثلث للهاتف
    cmd = ["blender", "-b", "-P", cleaner, "--", raw_path, final_path, "4000", "True"]
    print(f"[*] Running Blender Audit...")
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        print(f"[!] Blender Error: {res.stderr}")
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
            if raw_gltf and audit_and_clean(raw_gltf, final_glb):
                print(f"[✓] Completed: {asset_id}")
                processed += 1
            shutil.rmtree(os.path.dirname(raw_gltf or "."), ignore_errors=True)
        else:
            remaining_after += 1

    print(f"BATCH_DONE: {processed} | REMAINING: {remaining_after}")
    # إذا بقي عمل، نخرج بكود خاص ليقوم الـ Workflow بتشغيل نفسه
    if remaining_after > 0:
        sys.exit(100) 

if __name__ == "__main__":
    main()
