#!/usr/bin/env python3
"""يولّد أصوات الباعة (ذكورية فقط، فصحى) من mirage/data/vendor_lines.json إلى mirage/audio/vendors/<بائع>_<n>.wav
يتخطى الموجود. الاستدعاء: python3 tools/vendor_voices.py"""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from gemini_tts import gemini_tts
D = json.load(open("mirage/data/vendor_lines.json"))
os.makedirs("mirage/audio/vendors", exist_ok=True)
for v, lines in D["lines"].items():
    for i, ln in enumerate(lines, 1):
        out = f"mirage/audio/vendors/{v}_{i}.wav"
        if os.path.exists(out) and os.path.getsize(out) > 1000: continue
        st = f"بصوت ذكوري، بالفصحى الكلاسيكية، {ln['tone']}، أداء بشري طبيعي بلا نبرة آلية، وقف بالسكون عند نهاية الجمل"
        print(v, i, gemini_tts(ln["text"], D["voices"][v], st, out), flush=True)
