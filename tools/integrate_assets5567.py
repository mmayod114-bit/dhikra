#!/usr/bin/env python3
"""
تحديث واستيعاب موارد Release assets5567 في manifest المشروع (Integrate assets5567 into Manifest)
"""
import json, os

MANIFEST = "mirage/assets/manifest.json"
OPT_DIR = "mirage/models/nature"

def main():
    if not os.path.exists(MANIFEST):
        print(f"[!] Manifest not found at {MANIFEST}")
        return
    
    with open(MANIFEST, "r") as f:
        data = json.load(f)
    
    # إضافة النماذج المُحسنة الجديدة للكتالوج
    models = data.setdefault("models", {})
    added = 0
    for root, dirs, files in os.walk("mirage/models"):
        for file in files:
            if file.endswith("_opt.glb") or file.endswith(".glb"):
                full_path = os.path.join(root, file)
                key = os.path.splitext(file)[0]
                models[key] = full_path
                added += 1

    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=2)
    
    print(f"[✓] Successfully integrated {added} optimized models into {MANIFEST}!")

if __name__ == "__main__":
    main()
