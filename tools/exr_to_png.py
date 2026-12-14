#!/usr/bin/env python3
"""للنسخة الخفيفة فقط: يحوّل خرائط EXR المضغوطة بـDWA (لا يقرؤها المحرك) إلى PNG مصغّر ≤1024، ويحدّث manifest.json.
الاستدعاء: exr_to_png.py <lite_root>  (لا يلمس HDRI السماء)"""
import json, os, sys
import numpy as np, OpenEXR
from PIL import Image
root = sys.argv[1]
MAXS = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
mp = os.path.join(root, "assets/manifest.json")
man = json.load(open(mp))
skip = {v.replace("res://", "") for v in man.get("hdri", {}).values()}
done = {}
for dp, dn, fn in os.walk(os.path.join(root, "assets")):
    for f in fn:
        if not f.lower().endswith(".exr"): continue
        p = os.path.join(dp, f); rel = os.path.relpath(p, root)
        if rel in skip: continue
        try:
            ch = OpenEXR.File(p).channels()
            a = next(iter(ch.values())).pixels.astype(np.float32)
        except Exception as e:
            print("SKIP", rel, str(e)[:80]); continue
        if a.ndim == 2: a = np.stack([a] * 3, -1)
        a = a[..., :3]
        k = max(1, max(a.shape[:2]) // MAXS)
        if k > 1:
            h, w = (a.shape[0] // k) * k, (a.shape[1] // k) * k
            a = a[:h, :w].reshape(h // k, k, w // k, k, 3).mean((1, 3))
        img = Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
        q = p[:-4] + ".png"; img.save(q, optimize=False)
        os.remove(p)
        if os.path.exists(p + ".import"): os.remove(p + ".import")
        done["res://" + rel] = "res://" + os.path.relpath(q, root)
txt = open(mp, encoding="utf-8").read()
for a, b in done.items(): txt = txt.replace(a, b)
open(mp, "w", encoding="utf-8").write(txt)
print("EXR->PNG", len(done))
