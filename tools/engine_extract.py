#!/usr/bin/env python3
"""يستخرج مقتطفات من مصدر Redot المستنسخ (/tmp/re) لمهندس المحرك → ai/engine_src.txt (≤ 60k حرف)"""
import os, re, sys
R = "/tmp/re"; out = []
KEYS = {"exr/dwa": r"DWA|compression.*(PIZ|ZIP)|Unknown compression", "image_loader_tinyexr": r"tinyexr", "headless exit on script error": r"script_error|--quit-after|exit_code",
        "android export": r"export_debug|apksigner|use_gradle_build"}
for name, pat in KEYS.items():
    n = 0; out.append(f"\n##### {name}\n")
    for dp, dn, fn in os.walk(R):
        if "/thirdparty/" in dp and "tinyexr" not in dp: continue
        if "/.git" in dp or "/tests" in dp: continue
        for f in fn:
            if not f.endswith((".cpp", ".h", ".py", ".gd")): continue
            p = os.path.join(dp, f)
            try: L = open(p, encoding="utf-8", errors="ignore").read().splitlines()
            except Exception: continue
            for i, l in enumerate(L):
                if re.search(pat, l) and n < 14:
                    out.append(f"{os.path.relpath(p, R)}:{i+1}: " + "\n".join(L[max(0, i-1):i+3])[:400]); n += 1
open("ai/engine_src.txt", "w", encoding="utf-8").write("\n".join(out)[:60000])
print(len("\n".join(out)))
