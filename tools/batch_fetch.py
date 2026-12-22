#!/usr/bin/env python3
"""Resumable batch downloader: Poly Haven (CC0) + Sketchfab (CC-BY/CC0) into GitHub release assets.
Batches run one after another; each file is uploaded as soon as it arrives; already-uploaded files are skipped.
Usage: batch_fetch.py [batch ...]   (default: all). Env: GH_TOKEN, SKETCHFAB_TOKEN."""
import io, json, os, re, subprocess, sys, time, zipfile, urllib.request, urllib.parse, urllib.error

# name: (Poly Haven regex on id/tags/categories, Sketchfab queries)
BATCHES = {
    "houses":  (r"door|window|shutter|facade|brick|roof|stairs|gate|fence|wall_", ["adobe house", "desert house", "mud brick house", "medieval house", "stone house", "middle eastern building"]),
    "market":  (r"barrel|crate|basket|sack|jug|vase|pot_|_pot|cart|lantern|bucket|jar", ["market stall", "bazaar", "arabian market", "merchant cart", "pottery jars", "wooden crates"]),
    "interior": (r"table|chair|stool|shelf|bench|cabinet|chest|rug|carpet|bed", ["medieval furniture", "old wooden table", "storage shelf"]),
    "ruins":   (r"ruin|column|pillar|arch|stone_", ["ancient ruins", "stone archway", "ruined wall", "modular dungeon"]),
    "caves":   (r"cliff|rock|boulder|mountain", ["cave", "cave entrance", "tunnel", "cliff", "stone entrance"]),
    "nature":  (r"tree|trunk|stump|bush|shrub|grass|dead_", ["palm tree", "desert plants", "dead tree"]),
}
# the game forbids living beings, statues, music, alcohol
BAN = re.compile(r"\b(skull|skeleton|bones?|human|character|animal|dragon|person|people|man|men|woman|women|girl|boy|zombie|monster|creature|statues?|figures?|figurine|buddha|sculpture|bust|idol|deity|horse|camel|donkey|dog|cat|bird|fish|guitar|drums?|piano|violin|flute|oud|music\w*|instrument|wine|beer|liquor|whisk\w*|cross|church|shrine|temple|digimon|quake|spaceship|sci-?fi|goat|boc|cap de|chess|synagog\w*|synagoga|altar|crypt|mosque|chapel|alien|aladdin|agrabah|carnival|sword|shield|blade|harpoon|gun|rifle|military|weapons?|knife|sceptre|credit card|dartboard|football)\b", re.I)
PH_PER, SK_PER, MAX_MB = 14, 3, 60
# rejected ids: never fetch again
BLOCK = {"43246b1645584eada1409a2908b7ba09", "f8d95e9ae0324e69b257a5e50adeca0e", "105c85f4668245208fe71cac4861cf8c", "31f2e88017574702bb2c1c1e286dc747", "65cc5d4d9e454486a5d0b1aed09d0caf", "040977361f1a412195b3fc8b17808332", "189d92da96e147e0924c0c0dc5e17d3f", "273090b5f60f4681a5b7f35af19b0a5b", "2e5778e55de141519b30892609120645", "46823a4f35a14733afb4f6ecfa70a539", "4efb5f99eaf94398a6ef9fa65b91c59d", "8b81c25af4e048a19c86db399c7c0395", "90219f1b776a42218f2441ca9f3f04c1", "95d4e2a916a248c78dcd75f2e8800321", "9b2c5e718b714964afb8482cc702d386", "a82890cdeb9f4032aba416547711a3d2", "b6f8415ea5d44bc8afb32bcea1676dbb", "bb006373e3014522b9014c65c42f2498", "cb526b7ea56e43e5b93093967726ec7f", "d717a761393a4a61b6d00139f4f2b093", "dcc3c49d4dca42228c4eec2c33521bbf", "e5ebe1c2c0ae456fb1ae02cfc0d6989a", "chess_set"}
TOK = os.environ.get("SKETCHFAB_TOKEN", "")

def get(url, auth=False):
    h = {"User-Agent": "mirage-bake"}
    if auth: h["Authorization"] = "Token " + TOK
    return urllib.request.urlopen(urllib.request.Request(url, headers=h), timeout=120)

def gh(*a):
    return subprocess.run(["gh", *a], capture_output=True, text=True)

def release(tag):
    if gh("release", "view", tag).returncode:
        gh("release", "create", tag, "-t", tag, "-n", "game assets")
    r = gh("release", "view", tag, "--json", "assets", "-q", ".assets[].name")
    return set(r.stdout.split())

def upload(tag, path, have):
    r = gh("release", "upload", tag, path, "--clobber")
    if r.returncode:
        print("UPLOAD_FAIL", os.path.basename(path), r.stderr[:100]); return False
    have.add(os.path.basename(path)); return True

