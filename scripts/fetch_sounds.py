import os, re, json, subprocess, sys, time, urllib.parse, urllib.request

API = "https://commons.wikimedia.org/w/api.php"
UA = {"User-Agent": "DuroobHikmaBot/1.0 (educational game; contact via GitHub mmayod114-bit)"}
OK_LIC = re.compile(r"^(cc0|public domain|pd|cc[- ]by(-sa)?[- ]?\d?\.?\d?|cc by|cc by-sa)", re.I)
BAD = re.compile(r"music|song|melod|piano|guitar|sing|chant|nasheed|drum|violin|choir|orchestra|bird|dog|cat\b|cow|horse|sheep|animal|human|voice of|laugh|cry|scream|crowd|people|child|baby|wind|storm|rain|thunder|sex|gun|shot|explos|bomb|war", re.I)

CATS = {
    "water": ["flowing water", "stream water", "water fountain", "water pump"],
    "gear": ["gears mechanism", "machine hum", "clock ticking", "clock mechanism", "steam engine", "pump machine"],
    "door": ["wooden door open", "door creak", "door closing", "key lock", "iron gate"],
    "step": ["footsteps stone", "footsteps gravel", "footsteps wood"],
    "radio": ["radio static", "radio tuning", "shortwave radio"],
    "adhan": ["adhan", "azan call to prayer"],
    "quran": ["Quran recitation", "Surah recitation", "Tilawat"],
    "speech": ["Arabic speech spoken", "Arabic hadith reading"],
}
OUT = "godot_game/sfx"
os.makedirs(OUT, exist_ok=True)
credits = []
manifest = {}


def api(params):
    url = API + "?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers=UA)
    return json.load(urllib.request.urlopen(req, timeout=60))


def clean(s):
    return re.sub(r"<[^>]+>", "", s or "").strip()


for cat, terms in CATS.items():
    got = 0
    for term in terms:
        if got >= 3:
            break
        try:
            d = api({"action": "query", "format": "json", "generator": "search", "gsrnamespace": 6,
                     "gsrsearch": term + " filetype:audio", "gsrlimit": 15, "prop": "imageinfo",
                     "iiprop": "url|size|mime|extmetadata"})
        except Exception as e:
            print("api fail", term, e)
            continue
        for pg in (d.get("query", {}).get("pages", {})).values():
            if got >= 3:
                break
            ii = (pg.get("imageinfo") or [{}])[0]
            title = pg.get("title", "")
            meta = ii.get("extmetadata", {})
            lic = clean(meta.get("LicenseShortName", {}).get("value"))
            if not ii.get("url") or not OK_LIC.match(lic):
                continue
            if BAD.search(title) or BAD.search(clean(meta.get("ImageDescription", {}).get("value"))[:200]):
                continue
            if ii.get("size", 0) > 6_000_000 or not ii.get("mime", "").startswith(("audio", "application/ogg")):
                continue
            raw = "/tmp/raw_%s_%d" % (cat, got)
            okd = False
            for wait in (6, 20, 45):
                time.sleep(wait)
                try:
                    req = urllib.request.Request(ii["url"], headers=UA)
                    open(raw, "wb").write(urllib.request.urlopen(req, timeout=120).read())
                    okd = True
                    break
                except Exception as e:
                    print("dl fail", title, str(e)[:40])
            if not okd:
                continue
            dst = "%s/%s_%d.ogg" % (OUT, cat, got)
            secs = "60" if cat in ("quran", "adhan", "speech") else "25"
            r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-t", secs, "-ac", "1", "-ar", "24000",
                                "-c:a", "libvorbis", "-q:a", "3", dst])
            if r.returncode != 0 or not os.path.exists(dst):
                continue
            credits.append("%s | %s | %s | %s | %s" % (os.path.basename(dst), title, clean(meta.get("Artist", {}).get("value"))[:80], lic, ii.get("descriptionurl", "")))
            manifest.setdefault(cat, []).append(os.path.basename(dst))
            got += 1
            print("ok", dst, title, lic)
            time.sleep(0.5)
open(OUT + "/CREDITS.txt", "w", encoding="utf-8").write("\n".join(credits) + "\n")
json.dump(manifest, open(OUT + "/manifest.json", "w"), ensure_ascii=False, indent=1)
print(json.dumps({k: len(v) for k, v in manifest.items()}))
