#!/usr/bin/env python3
"""يشكّل جمل الراديو تشكيلًا كاملًا (نهايات ساكنة) عبر فريق Gemini لتحسين النطق، ثم يحذف أصوات الجمل المتغيّرة ليُعاد توليدها.
الاستدعاء: python3 tools/radio_tashkeel.py"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
import ai_team as T
P = "mirage/data/radio_lines.json"
D = json.load(open(P, encoding="utf-8"))
SYS = """فكّر بعمق. أنت مدقّق نطق عربي. شكّل كل جملة تشكيلًا كاملًا ودقيقًا (فتحة ضمة كسرة سكون شدة تنوين) كما تُقرأ بفصحى فصيحة، واجعل آخر كلمة في كل جملة ساكنة (وقف) ولا تغيّر الكلمات ولا ترتيبها ولا تضف أو تحذف حرفًا غير الحركات.
أجب JSON فقط: {"out": ["الجملة المشكّلة", ...]} بنفس العدد والترتيب."""
def has_tashkeel(s): return len(re.findall("[ً-ْ]", s)) > len(s) / 8
n = 0
for pl, topics in D.items():
    i = 0
    for tp, lines in topics.items():
        todo = [(k, l) for k, l in enumerate(lines) if not has_tashkeel(l)]
        if todo:
            for _ in range(3):
                try:
                    r = T.ask_gemini(SYS, json.dumps([l for _, l in todo], ensure_ascii=False))
                    out = json.loads(re.search(r"\{.*\}", r, re.S).group(0))["out"]
                    if len(out) == len(todo):
                        for (k, _), o in zip(todo, out):
                            lines[k] = o.strip()
                            f = f"mirage/audio/radio/{pl}_{i + k + 1}"
                            for ext in (".mp3", ".wav"):
                                if os.path.exists(f + ext): os.remove(f + ext)
                            n += 1
                        break
                except Exception as e: print("  خطأ", pl, tp, str(e)[:100])
        i += len(lines)
    print(pl, "ok", flush=True)
json.dump(D, open(P, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("مشكّلة:", n)
