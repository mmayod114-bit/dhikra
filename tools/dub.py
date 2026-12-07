#!/usr/bin/env python3
"""دبلجة سيناريوهات اللعبة: mirage/dialog/*.json -> mirage/assets/audio/<ملف>/<id>.ogg
بدون مفاتيح: edge-tts (خدمة القراءة في Edge، مجانية وغير رسمية). مؤثر راديو اختياري عبر ffmpeg.
لا موسيقى؛ أصوات راديو فقط. يتخطى ما هو موجود (استئناف آمن). pip install edge-tts"""
import asyncio, json, pathlib, subprocess, hashlib
import edge_tts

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

async def main():
    for f in sorted(pathlib.Path("mirage/dialog").glob("*.json")):
        d = json.loads(f.read_text(encoding="utf8"))
        out = OUT / f.stem; out.mkdir(parents=True, exist_ok=True)
        stamp = out / "hashes.json"
        old = json.loads(stamp.read_text()) if stamp.exists() else {}
        for ln in d["lines"]:
            voice = ln.get("voice", d["voice"])
            h = hashlib.md5((ln["text"] + voice).encode()).hexdigest()
            dst = out / (ln["id"] + ".ogg")
            if dst.exists() and old.get(ln["id"]) == h: continue
            raw = out / (ln["id"] + ".mp3")
            used = await say(ln["text"], voice, d.get("fallback", "ar-SA-HamedNeural"), raw)
            if not used: print("✗", ln["id"]); continue
            af = ["-af", RADIO] if d.get("radio") else []
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw), *af, "-c:a", "libvorbis", "-q:a", "4", str(dst)], check=True)
            raw.unlink(); old[ln["id"]] = h
            print("✓", f.stem, ln["id"], used)
        stamp.write_text(json.dumps(old))

asyncio.run(main())