def polyhaven(batch, rx, have, assets, rows):
    hits = sorted((k for k, v in assets.items()
                   if re.search(rx, " ".join([k] + v.get("tags", []) + v.get("categories", [])), re.I)
                   and not BAN.search(k.replace("_", " ") + " " + " ".join(v.get("tags", [])))),
                  key=lambda k: -assets[k].get("download_count", 0))
    n = 0
    for k in hits:
        if n >= PH_PER: break
        if k in BLOCK or f"{k}.zip" in have:
            continue
        try:
            f = json.load(get(f"https://api.polyhaven.com/files/{k}"))["gltf"]
            g = (f.get("2k") or f.get("1k"))["gltf"]
            path = f"out/{k}.zip"
            with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
                z.writestr(f"{k}.gltf", get(g["url"]).read())
                for rel, inc in g.get("include", {}).items():
                    z.writestr(rel, get(inc["url"]).read())
            if upload("assetsph", path, have):
                n += 1
                rows.append({"id": k, "title": assets[k].get("name", k), "category": batch, "license": "CC0",
                             "source": "polyhaven", "sizeMB": round(os.path.getsize(path) / 1e6, 1), "formats": ["glTF"]})
                print("OK ph", batch, k)
            os.remove(path)
        except Exception as e:
            print("FAIL ph", k, str(e)[:80])

class Limited(Exception):
    pass

def sk_call(url, auth=False):
    for wait in (90, 240, 600, None):
        try:
            return json.load(get(url, auth))
        except urllib.error.HTTPError as e:
            if e.code != 429: raise
            if wait is None: raise Limited()
            ra = e.headers.get("Retry-After", "")
            s = min(int(ra), 900) if ra.isdigit() else wait
            print("RATE_LIMIT wait", s, flush=True); time.sleep(s)

def sketchfab(batch, queries, have, rows):
    for q in queries:
        p = urllib.parse.urlencode({"type": "models", "q": q, "downloadable": "true", "license": "by", "sort_by": "-likeCount",
                                    "archives_max_face_count": 100000, "archives_flag": "gltf", "count": 40})
        n = 0
        for m in sk_call("https://api.sketchfab.com/v3/search?" + p).get("results", []):
            if n >= SK_PER: break
            text = m["name"] + " " + " ".join(t.get("name", "") for t in m.get("tags", []))
            if BAN.search(text) or m.get("isAgeRestricted") or m["uid"] in BLOCK:
                continue
            uid = m["uid"]
            if f"sk_{uid}.zip" in have:
                n += 1; continue
            try:
                d = sk_call(f"https://api.sketchfab.com/v3/models/{uid}/download", True)["gltf"]
                if d.get("size", 0) > MAX_MB * 1e6:
                    continue
                path = f"out/sk_{uid}.zip"
                with open(path, "wb") as fh:
                    fh.write(get(d["url"]).read())
                if upload("assetssk", path, have):
                    n += 1
                    rows.append({"id": uid, "title": m["name"], "category": batch, "license": "CC-BY", "source": "sketchfab",
                                 "author": m.get("user", {}).get("displayName", ""), "url": m.get("viewerUrl"),
                                 "sizeMB": round(os.path.getsize(path) / 1e6, 1), "formats": ["glTF"]})
                    print("OK sk", batch, "|", m["name"])
                os.remove(path)
                time.sleep(8)
            except Limited:
                raise
            except Exception as e:
                print("FAIL sk", m["name"], str(e)[:80])
        time.sleep(5)

def save_catalog(rows):
    """Merge into assetssk/catalog.json (credits + library listing)."""
    old = []
    if gh("release", "download", "assetssk", "-p", "catalog.json", "-D", "cat", "--clobber").returncode == 0:
        old = json.load(open("cat/catalog.json", encoding="utf-8"))
    d = {r["id"]: r for r in old + rows if r["id"] not in BLOCK}
    os.makedirs("cat", exist_ok=True)
    json.dump(list(d.values()), open("cat/catalog.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    gh("release", "upload", "assetssk", "cat/catalog.json", "--clobber")

def main():
    os.makedirs("out", exist_ok=True)
    names = [a for a in sys.argv[1:] if a in BATCHES] or list(BATCHES)
    ph_have, sk_have = release("assetsph"), release("assetssk")
    assets = json.load(get("https://api.polyhaven.com/assets?t=models"))
    sk_on = bool(TOK)
    for b in names:
        rx, queries = BATCHES[b]
        rows = []
        print("BATCH_START", b, flush=True)
        polyhaven(b, rx, ph_have, assets, rows)
        if sk_on:
            try:
                sketchfab(b, queries, sk_have, rows)
            except Limited:
                sk_on = False
                print("SKETCHFAB_STOPPED rate limit; rerun later to resume at batch", b)
            except Exception as e:
                print("SKETCHFAB_ERROR", b, str(e)[:100])
        save_catalog(rows)
        print("BATCH_DONE", b, len(rows), flush=True)

main()
