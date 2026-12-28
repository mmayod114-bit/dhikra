"""يخبز نماذج مقبولة من فرز الفريق إلى GLB خفيف (قاعدة عند الأصل، ارتفاع حقيقي، خامات 512). يحتاج bpy."""
import glob, io, json, os, subprocess, zipfile, tempfile, shutil
import bpy, mathutils

REPO = os.environ.get("GITHUB_REPOSITORY", "mmayod114-bit/dhikra")
OUT = os.path.abspath("mirage/assets/props")
# الاسم: (المعرّف، الارتفاع بالمتر، أقصى مثلثات)
PICK = {
    "crate": ("c63a9649475e4fb98ba8ac467a59bddf", 0.8, 800),
    "barrel": ("ea299782352449ada97dd55e5f621d14", 1.0, 1500),
    "wood": ("c2052f1c6dc54fc9ad964073edfd06ce", 0.9, 3000),
    "grass": ("d1484537470441b999d37077aeb9b47a", 0.5, 600),
    "tuft": ("b94f24eee3254dbfb119baa307681c8b", 0.5, 600),
}

def gh(*a):
    return subprocess.run(["gh", "api", *a], check=True, capture_output=True).stdout

def index():
    urls = {}
    for r in json.loads(gh(f"repos/{REPO}/releases?per_page=50")):
        if not r["tag_name"].startswith("mass-"):
            continue
        for page in range(1, 11):
            a = json.loads(gh(f"repos/{REPO}/releases/{r['id']}/assets?per_page=100&page={page}"))
            urls.update({x["name"]: x["url"] for x in a})
            if len(a) < 100:
                break
    return urls

def bake(name, src, height, tris):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        w = o.matrix_world.copy()
        o.parent = None
        o.data = o.data.copy()
        o.data.transform(w)
        o.matrix_world = mathutils.Matrix()
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    v = [p.co for p in ob.data.vertices]
    lo = [min(p[i] for p in v) for i in range(3)]
    hi = [max(p[i] for p in v) for i in range(3)]
    k = height / max(hi[2] - lo[2], 1e-6)
    ob.data.transform(mathutils.Matrix.Scale(k, 4) @ mathutils.Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])))
    n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if n > tris:
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = tris / n
        bpy.ops.object.modifier_apply(modifier="d")
    for img in bpy.data.images:
        if max(img.size) > 512:
            s = 512 / max(img.size)
            img.scale(int(img.size[0] * s), int(img.size[1] * s))
            img.pack()
    ob.name = name
    for o in list(bpy.context.scene.objects):
        if o != ob:
            bpy.data.objects.remove(o)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB")
    wide = k * max(hi[0] - lo[0], hi[1] - lo[1])
    print("BAKED", name, n, "->", round(os.path.getsize(f"{OUT}/{name}.glb") / 1e6, 2), "MB width", round(wide, 1))

os.makedirs(OUT, exist_ok=True)
urls, credits = index(), []
for name, (uid, h, t) in PICK.items():
    d = tempfile.mkdtemp()
    try:
        z = zipfile.ZipFile(io.BytesIO(gh(urls[f"sk_{uid}.zip"], "-H", "Accept: application/octet-stream")))
        z.extractall(d)
        bake(name, sorted(glob.glob(f"{d}/**/*.gl*", recursive=True))[0], h, t)
        lic = glob.glob(f"{d}/**/license.txt", recursive=True)
        info = " ".join(open(lic[0]).read().split()) if lic else f"https://sketchfab.com/3d-models/{uid}"
        credits.append(f"{name}: {info}")
    except Exception as e:
        print("FAIL", name, repr(e)[:200])
    shutil.rmtree(d, ignore_errors=True)
open(f"{OUT}/CREDITS.txt", "w").write("\n".join(credits) + "\n")
