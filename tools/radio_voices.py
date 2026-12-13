#!/usr/bin/env python3
"""أصوات الراديو بفصحى كلاسيكية موحّدة (Gemini TTS فقط، ذكورية، بلا لهجات): mirage/audio/radio/<مكان>_<n>.wav
يتخطى الموجود، يحفظ كل 8 ملفات، ويُستأنف عند انقطاع الحصة."""
import json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(__file__))
from gemini_tts import gemini_tts
cap = int(sys.argv[1]) if len(sys.argv) > 1 else 10**6
D = json.load(open("mirage/data/radio_lines.json", encoding="utf-8"))
V = ["Charon", "Orus", "Fenrir", "Alnilam", "Enceladus", "Iapetus", "Algieba", "Rasalgethi", "Umbriel", "Puck"]
STYLE = ("اقرأ بصوت رجل بالغ عربي فصيح من العهد القديم، بفصحى كلاسيكية صافية بلا أي لهجة عامية ولا لكنة إقليمية، كأنه مذيع راديو وقور. "
         "انطق كل حركات الإعراب داخل الجملة نطقًا واضحًا كاملًا، واجعل الوقف عند آخر كلمة بالسكون دون إتباع حركة. "
         "أداء بشري طبيعي غير آلي، بنبرة تناسب الموضوع: ")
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
            if gemini_tts(ln, V[(i * 3 + len(tp)) % len(V)], STYLE + tp, out): made += 1
            if made and made % 8 == 0:
                subprocess.run("git add -f mirage/audio/radio && git commit -qm 'radio voices [skip ci]' && git pull -q --rebase --autostash -X theirs origin main && git push -q origin HEAD:main", shell=True)
print("تم", made)
