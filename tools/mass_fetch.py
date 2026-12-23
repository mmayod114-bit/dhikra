#!/usr/bin/env python3
"""Mass asset fetch in batches (Poly Haven models+textures, then Sketchfab CC-BY/CC0) into releases mass-1, mass-2...
Resumable: anything already in any release is skipped. Stops before the job limit; the workflow restarts it.
Writes "DONE=1" to $GITHUB_OUTPUT when nothing is left."""
import importlib.util, json, os, re, sys, time, zipfile, urllib.parse

spec = importlib.util.spec_from_file_location("bf", os.path.join(os.path.dirname(os.path.abspath(__file__)), "batch_fetch.py"))
src = open(spec.origin, encoding="utf-8").read().rsplit("\nmain()", 1)[0]  # reuse helpers without running its main
bf = importlib.util.module_from_spec(spec); exec(compile(src, spec.origin, "exec"), bf.__dict__)

TARGET, BATCH, PER_RELEASE, MINUTES, MAX_MB, PER_QUERY = 9500, 100, 950, 150, 60, 150
TEX_RX = r"wood|bark|plank|brick|plaster|sand|ground|rock|stone|soil|mud|gravel|grass|forest|leaf|moss|roof|tile|metal|concrete|wall|floor|fabric|cobble"
QUERIES = ["palm tree", "olive tree", "tree", "dead tree", "tree stump", "wooden log", "bush", "shrub", "grass clump", "cactus", "succulent", "flower plant",
 "reeds", "vine plant", "desert plant", "hand tools", "old tools", "blacksmith tools", "farming tools", "carpentry tools", "workbench", "anvil", "shovel",
 "pickaxe", "rope", "ladder", "wheelbarrow", "wooden cart", "barrel", "crate", "sack", "basket", "clay pot", "amphora", "lantern", "torch", "bucket",
 "adobe house", "desert house", "mud house", "medieval house", "stone house", "hut", "market stall", "bazaar stall", "tent", "arabian building",
 "watchtower", "stone wall", "city wall", "gate", "wooden door", "window frame", "stairs", "wooden bridge", "well", "windmill", "watermill", "dock pier",
 "warehouse", "workshop building", "ruins", "ancient columns", "archway", "modular dungeon", "cave", "cave entrance", "tunnel", "mine", "cliff",
 "rock formation", "boulder", "stone pack", "rock arch", "canyon", "wooden boat", "fence", "scaffolding", "industrial pipes", "gears", "machinery parts",
 "solar panel", "generator", "cable spool", "metal container", "scrap metal", "water tank", "furniture", "wooden table", "shelf", "carpet", "cushion"]
START = time.time()

def over():
    return time.time() - START > MINUTES * 60

def all_assets():
    """names in every release (REST, paginated)."""
    r = bf.gh("api", "--paginate", f"repos/{os.environ['GITHUB_REPOSITORY']}/releases", "--jq", ".[]|[.tag_name,.id]|@tsv")
    have, count = set(), {}
    for line in r.stdout.split("\n"):
        if not line.strip(): continue
        tag, rid = line.split("\t")
        a = bf.gh("api", "--paginate", f"repos/{os.environ['GITHUB_REPOSITORY']}/releases/{rid}/assets?per_page=100", "--jq", ".[].name")
        names = a.stdout.split()
        have |= set(names); count[tag] = len(names)
    return have, count

have, count = all_assets()
got = 0
rows = []
made = set(count)

def total():
    return sum(1 for n in have if n.endswith(".zip"))

def target_tag():
    i = 1
    while count.get(f"mass-{i}", 0) >= PER_RELEASE: i += 1
    tag = f"mass-{i}"
    if tag not in made:
        bf.release(tag); made.add(tag)
    return tag

def flush():
    global rows
    if not rows: return
    tag = target_tag()
    name = f"out/catalog_{int(time.time())}.json"
    json.dump(rows, open(name, "w", encoding="utf-8"), ensure_ascii=False)
    bf.gh("release", "upload", tag, name, "--clobber")
    print("BATCH_DONE", len(rows), "total_zips", total(), flush=True)
    rows = []

def put(path, row):
    global got
    tag = target_tag()
    if not bf.upload(tag, path, have): os.remove(path); return
    count[tag] = count.get(tag, 0) + 1
    row["release"] = tag; row["sizeMB"] = round(os.path.getsize(path) / 1e6, 1)
    os.remove(path); rows.append(row); got += 1
    if len(rows) >= BATCH: flush()

