#!/usr/bin/env python3
"""يدرس سجلات الرسم (ci_out/render_tail.log وimp_tail.log) ويضيف أي خطأ جديد إلى tools/lessons.json
كي يلتقطه preflight لاحقًا. بلا حصة. الاستدعاء: python3 tools/lessons.py"""
import json, os, re
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = os.path.join(R, "tools/lessons.json")
ls = json.load(open(L)) if os.path.exists(L) else []
seen = {x["why"] for x in ls}
new = []
for lg in ("ci_out/render_tail.log", "ci_out/imp_tail.log"):
    p = os.path.join(R, lg)
    if not os.path.exists(p): continue
    for l in open(p, encoding="utf-8", errors="ignore"):
        if "SCRIPT ERROR" in l or "Invalid call" in l or "Nonexistent function" in l:
            w = l.strip()[:150]
            if w not in seen: seen.add(w); new.append({"pattern": r"(?!x)x", "why": w})
ls += new
json.dump(ls, open(L, "w"), ensure_ascii=False, indent=1)
print("دروس جديدة:", len(new))
