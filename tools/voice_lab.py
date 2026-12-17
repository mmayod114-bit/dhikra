#!/usr/bin/env python3
"""مختبر الصوت: يولّد مقطعًا بصوت ذكوري فصيح عبر Gemini TTS ويحفظه في mirage/audio_lab مع فهرس.
المدخلات (بيئة): TEXT, VOICE, STYLE, TAKES. يرفض: صوتًا غير ذكوري، نصًّا فيه عبارات دينية على لسان آلة، نصًّا فارغًا/طويلًا."""
import json, os, re, sys, time, pathlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shariah_ban import BAN

MALE = ["Charon", "Orus", "Fenrir", "Alnilam", "Enceladus", "Iapetus", "Algieba", "Rasalgethi", "Umbriel", "Puck", "Algenib", "Achird", "Schedar", "Sadaltager"]
BASE = "بالفصحى الكلاسيكية، بصوت رجل، بإلقاء بشري طبيعي غير آلي، مع الوقف بالسكون على أواخر الجمل"


def die(m):
    print("✗ " + m)
    sys.exit(1)


def check(text, voice, style):
    if not text: die("النص فارغ")
    if len(text) > 900: die("النص أطول من 900 حرف")
    if voice not in MALE: die("الصوت «%s» غير مسموح: الأصوات الذكورية فقط: %s" % (voice, ", ".join(MALE)))
    m = re.search("(?<![ء-ي])(" + BAN + ")", re.sub("[ً-ْٰ]", "", text))
    if m: die("القاعدة الشرعية: لفظة «%s» ممنوعة على لسان آلة/نظام. عدّل النص." % m.group(1))
    if re.search(r"(?i)(female|woman|امرأة|أنثى|مذيعة|بنت)", style): die("النبرة الأنثوية غير مسموحة")


def main():
    text = os.environ.get("TEXT", "").strip(); voice = os.environ.get("VOICE", "Charon").strip()
    style = os.environ.get("STYLE", "").strip()
    try: takes = max(1, min(int(os.environ.get("TAKES", "1") or 1), 3))
    except ValueError: takes = 1
    check(text, voice, style)
    from gemini_tts import gemini_tts
    out = pathlib.Path("mirage/audio_lab"); out.mkdir(parents=True, exist_ok=True)
    full = BASE + ("؛ " + style if style else "")
    idxp = out / "index.json"
    try: idx = json.loads(idxp.read_text(encoding="utf-8"))
    except Exception: idx = []
    ok = 0
    for t in range(takes):
        name = "%s_%s_t%d.mp3" % (time.strftime("%Y%m%d_%H%M%S"), voice, t + 1)
        if gemini_tts(text, voice, full, str(out / name)):
            ok += 1; idx.append({"file": name, "voice": voice, "style": style, "text": text, "at": int(time.time())}); print("✓ " + name)
        else: print("✗ فشل التوليد (take %d)" % (t + 1))
    idxp.write_text(json.dumps(idx[-60:], ensure_ascii=False, indent=1), encoding="utf-8")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
