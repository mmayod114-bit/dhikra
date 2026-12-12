#!/usr/bin/env python3
"""Gemini TTS: صوت عربي بأداء موجّه بوصف (مثل: بنبرة مركز قيادة عاجلة). المفتاح من GEMINI_KEY فقط.
استدعاء: gemini_tts(text, voice, style, out_path) -> bool ، والاختبار: python3 tools/gemini_tts.py"""
import time, base64, json, os, subprocess, sys, urllib.request, pathlib

MODELS = ("gemini-2.5-flash-preview-tts", "gemini-2.5-pro-preview-tts", "gemini-3.1-flash-tts-preview")

def _key():
    for n in ("GEMINI_KEY", "GEMINI_API_KEY", "GOOGLE_API_KEY"):
        v = os.environ.get(n, "").strip()
        if v: return v
    try:
        for n, v in json.loads(os.environ.get("ALL_SECRETS", "{}") or "{}").items():
            if "GEMINI" in n.upper() and v.strip(): return v.strip()
    except Exception: pass
    return ""

def _keys():
    ks = []
    try:
        for n, v in sorted(json.loads(os.environ.get("ALL_SECRETS", "{}") or "{}").items()):
            if "GEMINI" in n.upper() and v.strip() and v.strip() not in ks: ks.append(v.strip())
    except Exception: pass
    k0 = _key()
    if k0 and k0 not in ks: ks.insert(0, k0)
    return ks
_KI = [0]

def gemini_tts(text, voice, style, out):
    ks = _keys()
    if not ks: print("  لا مفتاح Gemini"); return False
    k = ks[_KI[0] % len(ks)]
    prompt = (style + ": " if style else "") + text
    body = {"contents": [{"parts": [{"text": prompt}]}],
            "generationConfig": {"responseModalities": ["AUDIO"],
                                 "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}}}}
    for m, attempt in [(m, a) for a in range(4) for m in MODELS[:1]] + [(m, 0) for m in MODELS[1:]]:
        req = urllib.request.Request(f"https://generativelanguage.googleapis.com/v1beta/models/{m}:generateContent?key={k}",
                                     json.dumps(body).encode(), {"Content-Type": "application/json"})
        try:
            r = json.load(urllib.request.urlopen(req, timeout=120))
            b = base64.b64decode(r["candidates"][0]["content"]["parts"][0]["inlineData"]["data"])
            pcm = pathlib.Path(str(out) + ".pcm"); pcm.write_bytes(b)
            try:
                subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", "24000", "-ac", "1", "-i", str(pcm), str(out)], check=True)
            except Exception:
                import wave
                with wave.open(str(out), "wb") as w:
                    w.setnchannels(1); w.setsampwidth(2); w.setframerate(24000); w.writeframes(b)
            pcm.unlink(); time.sleep(7); return True
        except Exception as e:
            print("  فشل", m, str(e)[:100])
            if "429" in str(e):
                _KI[0] += 1; k = ks[_KI[0] % len(ks)]
                time.sleep(8)
    time.sleep(1)
    return False

if __name__ == "__main__":
    T = "مرحبًا بكم في المركز. تحرّكوا بحذر، فالماء يرتفع، واصعدوا قبل أن يغمر الحيّ القديم."
    os.makedirs("samples", exist_ok=True)
    for v, st in (("Charon", "بالفصحى، بنبرة قائد مركز عمليات حازمة وعاجلة"), ("Kore", "بالفصحى، بنبرة مذيعة هادئة واثقة"),
                  ("Orus", "بالفصحى، بصوت راديو متوتر وسريع"), ("Puck", "بالفصحى، بحماس وتشويق")):
        print(v, gemini_tts(T, v, st, f"samples/gemini_{v}.wav"))
