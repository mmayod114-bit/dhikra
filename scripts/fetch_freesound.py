import os, re, json, subprocess, time, urllib.parse, urllib.request
KEY = os.environ["FREESOUND_KEY"]
BAD = re.compile(r"music|song|melod|piano|guitar|sing|chant|drum|violin|choir|bird|dog|cat|cow|horse|sheep|animal|laugh|cry|scream|crowd|people|child|baby|wind|storm|rain|thunder|gun|shot|explos|bomb|war|beat|loop|synth", re.I)
CATS = {"water": "water flowing fountain", "gear": "gears mechanism machine", "clock": "clock ticking mechanical",
        "door": "wooden door open close", "gate": "heavy iron gate", "step": "footsteps stone",
        "radio": "radio static tuning", "hum": "machine hum industrial", "pump": "pump steam machine",
        "lever": "lever switch mechanical", "bell": "brass bell"}
OUT = "godot_game/sfx"
os.makedirs(OUT, exist_ok=True)
man = json.load(open(OUT + "/manifest.json")) if os.path.exists(OUT + "/manifest.json") else {}
cr = open(OUT + "/CREDITS.txt", encoding="utf-8").read().splitlines() if os.path.exists(OUT + "/CREDITS.txt") else []
for cat, q in CATS.items():
    url = "https://freesound.org/apiv2/search/text/?" + urllib.parse.urlencode({
        "query": q, "token": KEY, "page_size": 30, "fields": "id,name,license,duration,previews,username,tags,url",
        "filter": 'license:"Creative Commons 0" duration:[1 TO 25]'})
    try:
        d = json.load(urllib.request.urlopen(url, timeout=60))
    except Exception as e:
        print("search fail", cat, e)
        continue
    got = 0
    for r in d.get("results", []):
        if got >= 4:
            break
        if BAD.search(r["name"] + " " + " ".join(r.get("tags", []))):
            continue
        raw = "/tmp/fs_%s.ogg" % cat
        try:
            open(raw, "wb").write(urllib.request.urlopen(r["previews"]["preview-hq-ogg"], timeout=60).read())
        except Exception as e:
            print("dl fail", r["name"], e)
            continue
        dst = "%s/%s_%d.ogg" % (OUT, cat, got)
        if subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-ac", "1", "-ar", "24000", "-c:a", "libvorbis", "-q:a", "3", dst]).returncode:
            continue
        cr.append("%s | %s | %s | CC0 | %s" % (os.path.basename(dst), r["name"], r["username"], r["url"]))
        man.setdefault(cat, []).append(os.path.basename(dst))
        got += 1
        print("ok", dst, r["name"])
        time.sleep(1)
open(OUT + "/CREDITS.txt", "w", encoding="utf-8").write("\n".join(cr) + "\n")
json.dump(man, open(OUT + "/manifest.json", "w"), ensure_ascii=False, indent=1)
