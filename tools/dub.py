#!/usr/bin/env python3
"""دبلجة سيناريوهات اللعبة: mirage/dialog/*.json -> mirage/assets/audio/<ملف>/<id>.ogg
بدون مفاتيح: edge-tts (خدمة القراءة في Edge، مجانية وغير رسمية). مؤثر راديو اختياري عبر ffmpeg.
لا موسيقى؛ أصوات راديو فقط. يتخطى ما هو موجود (استئناف آمن). pip install edge-tts"""
import sys, asyncio, json, os, pathlib, subprocess, hashlib, urllib.request
try:
    import edge_tts
except Exception:
    edge_tts = None

OUT = pathlib.Path("mirage/assets/audio")
RADIO = "highpass=f=400,lowpass=f=3200,acompressor=threshold=-18dB:ratio=6,volume=1.6"

async def say(text, voice, fallback, dst):
    for v in (voice, fallback):
        try:
            await edge_tts.Communicate(text, v, rate="-4%").save(str(dst))
            return v
        except Exception as e:
            print("  فشل", v, str(e)[:80])
    return None

def lahajati(text, cfg, dst):
    k = os.environ.get("LAHAJATI_API_KEY", "").strip()
    if not k:
        print("  لا يوجد LAHAJATI_API_KEY"); return False
    body = {"text": text, "id_voice": str(cfg["voice_id"]), "input_mode": "0",
            "performance_id": str(cfg.get("performance_id", "")), "dialect_id": str(cfg.get("dialect_id", ""))}
    if cfg.get("custom_prompt"):
        body["input_mode"] = "1"; body["custom_prompt_text"] = cfg["custom_prompt"]
    req = urllib.request.Request("https://lahajati.ai/api/v1/text-to-speech-absolute-control", json.dumps(body).encode(),
                                 {"Authorization": "Bearer " + k, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            dst.write_bytes(r.read()); return True
    except Exception as e:
        print("  فشل lahajati", str(e)[:120]); return False

sys.path.insert(0, str(pathlib.Path(__file__).parent))

import re

def _wq(w):
    w = w.replace("\u064B\u0627", "\u064E\u0627")
    w = re.sub("\u0629[\u064B-\u0650]*$", "\u0647\u0652", w)
    w = re.sub("[\u064B-\u0650]+$", "", w)
    if w and "\u0621" <= w[-1] <= "\u064A" and w[-1] not in "\u0627\u0622\u0649\u0648\u064A\u0621":
        w += "\u0652"
    return w

def waqf(t):
    """وقف طبيعي: آخر كل جملة/عبارة ساكن (بلا حركة إعراب) وتاء التأنيث تُنطق هاءً."""
    t = re.sub(r"^[^:]{1,20}:\s*", "", t)
    return re.sub(r"([\u0621-\u0652]+)(\s*[\u060C.!\u061F?:\u061B]|\s*$)", lambda m: _wq(m.group(1)) + m.group(2), t)

def gem(ln, d, dst):
    from gemini_tts import gemini_tts
    c = d["cast"][ln["who"]]
    style = ("بالفصحى، " + c["base"] + (("، " + ln["tone"]) if ln.get("tone") else "")
             + ". إلقاء بشري طبيعي فيه نفَس ووقفات قصيرة وتفاوت في السرعة لا آلي ولا منتظم، وعند الوقف في آخر الكلمة قبل الفاصلة والنقطة يكون الحرف الأخير ساكنًا بلا حركة إعراب، والتاء المربوطة تُنطق هاءً ساكنة")
    return gemini_tts(waqf(ln["text"]), c["voice"], style, str(dst))

async def main():
    for f in sorted(pathlib.Path("mirage/dialog").glob("*.json")):
        d = json.loads(f.read_text(encoding="utf8"))
        out = OUT / f.stem; out.mkdir(parents=True, exist_ok=True)
        stamp = out / "hashes.json"
        old = json.loads(stamp.read_text()) if stamp.exists() else {}
        for ln in d["lines"]:
            voice = ln.get("voice", d.get("voice", ""))
            h = hashlib.md5((ln["text"] + voice).encode()).hexdigest()
            dst = out / (ln["id"] + ".ogg")
            if dst.exists() and old.get(ln["id"]) == h: continue
            raw = out / (ln["id"] + ".mp3")
            if d.get("engine") == "gemini":
                c = d["cast"][ln["who"]]
                voice = "v2" + c["voice"] + ln.get("tone", "") + c["base"]
                h = hashlib.md5((ln["text"] + voice).encode()).hexdigest()
                if dst.exists() and old.get(ln["id"]) == h: continue
                raw = out / (ln["id"] + ".wav")
                used = "gemini:" + c["voice"] if gem(ln, d, raw) else None
            elif d.get("engine") == "lahajati":
                cfg = {**d["lahajati"], **ln.get("lahajati", {})}
                used = "lahajati" if lahajati(ln["text"], cfg, raw) else None
            else:
                used = await say(ln["text"], voice, d.get("fallback", "ar-SA-HamedNeural"), raw)
            if not used: print("✗", ln["id"]); continue
            af = ["-af", RADIO] if d.get("radio") else []
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw), *af, "-c:a", "libvorbis", "-q:a", "4", str(dst)], check=True)
            raw.unlink(); old[ln["id"]] = h
            print("✓", f.stem, ln["id"], used)
        stamp.write_text(json.dumps(old))

asyncio.run(main())