def polyhaven(kind):
    assets = json.load(bf.get(f"https://api.polyhaven.com/assets?t={kind}"))
    for k, v in sorted(assets.items(), key=lambda kv: -kv[1].get("download_count", 0)):
        if over(): return False
        words = " ".join([k.replace("_", " ")] + v.get("tags", []))
        zname = f"{k}.zip" if kind == "models" else f"tx_{k}.zip"
        if zname in have or k in bf.BLOCK or bf.BAN.search(words): continue
        if kind == "textures" and not re.search(TEX_RX, words + " " + " ".join(v.get("categories", [])), re.I): continue
        try:
            f = json.load(bf.get(f"https://api.polyhaven.com/files/{k}"))
            path = f"out/{zname}"
            with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
                if kind == "models":
                    g = f["gltf"]; g = (g.get("1k") or g.get("2k"))["gltf"]
                    z.writestr(f"{k}.gltf", bf.get(g["url"]).read())
                    for rel, inc in g.get("include", {}).items():
                        z.writestr(rel, bf.get(inc["url"]).read())
                else:
                    for key, out in (("Diffuse", "albedo"), ("nor_gl", "normal"), ("Rough", "rough")):
                        m = f.get(key, {}).get("2k", {}).get("jpg")
                        if m: z.writestr(f"{out}.jpg", bf.get(m["url"]).read())
            put(path, {"id": k, "title": v.get("name", k), "category": kind, "license": "CC0", "source": "polyhaven", "tags": v.get("tags", [])[:8]})
        except Exception as e:
            print("FAIL ph", k, str(e)[:80])
    return True

def sketchfab():
    if not bf.TOK: print("NO_TOKEN"); return True
    for q in QUERIES:
        for lic in ("by", "cc0"):
            url = "https://api.sketchfab.com/v3/search?" + urllib.parse.urlencode({"type": "models", "q": q, "downloadable": "true", "license": lic,
                  "sort_by": "-likeCount", "archives_max_face_count": 100000, "archives_flag": "gltf", "count": 24})
            n = 0
            while url and n < PER_QUERY:
                if over(): return False
                page = bf.sk_call(url)
                url = page.get("next")
                for m in page.get("results", []):
                    if n >= PER_QUERY or over() or total() >= TARGET: break
                    uid = m["uid"]
                    if f"sk_{uid}.zip" in have: n += 1; continue
                    words = m["name"] + " " + " ".join(t.get("name", "") for t in m.get("tags", []))
                    if uid in bf.BLOCK or m.get("isAgeRestricted") or bf.BAN.search(words): continue
                    try:
                        d = bf.sk_call(f"https://api.sketchfab.com/v3/models/{uid}/download", True)["gltf"]
                        if d.get("size", 0) > MAX_MB * 1e6: continue
                        path = f"out/sk_{uid}.zip"
                        with open(path, "wb") as fh: fh.write(bf.get(d["url"]).read())
                        put(path, {"id": uid, "title": m["name"], "category": q, "license": lic.upper(), "source": "sketchfab",
                                   "author": m.get("user", {}).get("displayName", ""), "url": m.get("viewerUrl")})
                        n += 1; time.sleep(3)
                    except bf.Limited:
                        raise
                    except Exception as e:
                        print("FAIL sk", uid, str(e)[:80])
                if total() >= TARGET: return True
                time.sleep(3)
    return True

def ambientcg():
    off = 0
    while total() < TARGET:
        if over(): return False
        page = json.load(bf.get("https://ambientcg.com/api/v2/full_json?" + urllib.parse.urlencode(
            {"type": "Material", "limit": 100, "offset": off, "sort": "Popular", "include": "downloadData,tagData"})))
        items = page.get("foundAssets", [])
        if not items: return True
        off += len(items)
        for a in items:
            if over(): return False
            k = a["assetId"]; zname = f"acg_{k}.zip"
            if zname in have or bf.BAN.search(k + " " + " ".join(a.get("tags", []))): continue
            try:
                dls = a["downloadFolders"]["default"]["downloadFiletypeCategories"]["zip"]["downloads"]
                d = next(x for x in dls if x["attribute"] == "1K-JPG")
                path = f"out/{zname}"
                with open(path, "wb") as fh: fh.write(bf.get(d.get("downloadLink") or d["fullDownloadPath"]).read())
                put(path, {"id": k, "title": k, "category": "textures", "license": "CC0", "source": "ambientcg"})
            except Exception as e:
                print("FAIL acg", k, str(e)[:80])
    return True

os.makedirs("out", exist_ok=True)
done = False
try:
    a = polyhaven("models"); b = a and polyhaven("textures") and ambientcg(); c = b and sketchfab()
    done = bool(c) or total() >= TARGET
except bf.Limited:
    print("RATE_LIMITED: next scheduled run resumes")
finally:
    flush()
print("RUN_END new", got, "total_zips", total(), "done", done)
if os.environ.get("GITHUB_OUTPUT"):
    open(os.environ["GITHUB_OUTPUT"], "a").write(f"done={int(done)}\nnew={got}\n")
