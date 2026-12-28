"""كتلة حيّ 18×18 (أدراج، قوس، جسر، أسطح متدرجة). المقاييس من دليل التصميم. يحتاج bpy."""
import math, os, random
import bpy, bmesh
from mathutils import Matrix, Vector

OUT = os.path.abspath("mirage/assets/props")
# اسم الخامة يطابقه compound.gd بخامة Poly Haven؛ اللون هنا احتياطي
COL = {"plaster": (0.72, 0.56, 0.37), "ochre": (0.62, 0.40, 0.22), "stone": (0.45, 0.36, 0.26),
       "wood": (0.23, 0.13, 0.06), "cloth": (0.45, 0.09, 0.06), "teal": (0.05, 0.27, 0.27), "tile": (0.55, 0.25, 0.12), "dark": (0.02, 0.015, 0.012)}

def mat(n):
    m = bpy.data.materials.get(n)
    if m is None:
        m = bpy.data.materials.new(n); m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*COL[n], 1); b.inputs["Roughness"].default_value = 0.85
    return m

def mesh(name, verts, faces, m=None, bevel=0.0):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES", profile=0.5)
    uv = bm.loops.layers.uv.new()
    for f in bm.faces:
        ax = max(range(3), key=lambda i: abs(f.normal[i])); a, b = [i for i in range(3) if i != ax]
        for l in f.loops:
            l[uv].uv = (l.vert.co[a], l.vert.co[b])
    bm.to_mesh(me); bm.free()
    if m: me.materials.append(mat(m))
    return ob

QUADS = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]

def box(x0, x1, y0, y1, z0, z1, m, bevel=0.04, col=False):
    v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    mesh("v", v, QUADS, m, bevel)
    if col: mesh("c-colonly", v, QUADS)

def stair(x0, x1, y0, y1, z0, z1):
    """درج يصعد من x0 إلى x1؛ قائمة 0.2 م، وتصادمه منحدر"""
    n = max(1, round((z1 - z0) / 0.2)); dx = (x1 - x0) / n; dz = (z1 - z0) / n
    for i in range(n):
        a, b = sorted((x0 + dx * i, x0 + dx * (i + 1)))
        box(a, b, y0, y1, z0, z0 + dz * (i + 1), "stone", 0.015)
    mesh("c-colonly", [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y1, z0), (x1, y1, z0), (x1, y1, z1)],
         [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (0, 2, 5, 3)])

def window(axis, at, c, z, sign):
    """نافذة بإطار ومشربية على وجه عمودي على المحور axis عند الإحداثي at"""
    def b(du0, du1, z0, z1, d0, d1, m):
        a, e = sorted((at + sign * d0, at + sign * d1))
        if axis == "x": box(a, e, c + du0, c + du1, z + z0, z + z1, m, 0.01)
        else: box(c + du0, c + du1, a, e, z + z0, z + z1, m, 0.01)
    b(-0.55, 0.55, 0, 1.4, -0.02, 0.03, "dark")
    for u in (-0.62, 0.52): b(u, u + 0.1, -0.05, 1.45, 0, 0.14, "wood")
    b(-0.75, 0.75, -0.16, -0.04, 0, 0.26, "stone"); b(-0.72, 0.72, 1.42, 1.58, 0, 0.2, "wood")
    for k in range(5): b(-0.44 + k * 0.21, -0.40 + k * 0.21, 0, 1.4, 0.05, 0.09, "teal")
    for k in range(3): b(-0.55, 0.55, 0.3 + k * 0.38, 0.34 + k * 0.38, 0.05, 0.09, "teal")

def parapet(x0, x1, y0, y1, z, gaps=()):
    """حاجز سطح مع فتحات (الضلع، من، إلى)"""
    for side in "nswe":
        lo, hi = (x0, x1) if side in "ns" else (y0, y1)
        cuts = sorted((a, b) for s, a, b in gaps if s == side)
        p = lo
        for a, b in cuts + [(hi, hi)]:
            if a - p > 0.1:
                if side == "s": box(p, a, y0, y0 + 0.22, z, z + 0.55, "stone", 0.04, True)
                if side == "n": box(p, a, y1 - 0.22, y1, z, z + 0.55, "stone", 0.04, True)
                if side == "w": box(x0, x0 + 0.22, p, a, z, z + 0.55, "stone", 0.04, True)
                if side == "e": box(x1 - 0.22, x1, p, a, z, z + 0.55, "stone", 0.04, True)
            p = max(p, b)

