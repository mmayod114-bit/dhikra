#!/usr/bin/env python3
"""أصوات الراديو: محرّك edge-tts (أصوات عصبية عربية ذكورية، مجاني بلا مفتاح، ثوانٍ لكل جملة) افتراضيًا،
وGemini TTS للجمل التي يُطلب فيها `--gemini`. المخرجات mirage/audio/radio/<مكان>_<n>.wav
يتخطى الموجود ويحفظ كل 40 ملفًا. الاستدعاء: python3 tools/radio_voices.py [--gemini]"""
import asyncio, json, os, subprocess, sys
D = json.load(open("mirage/data/radio_lines.json", encoding="utf-8"))
VOICES = ["ar-LY-OmarNeural", "ar-SA-HamedNeural", "ar-EG-ShakirNeural", "ar-AE-HamdanNeural", "ar-JO-TaimNeural",
          "ar-KW-FahedNeural", "ar-QA-MoazNeural", "ar-OM-AbdullahNeural", "ar-TN-HediNeural", "ar-SY-LaithNeural", "ar-YE-SalehNeural"]
TONE = {"تحذير": ("+10%", "-3Hz"), "إشاع": ("-4%", "-1Hz"), "فكاه": ("+4%", "+4Hz"), "أخبار": ("+0%", "+0Hz"), "سر": ("-10%", "-4Hz"), "مساعدة": ("+8%", "+2Hz")}
os.makedirs("mirage/audio/radio", exist_ok=True)

def tone(tp):
    for k, v in TONE.items():
        if k in tp: return v
    return ("+0%", "+0Hz")

async def one(text, voice, rate, pitch, out):
    import edge_tts
    tmp = out + ".mp3"
    await edge_tts.Communicate(text, voice, rate=rate, pitch=pitch).save(tmp)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp, "-ar", "24000", "-ac", "1", out], check=True)
    os.remove(tmp)

async def main():
    made = 0
    for pl, topics in D.items():
        i = 0
        for tp, lines in topics.items():
            r, p = tone(tp)
            for ln in lines:
                i += 1
                out = f"mirage/audio/radio/{pl}_{i}.wav"
                if os.path.exists(out) and os.path.getsize(out) > 1000: continue
                try:
                    await one(ln, VOICES[(i * 3 + len(tp)) % len(VOICES)], r, p, out)
                    made += 1
                except Exception as e:
                    print("  فشل", out, str(e)[:100], flush=True)
                if made and made % 40 == 0:
                    subprocess.run("git add -f mirage/audio/radio && git commit -qm 'radio voices [skip ci]' && git pull -q --rebase --autostash -X theirs origin main && git push -q origin HEAD:main", shell=True)
    print("تم", made)
asyncio.run(main())
