import os, json, time, zipfile, io, urllib.request, urllib.parse, re
T = os.environ["SKETCHFAB_TOKEN"]
H = {"Authorization": "Token " + T, "User-Agent": "duroob/1.0"}
OUT = "godot_game/sk"
os.makedirs(OUT, exist_ok=True)
QUERIES = {
    "bookshelf": "wooden bookshelf", "chest": "wooden chest", "desk": "wooden writing desk",
    "table": "wooden table", "stool": "wooden stool", "carpet": "carpet rug",
    "lamp": "brass hanging lamp", "arch": "islamic arch", "column": "stone column",
    "door": "wooden door", "fountain": "stone fountain", "pot": "clay jar pot",
    "scrolls": "scroll manuscript", "pillar": "marble pillar", "window": "arched window",
}
BAD_WORDS = re.compile(r"horse|bird|animal|cat|dog|human|man|woman|girl|boy|character|skull|statue|face|head|bell|music|piano|guitar|violin|drum|cross|church|christmas|zodiac|plant|tree|flower|leaf|palm|dragon|lion|eagle|fish|skeleton|gun|weapon|sword|dice|casino|card", re.I)
BAD_CATS = {"animals-pets", "characters-creatures", "nature-plants", "people", "weapons-military", "food-drink"}
def get(u, raw=False):
    for i in range(5):
        try:
            r = urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=90)
            d = r.read()
            return d if raw else json.loads(d)
        except urllib.error.HTTPError as e:
            if e.code != 429 or i == 4:
                raise
            w = int(e.headers.get("Retry-After", "0") or 0)
            time.sleep(max(w, 30 * (i + 1)))
man = []
for key, q in QUERIES.items():
    got = 0
    for lic in ("cc0", "by"):
        if got >= 2:
            break
        u = "https://api.sketchfab.com/v3/search?" + urllib.parse.urlencode({"type": "models", "q": q, "downloadable": "true", "license": lic, "sort_by": "-likeCount", "count": 24, "max_face_count": 40000})
        try:
            res = get(u)["results"]
        except Exception as e:
            print("search fail", q, e); continue
        for m in res:
            if got >= 2:
                break
            name = m["name"]
            tags = " ".join(t["name"] for t in m.get("tags", []))
            cats = {re.sub(r"[^a-z]+", "-", (c.get("slug") or c.get("name", "")).lower()).strip("-") for c in m.get("categories", [])}
            if BAD_WORDS.search(name + " " + tags) or cats & BAD_CATS or m.get("isAgeRestricted"):
                continue
            time.sleep(8)
            try:
                dl = get("https://api.sketchfab.com/v3/models/%s/download" % m["uid"])
                url = (dl.get("gltf") or {}).get("url")
                if not url:
                    continue
                z = zipfile.ZipFile(io.BytesIO(get(url, True)))
                if sum(i.file_size for i in z.infolist()) > 12_000_000:
                    continue
                d = "%s/%s_%d" % (OUT, key, got)
                z.extractall(d)
            except Exception as e:
                print("dl fail", name, e); continue
            man.append({"dir": d, "name": name, "author": m["user"]["displayName"], "license": m["license"]["label"] if m.get("license") else lic, "url": m["viewerUrl"]})
            print("ok", d, name)
            got += 1
            time.sleep(20)
json.dump(man, open(OUT + "/manifest.json", "w"), ensure_ascii=False, indent=1)
open(OUT + "/CREDITS.txt", "w").write("\n".join("%s — %s by %s (%s) %s" % (x["dir"], x["name"], x["author"], x["license"], x["url"]) for x in man))