def house(x0, x1, y0, y1, h, m, outer_x):
    box(x0 - 0.06, x1 + 0.06, y0 - 0.06, y1 + 0.06, 0, 0.7, "stone", 0.05)  # قاعدة حجرية
    box(x0, x1, y0, y1, 0.7, h, m, 0.07)
    mesh("c-colonly", [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (0, h)], QUADS)
    at, sign = (outer_x, -1 if outer_x == x0 else 1)
    n = max(1, int((y1 - y0) // 3.2))
    for fl in range(int((h + 0.1) // 3.2)):
        for k in range(n):
            window("x", at, y0 + (y1 - y0) * (k + 0.5) / n, 0.95 + fl * 3.2, sign)
    y = y0 + 0.5
    while y < y1 - 0.4:  # رؤوس العوارض تحت السطح
        a, e = sorted((at, at + sign * 0.45))
        box(a, e, y, y + 0.16, h - 0.42, h - 0.26, "wood", 0.02); y += 1.1

def awning(x, y0, y1, z, sign):
    v = [(x, y0, z + 0.45), (x, y1, z + 0.45), (x + sign * 1.3, y1, z - 0.1), (x + sign * 1.3, y0, z - 0.1)]
    mesh("v", v, [(0, 1, 2, 3)], "cloth")
    for y in (y0 + 0.06, y1 - 0.06):
        box(x + sign * 1.24 - 0.05, x + sign * 1.24 + 0.05, y - 0.05, y + 0.05, 0, z - 0.05, "wood", 0.015)

def jar(x, y, z, s):
    rings = [(0, .16), (.12, .3), (.35, .34), (.55, .22), (.66, .12), (.74, .17)]
    n = 12; v = [(x + math.cos(i / n * math.tau) * r * s, y + math.sin(i / n * math.tau) * r * s, z + h * s) for h, r in rings for i in range(n)]
    f = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(rings) - 1) for i in range(n)]
    mesh("v", v, f, "tile")

def arch(x, y, r, z):
    """قوس من فقرات حجرية على وجه عند x"""
    for k in range(9):
        a = math.pi * (k + 0.5) / 9
        cy, cz = y + math.cos(a) * (r + 0.18), z + math.sin(a) * (r + 0.18)
        rot = Matrix.Rotation(a - math.pi / 2, 3, "X")
        v = [Vector((x, cy, cz)) + rot @ Vector((dx, dy, dz)) for dx in (-0.14, 0.14) for dy in (-0.21, 0.21) for dz in (-0.2, 0.2)]
        mesh("v", v, QUADS, "stone", 0.025)

def block():
    # الغربي: جنوب بطابقين (ممر مقوّس تحته) وشمال بطابق (شرفة)
    house(-9, -1.35, -9, -4.2, 6.4, "plaster", -9)
    house(-9, -1.35, -1.8, 1, 6.4, "plaster", -9)
    box(-9, -1.35, -4.2, -1.8, 2.7, 6.4, "plaster", 0.04, True)
    for x in (-9.02, -1.33): arch(x, -3.0, 1.15, 1.5)
    house(-9, -1.35, 1, 9, 3.2, "ochre", -9)
    # الشرقي
    house(1.35, 9, -9, 2, 3.2, "ochre", 9)
    house(1.35, 9, 2, 9, 7.8, "plaster", 9)
    # أدراج
    stair(8.6, 3.8, -10.4, -9.06, 0, 3.2); box(2.2, 3.8, -10.4, -9.0, 3.0, 3.2, "stone", 0.02, True)
    stair(-2.0, -6.8, 1.05, 2.35, 3.2, 6.4); box(-8.2, -6.8, 1.0, 2.35, 6.2, 6.4, "wood", 0.02, True)
    stair(8.4, 1.6, 0.65, 1.95, 3.2, 7.8)
    # جسر ألواح فوق الزقاق (2.7 م)
    for i in range(11):
        x = -1.55 + i * 0.285
        box(x, x + 0.26, 2.6, 4.0, 3.14 + random.uniform(0, 0.02), 3.22, "wood", 0.012)
    mesh("c-colonly", [(x, y, z) for x in (-1.55, 1.6) for y in (2.6, 4.0) for z in (3.1, 3.22)], QUADS)
    for y in (2.62, 3.94): box(-1.6, 1.65, y, y + 0.06, 3.7, 3.76, "wood", 0.01)
    # حواجز الأسطح بفتحات عند الأدراج والجسر
    parapet(-9, -1.35, -9, 1, 6.4, [("n", -8.2, -6.6)])
    parapet(-9, -1.35, 1, 9, 3.2, [("e", 2.5, 4.1)])
    parapet(1.35, 9, -9, 2, 3.2, [("s", 2.0, 4.0), ("n", 1.3, 9)])
    parapet(1.35, 9, 2, 9, 7.8, [("s", 1.3, 3.0)])
    # وجهات الزقاق والشارع
    for y, z in ((-7, 0.95), (6, 0.95), (-7, 4.15), (-0.4, 4.15)): window("x", -1.35, y, z, 1)
    for y, z in ((-6, 0.95), (5.5, 4.15)): window("x", 1.35, y, z, -1)
    for x in (-6.8, -3.5): window("y", -9, x, 4.15, -1); window("y", 9, x, 0.95, 1)
    for x in (3.8, 6.8): window("y", 9, x, 4.15, 1)
    for x, s in ((-6.0, -1), (4.0, 1)):
        y = -9 if s < 0 else 9
        a, b = sorted((y, y + s * 0.12))
        box(x - 0.75, x + 0.75, a, b, 0, 2.4, "wood", 0.03); box(x - 0.95, x + 0.95, a, b + s * 0.05 if s > 0 else b, 2.4, 2.7, "stone", 0.05)
    awning(-9, -8.4, -5.0, 2.55, -1); awning(-9, 2.0, 5.0, 2.55, -1); awning(9, 3.0, 7.0, 2.55, 1)
    for x, y, z, s in ((-9.6, -0.6, 0, 1.1), (-9.6, 0.1, 0, 0.8), (-7.5, 7.8, 3.2, 1.0), (-6.8, 8.2, 3.2, 0.7), (7.8, -7.8, 3.2, 1.0), (-0.9, 7.8, 0, 0.9), (8.2, 8.2, 7.8, 0.9)):
        jar(x, y, z, s)
    # قبة التاج
    box(3.6, 7.4, 3.6, 7.4, 7.8, 8.5, "stone", 0.06, True)
    n, k = 24, 8
    v = [(5.5 + math.cos(i / n * math.tau) * 1.75 * math.cos(j / k * math.pi / 2), 5.5 + math.sin(i / n * math.tau) * 1.75 * math.cos(j / k * math.pi / 2), 8.5 + math.sin(j / k * math.pi / 2) * 1.9) for j in range(k) for i in range(n)] + [(5.5, 5.5, 10.4)]
    f = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(k - 1) for i in range(n)]
    f += [((k - 1) * n + i, (k - 1) * n + (i + 1) % n, k * n) for i in range(n)]
    mesh("v", v, f, "teal")
    box(5.45, 5.55, 5.45, 5.55, 10.35, 11.0, "wood", 0.01)

def join(pred, name):
    bpy.ops.object.select_all(action="DESELECT")
    obs = [o for o in bpy.context.scene.objects if pred(o)]
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    bpy.context.object.name = name

random.seed(5)
bpy.ops.wm.read_factory_settings(use_empty=True)
block()
join(lambda o: not o.name.startswith("c-colonly"), "block")
join(lambda o: o.name.startswith("c-colonly"), "body-colonly")
os.makedirs(OUT, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/compound.glb", export_format="GLB")
print("BAKED compound", round(os.path.getsize(f"{OUT}/compound.glb") / 1e6, 2), "MB")
