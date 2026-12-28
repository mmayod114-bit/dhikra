"""ينمذج قطع منطقة التدريب (جدار تسلّق، حلقة خطّاف، صمام، منصة) ويصدّرها GLB. يحتاج bpy."""
import math, os, random
import numpy as np
import bpy, bmesh
from mathutils import Matrix, Vector

OUT = os.path.abspath("mirage/assets/props")
rng = random.Random(11)

def noise(n, seed):
    r = np.random.default_rng(seed); a = np.zeros((n, n))
    for s, w in ((4, .45), (16, .3), (64, .15), (n, .1)):
        g = r.random((s, s)); k = n // s
        g = np.kron(g, np.ones((k, k)))
        for ax in (0, 1):
            g = sum(np.roll(g, i, ax) for i in range(-k // 2, k // 2 + 1)) / (k // 2 * 2 + 1)
        a += g * w
    return a

def material(name, base, seed, kind, metal=0.0, rough=0.85):
    n = 512; t = noise(n, seed)
    shade = 0.55 + 0.9 * t
    if kind == "wood":
        y = np.linspace(0, 1, n)[:, None]
        shade *= 0.82 + 0.18 * np.sin(y * 150 + noise(n, seed + 1) * 22)
        shade[:, ::128] *= 0.45
    col = np.clip(np.array(base) * shade[..., None], 0, 1)
    if kind == "metal":
        patina = np.clip((noise(n, seed + 2) - 0.6) * 7, 0, 1)[..., None]
        col = col * (1 - patina) + np.array([0.16, 0.36, 0.31]) * patina
    img = bpy.data.images.new(name, n, n, alpha=True)
    img.pixels = np.dstack([col, np.ones((n, n))]).astype(np.float32).ravel()
    img.pack()
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    tx = m.node_tree.nodes.new("ShaderNodeTexImage"); tx.image = img
    m.node_tree.links.new(tx.outputs["Color"], b.inputs["Base Color"])
    return m

def finish(ob, mat, bevel=0.02, jitter=0.0):
    me = ob.data
    for v in me.vertices:
        v.co += Vector((rng.uniform(-jitter, jitter), rng.uniform(-jitter, jitter), rng.uniform(-jitter, jitter)))
    me.materials.clear(); me.materials.append(mat)
    if bevel:
        md = ob.modifiers.new("b", "BEVEL"); md.width = bevel; md.segments = 2; md.limit_method = "ANGLE"
        bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier="b")
    # إسقاط UV صندوقي بمقياس 1.5 م
    me = ob.data
    uv = me.uv_layers.active or me.uv_layers.new()
    for p in me.polygons:
        ax = max(range(3), key=lambda i: abs(p.normal[i]))
        a, b = [i for i in range(3) if i != ax]
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co + ob.location
            uv.data[li].uv = (co[a] / 1.5, co[b] / 1.5)

def box(c, s, mat, bevel=0.02, jitter=0.0, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c)
    ob = bpy.context.object
    ob.data.transform(Matrix.Diagonal((*s, 1)))
    if rot: ob.data.transform(rot)
    finish(ob, mat, bevel, jitter); return ob

def cyl(c, r, h, mat, rot=None, seg=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=r, depth=h, location=c)
    ob = bpy.context.object
    if rot: ob.data.transform(rot)
    finish(ob, mat, min(r * 0.15, 0.012)); return ob

def torus(c, R, r, mat, rot=None):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=36, minor_segments=10, location=c)
    ob = bpy.context.object
    if rot: ob.data.transform(rot)
    finish(ob, mat, 0); return ob

def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    ob = bpy.context.object
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    ob.name = name
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", export_image_format="JPEG")
    print("BAKED", name, round(os.path.getsize(f"{OUT}/{name}.glb") / 1e6, 2), "MB")

def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return (material("stone", (0.55, 0.45, 0.32), 1, "stone"), material("dark", (0.30, 0.24, 0.17), 2, "stone"),
            material("wood", (0.36, 0.22, 0.11), 3, "wood"), material("bronze", (0.55, 0.36, 0.14), 4, "metal", 0.6, 0.38))

