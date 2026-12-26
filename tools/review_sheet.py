"""Contact sheet of fetched plant models (releases mass-*) for review before adding to the game.
usage: python3 review_sheet.py pick   |   blender -b -P review_sheet.py -- render"""
import glob, json, os, re, subprocess, sys, zipfile

N = 24
WANT = re.compile(r"palm|shrub|bush|grass|fern|olive|fig|acacia|reed|leaves", re.I)
BAD = re.compile(r"animal|bird|insect|man\b|woman|people|person|character|skull|bone|grave|cross|temple|shrine|statue|christmas|cartoon|low.?poly|stylized|pixel|anime|toon|monster|mushroom|fairy|fantasy|pot\b", re.I)


def gh(*a):
    return subprocess.run(["gh", *a], capture_output=True, text=True, check=True).stdout


def pick():
    repo = os.environ["GITHUB_REPOSITORY"]
    os.makedirs("review", exist_ok=True)
    rows = []
    for tag in [f"mass-{i}" for i in range(6, 0, -1)]:
        rid = gh("api", f"repos/{repo}/releases/tags/{tag}", "-q", ".id").strip()
        names = gh("api", "--paginate", f"repos/{repo}/releases/{rid}/assets?per_page=100", "-q", ".[].name").split()
        for c in [n for n in names if n.startswith("catalog_")]:
            url = gh("api", "--paginate", f"repos/{repo}/releases/{rid}/assets?per_page=100", "-q", f'.[]|select(.name=="{c}")|.url').strip()
            raw = subprocess.run(["gh", "api", url, "-H", "Accept: application/octet-stream"], capture_output=True, check=True).stdout
            data = json.loads(raw)
            rows += data if isinstance(data, list) else data.get("rows", data.get("assets", []))
        good = [r for r in rows if r.get("source") == "sketchfab" and WANT.search(r.get("title", "")) and not BAD.search(r.get("title", "")) and 0.5 < r.get("sizeMB", 0) < 20]
        if len(good) >= N * 2:
            break
    seen, chosen, per = set(), [], {}
    for r in sorted(good, key=lambda r: (r.get("license") != "CC0", -r.get("sizeMB", 0))):
        kind = WANT.search(r["title"]).group(0).lower()
        if r["id"] in seen or per.get(kind, 0) >= 5:
            continue
        seen.add(r["id"]); per[kind] = per.get(kind, 0) + 1; chosen.append(r)
    out = []
    for r in chosen[:N]:
        z = f"sk_{r['id']}.zip"
        try:
            gh("release", "download", r["release"], "-R", repo, "-p", z, "-D", "review/zip", "--clobber")
        except subprocess.CalledProcessError:
            rid = gh("api", f"repos/{repo}/releases/tags/{r['release']}", "-q", ".id").strip()
            url = gh("api", "--paginate", f"repos/{repo}/releases/{rid}/assets?per_page=100", "-q", f'.[]|select(.name=="{z}")|.url').strip()
            with open(f"review/{z}", "wb") as fh:
                subprocess.run(["gh", "api", url, "-H", "Accept: application/octet-stream"], stdout=fh, check=True)
            os.makedirs("review/zip", exist_ok=True); os.replace(f"review/{z}", f"review/zip/{z}")
        d = f"review/m/{len(out):02d}"
        zipfile.ZipFile(f"review/zip/{z}").extractall(d)
        out.append(r)
    json.dump(out, open("review/chosen.json", "w"), ensure_ascii=False, indent=1)
    print("chosen", len(out))


def render():
    import bpy, mathutils
    for i, _ in enumerate(json.load(open("review/chosen.json"))):
        f = sorted(glob.glob(f"review/m/{i:02d}/**/*.gl*", recursive=True))
        if not f:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        try:
            bpy.ops.import_scene.gltf(filepath=f[0])
        except Exception as e:
            print("FAIL", i, e); continue
        pts = [o.matrix_world @ mathutils.Vector(c) for o in bpy.context.scene.objects if o.type == "MESH" for c in o.bound_box]
        if not pts:
            continue
        lo = mathutils.Vector([min(p[k] for p in pts) for k in range(3)])
        hi = mathutils.Vector([max(p[k] for p in pts) for k in range(3)])
        mid, r = (lo + hi) / 2, max(hi - lo) or 1
        sc = bpy.context.scene
        cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam)
        cam.location = mid + mathutils.Vector((r * 0.9, -r * 1.5, r * 0.45))
        cam.rotation_euler = (mid - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam.data.clip_end = r * 20; sc.camera = cam
        sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sc.collection.objects.link(sun)
        sun.data.energy = 3; sun.rotation_euler = (0.8, 0.3, 0.4)
        sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes = True
        bg = sc.world.node_tree.nodes["Background"]; bg.inputs[0].default_value = (0.5, 0.6, 0.75, 1); bg.inputs[1].default_value = 0.8
        sc.render.engine = "CYCLES"; sc.cycles.samples = 8
        sc.render.resolution_x = sc.render.resolution_y = 320
        sc.render.filepath = os.path.abspath(f"review/r{i:02d}.png")
        bpy.ops.render.render(write_still=True)


def sheet():
    from PIL import Image, ImageDraw
    rows = json.load(open("review/chosen.json"))
    im = Image.new("RGB", (320 * 6, 340 * ((len(rows) + 5) // 6)), (20, 20, 20))
    d = ImageDraw.Draw(im)
    for i, r in enumerate(rows):
        x, y = i % 6 * 320, i // 6 * 340
        p = f"review/r{i:02d}.png"
        if os.path.exists(p):
            im.paste(Image.open(p).convert("RGB"), (x, y))
        d.text((x + 6, y + 324), f"{i} {r['license']} {r['title'][:38].encode('ascii', 'ignore').decode()}", fill=(255, 255, 255))
    im.save("review/sheet.jpg", quality=85)


mode = sys.argv[-1]
{"pick": pick, "render": render, "sheet": sheet}[mode]()
