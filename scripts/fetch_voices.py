import os, re, json, subprocess, time, urllib.parse, urllib.request

OUT = "godot_game/sfx"
UA = {"User-Agent": "DuroobHikmaBot/1.0 (educational game)"}
os.makedirs(OUT, exist_ok=True)
man = json.load(open(OUT + "/manifest.json")) if os.path.exists(OUT + "/manifest.json") else {}
cr = open(OUT + "/CREDITS.txt", encoding="utf-8").read().splitlines() if os.path.exists(OUT + "/CREDITS.txt") else []
BAD = re.compile(r"music|song|nasheed|anasheed|nashid|\bcd\b|chant|instrument|drum|dua.*music", re.I)
OKL = re.compile(r"publicdomain|/zero/|licenses/by/|licenses/by-sa/", re.I)


def get(url, binary=False):
    req = urllib.request.Request(url, headers=UA)
    d = urllib.request.urlopen(req, timeout=120).read()
    return d if binary else json.loads(d)


def conv(src, dst, secs):
    return subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-t", str(secs), "-ac", "1", "-ar", "24000",
                           "-c:a", "libvorbis", "-q:a", "3", dst]).returncode == 0


def archive(cat, query, secs, want=3):
    got = 0
    q = '(%s) AND mediatype:audio' % query
    url = "https://archive.org/advancedsearch.php?" + urllib.parse.urlencode(
        {"q": q, "fl[]": ["identifier", "title", "licenseurl"], "rows": 40, "output": "json"}, doseq=True)
    try:
        docs = get(url)["response"]["docs"]
    except Exception as e:
        print("search fail", cat, e)
        return
    for dd in docs:
        if got >= want:
            break
        lic = str(dd.get("licenseurl", ""))
        title = str(dd.get("title", ""))
        if not OKL.search(lic) or BAD.search(title):
            continue
        try:
            meta = get("https://archive.org/metadata/" + dd["identifier"])
        except Exception as e:
            print("meta fail", e)
            continue
        files = [f for f in meta.get("files", []) if f.get("name", "").lower().endswith((".mp3", ".ogg", ".flac")) and 20000 < int(f.get("size", 0) or 0) < 25_000_000]
        if not files:
            continue
        f = files[0]
        raw = "/tmp/ia_%s" % cat
        try:
            open(raw, "wb").write(get("https://archive.org/download/%s/%s" % (dd["identifier"], urllib.parse.quote(f["name"])), True))
        except Exception as e:
            print("dl fail", e)
            continue
        dst = "%s/%s_%d.ogg" % (OUT, cat, got)
        if not conv(raw, dst, secs):
            continue
        cr.append("%s | %s | archive.org/%s | %s" % (os.path.basename(dst), title, dd["identifier"], lic))
        man.setdefault(cat, []).append(os.path.basename(dst))
        got += 1
        print("ok", dst, title, lic)
        time.sleep(2)


archive("adhan", 'title:(adhan OR azan OR "call to prayer")', 50)
archive("quran", 'title:(quran OR qur\'an OR recitation OR tilawa) AND language:(Arabic OR ara)', 75)

# Arabic speech via Piper (open-source TTS)
LINES = {
    "bc_hadith": "إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى.",
    "bc_notice": "إِلَى سُكَّانِ الْمَدِينَةِ: يُرْجَى الِالْتِزَامُ بِإِشَارَاتِ الْمُرُورِ، وَالسَّيْرِ عَلَى الْجَانِبِ الْأَيْمَنِ.",
    "bc_water": "تَنْبِيهٌ: ضَغْطُ الْمِيَاهِ فِي الشَّبَكَةِ الرَّئِيسِيَّةِ مُنْخَفِضٌ، وَيُرْجَى مُرَاجَعَةِ الْمَضَخَّاتِ.",
    "bc_time": "السَّاعَةُ الْآنَ تُشِيرُ إِلَى وَقْتِ الدَّرْسِ، فَلْيَتَوَجَّهْ طُلَّابُ الْعِلْمِ إِلَى الْقَاعَةِ الْكُبْرَى.",
}
try:
    base = "https://huggingface.co/rhasspy/piper-voices/resolve/main/ar/ar_JO/kareem/medium/ar_JO-kareem-medium"
    for ext in (".onnx", ".onnx.json"):
        open("/tmp/ar" + ext, "wb").write(get(base + ext + "?download=true", True))
    for k, t in LINES.items():
        open("/tmp/t.txt", "w", encoding="utf-8").write(t)
        r = subprocess.run("python3 -m piper -m /tmp/ar.onnx -f /tmp/%s.wav < /tmp/t.txt" % k, shell=True)
        if r.returncode == 0 and conv("/tmp/%s.wav" % k, "%s/%s.ogg" % (OUT, k), 30):
            cr.append("%s.ogg | Piper TTS ar_JO-kareem-medium (MIT/open voice) | generated" % k)
            man.setdefault("speech", []).append(k + ".ogg")
            print("ok", k)
except Exception as e:
    print("piper fail", e)

open(OUT + "/CREDITS.txt", "w", encoding="utf-8").write("\n".join(cr) + "\n")
json.dump(man, open(OUT + "/manifest.json", "w"), ensure_ascii=False, indent=1)
