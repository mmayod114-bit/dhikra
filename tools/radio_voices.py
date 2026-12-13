#!/usr/bin/env python3
"""يولّد أصوات الراديو لكل جمل mirage/data/radio_lines.json إلى mirage/audio/radio/<مكان>_<n>.wav
ذكورية فقط، أصوات متنوعة. يُكمل الناقص ويحفظ كل 8 ملفات (آمن عند الإلغاء). الاستدعاء: python3 tools/radio_voices.py [حد_أقصى]"""
import json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(__file__))
from gemini_tts import gemini_tts
cap = int(sys.argv[1]) if len(sys.argv) > 1 else 10**6
D = json.load(open("mirage/data/radio_lines.json", encoding="utf-8"))
V = ["Charon", "Orus", "Fenrir", "Puck", "Alnilam", "Enceladus", "Iapetus", "Algieba", "Rasalgethi", "Umbriel"]
os.makedirs("mirage/audio/radio", exist_ok=True)
made = 0
for pl, topics in D.items():
    i = 0
    for tp, lines in topics.items():
        for ln in lines:
            i += 1
            out = f"mirage/audio/radio/{pl}_{i}.wav"
            if os.path.exists(out) and os.path.getsize(out) > 1000: continue
            if made >= cap: sys.exit(0)
            st = "ذكوري، فصحى كلاسيكية، صوت عبر جهاز راديو لاسلكي، بشري طبيعي بلا نبرة آلية، وقف بالسكون عند نهاية الجمل، نبرة تناسب الموضوع: " + tp
            if gemini_tts(ln, V[(i + len(tp)) % len(V)], st, out): made += 1
            if made and made % 8 == 0:
                subprocess.run("git add -f mirage/audio/radio && git commit -qm 'radio voices [skip ci]' && git pull -q --rebase --autostash -X theirs origin main && git push -q origin HEAD:main", shell=True)
