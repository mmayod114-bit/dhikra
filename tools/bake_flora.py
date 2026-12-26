"""Bakes reviewed plant models into light game assets: one mesh, base at origin, real height, 512px textures."""
import glob, os, subprocess, sys, zipfile
import bpy, mathutils

# name: (sketchfab uid, release, height in metres, max triangles)
PICK = {
    "datepalm_a": ("02db9bbd8ed648a6b7aa4c7871fbe142", "mass-5", 3.2, 14000),
    "datepalm_b": ("18be79cb272f42aab63d2f816efcbf00", "mass-5", 2.6, 14000),
    "fanpalm_a": ("14b85df9232b46438998e0eb48e8c3f5", "mass-5", 7.0, 12000),
    "fanpalm_b": ("3a7986af93024e7c927369883e061851", "mass-5", 8.5, 12000),
    "fig_a": ("13cf76872d954c5a9184feea6dc5fd38", "mass-5", 1.6, 6000),
    "fig_b": ("910e43cf573d442685c4f3bc495a7e20", "mass-5", 1.3, 6000),
    "fern": ("0237b39ed63741c1a802d33811fdaaa8", "mass-5", 0.9, 5000),
    "shrub": ("0be2f8a77d5c4c119e3c0384c4d3ee55", "mass-5", 1.1, 5000),
    "tree": ("6bdc8e61d3c441af872d6fb3f20fd99b", "mass-6", 7.5, 16000),
}
CREDITS = {"datepalm_a": "PlantCatalog", "datepalm_b": "PlantCatalog", "fanpalm_a": "PlantCatalog", "fanpalm_b": "PlantCatalog",
           "fig_a": "PlantCatalog", "fig_b": "PlantCatalog", "fern": "patriciateal", "shrub": "Stuffin3D.com", "tree": "Sereib"}
repo = os.environ["GITHUB_REPOSITORY"]
out = os.path.abspath("mirage/assets/flora")
os.makedirs(out, exist_ok=True)


def gh(*a, **k):
    return subprocess.run(["gh", "api", *a], check=True, capture_output=True, **k).stdout


for name, (uid, tag, height, tris) in PICK.items():
    rid = gh(f"repos/{repo}/releases/tags/{tag}", "-q", ".id").decode().strip()
    url = gh("--paginate", f"repos/{repo}/releases/{rid}/assets?per_page=100", "-q", f'.[]|select(.name=="sk_{uid}.zip")|.url').decode().strip()
    with open(f"/tmp/{name}.zip", "wb") as fh:
        fh.write(gh(url, "-H", "Accept: application/octet-stream"))
    zipfile.ZipFile(f"/tmp/{name}.zip").extractall(f"/tmp/flora/{name}")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=sorted(glob.glob(f"/tmp/flora/{name}/**/*.gl*", recursive=True))[0])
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
    lo = mathutils.Vector([min(p[i] for p in v) for i in range(3)])
    hi = mathutils.Vector([max(p[i] for p in v) for i in range(3)])
    k = height / max(hi.z - lo.z, 1e-6)
    ob.data.transform(mathutils.Matrix.Scale(k, 4) @ mathutils.Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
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
    bpy.ops.export_scene.gltf(filepath=f"{out}/{name}.glb", export_format="GLB")
    print(name, n, "->", round(os.path.getsize(f"{out}/{name}.glb") / 1e6, 1), "MB")

with open(f"{out}/CREDITS.txt", "w") as fh:
    fh.write("Models from Sketchfab (CC BY / CC0):\n" + "".join(f"{n}: {a} - https://sketchfab.com/3d-models/{PICK[n][0]}\n" for n, a in CREDITS.items()))