os.makedirs(OUT, exist_ok=True)
# جدار التسلّق: 2.4×5 م، وجهه نحو -Y في Blender (= +Z في المحرك)، وقاعدته عند الأصل
stone, dark, wood, bronze = start()
box((0, 0.11, 2.5), (2.4, 0.1, 5.0), dark, 0)
z = 0.0; row = 0
while z < 4.99:
    h = min(rng.uniform(0.3, 0.45), 5.0 - z); x = -1.2
    while x < 1.19:
        w = min(rng.uniform(0.4, 0.8), 1.2 - x)
        if 1.2 - x - w < 0.2: w = 1.2 - x
        if abs(x + w / 2) > 0.14 + 0.1 * math.sin(row * 1.7) or w > 0.6:
            d = rng.uniform(0.09, 0.2)
            box((x + w / 2, 0.06 - d / 2, z + h / 2), (w - 0.035, d, h - 0.035), stone, 0.035, 0.012)
        x += w
    z += h; row += 1
for k in range(9):  # مقابض برونزية
    cyl((-0.55 if k % 2 else 0.55, -0.2, 0.7 + k * 0.48), 0.045, 0.34, bronze, Matrix.Rotation(math.pi / 2, 4, "Y"))
for zz in (1.6, 3.6):
    box((0, -0.13, zz), (2.55, 0.08, 0.14), wood, 0.02)
    for xx in (-1.15, 1.15): cyl((xx, -0.18, zz), 0.05, 0.05, bronze, Matrix.Rotation(math.pi / 2, 4, "X"))
box((0, -0.04, 5.08), (2.7, 0.45, 0.16), dark, 0.04, 0.01)
export("climb_wall")

# حلقة الخطّاف: مركز الحلقة عند الأصل
stone, dark, wood, bronze = start()
torus((0, 0, 0), 0.34, 0.055, bronze, Matrix.Rotation(math.pi / 2, 4, "X"))
torus((0, 0, 0.42), 0.11, 0.035, bronze, Matrix.Rotation(math.pi / 2, 4, "Y"))
box((0, 0, 0.68), (1.5, 0.22, 0.22), wood, 0.035)
cyl((0, 0, 0.55), 0.07, 0.12, bronze)
for x in (-0.6, -0.2, 0.2, 0.6): box((x, 0, 0.68), (0.07, 0.25, 0.25), bronze, 0.01)
export("grapple_ring")

# صمام الفيضان: القاعدة عند الأصل
stone, dark, wood, bronze = start()
box((0, 0, 0.08), (0.8, 0.8, 0.16), stone, 0.04, 0.008)
cyl((0, 0, 0.62), 0.11, 0.95, bronze)
for zz in (0.22, 0.98): torus((0, 0, zz), 0.13, 0.035, bronze)
cyl((0, 0, 1.0), 0.17, 0.26, bronze)
front = Matrix.Rotation(math.pi / 2, 4, "X")
cyl((0, -0.22, 1.0), 0.05, 0.3, bronze, front)
torus((0, -0.38, 1.0), 0.36, 0.04, bronze, front)
for k in range(3): cyl((0, -0.38, 1.0), 0.022, 0.7, bronze, Matrix.Rotation(k * math.pi / 3, 4, "Y"))
cyl((0, -0.4, 1.0), 0.07, 0.1, bronze, front)
cyl((0.45, 0, 0.5), 0.07, 0.6, bronze, Matrix.Rotation(math.pi / 2, 4, "Y"))
export("valve")

# منصة خشبية 3.2×3.2، سطحها العلوي عند الأصل
stone, dark, wood, bronze = start()
for i in range(10):
    box((-1.44 + i * 0.32, 0, -0.04 - rng.uniform(0, 0.012)), (0.3, 3.2, 0.08), wood, 0.014, 0.004)
for y in (-1.45, 0, 1.45):
    box((0, y, -0.16), (3.24, 0.22, 0.16), wood, 0.03)
    for x in (-1.5, 1.5): cyl((x, y, 0.01), 0.05, 0.03, bronze)
for x in (-1.62, 1.62): box((x, 0, -0.06), (0.07, 3.28, 0.14), bronze, 0.012)
export("platform")
