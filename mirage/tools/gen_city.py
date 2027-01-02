# مبانٍ بأسلوب قصر الصحراء من قطعه وخاماته: يعمل بـ python3 (bpy) من مجلد mirage
# الخرج assets/buildings/city.glb: لكل مبنى جذر B#، وأبناؤه shell_/detail_/inside_ لكل خامة وصناديق تصادم COL_
import bpy, bmesh, math, random, re
from mathutils import Vector, Matrix

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="assets/buildings/palace.glb")
bpy.context.view_layer.update()
SRC = {o.name: o for o in bpy.data.objects if o.type == "MESH"}

def part(prefix, budget):  # قطعة من القصر: مخففة، وأصلها وسط قاعدتها
    o = next(SRC[n] for n in sorted(SRC) if n.startswith(prefix))
    me = o.data.copy(); me.transform(o.matrix_world)
    t = bpy.data.objects.new("tmp", me); bpy.context.collection.objects.link(t)
    n = sum(len(p.vertices) - 2 for p in me.polygons)
    if n > budget:
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002); bm.to_mesh(me); bm.free()
        md = t.modifiers.new("d", "DECIMATE"); md.ratio = budget / n
        bpy.context.view_layer.objects.active = t
        bpy.ops.object.modifier_apply(modifier="d")
        me = t.data
    bpy.data.objects.remove(t)
    xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]; zs = [v.co.z for v in me.vertices]
    me.transform(Matrix.Translation((-(min(xs)+max(xs))/2, -(min(ys)+max(ys))/2, -min(zs))))
    return me, Vector((max(xs)-min(xs), max(ys)-min(ys), max(zs)-min(zs)))

PARTS = {k: part(p, b) for k, p, b in [
    ("jar", "Ext_Jar_0", 220), ("crate", "Ext_Crate_0", 160), ("basket", "Kitchen_Basket", 300), ("table", "Majlis_LowTable", 200),
    ("chair", "Dining_Chair", 250), ("bed", "Majlis_Divan", 300), ("pillow", "Majlis_Pillows", 120), ("barrel", "Kitchen_Barrel", 220),
    ("pot", "Majlis_TeaPot", 150), ("chest", "Majlis_Chest", 250), ("lantern", "Lantern_Court", 120), ("vase", "Majlis_TallVase", 200),
    ("arch", "Arch_N", 100), ("mash", "MashScreen", 200), ("banner", "Banner_Front_L", 90)]}
MATS = {m.name: m for m in bpy.data.materials}
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)

class B:
    def __init__(s): s.bm = {}; s.cols = []
    def mesh(s, group, mat):
        k = (group, mat)
        if k not in s.bm:
            m = bmesh.new(); m.loops.layers.uv.new("UVMap"); s.bm[k] = m
        return s.bm[k]
    def box(s, mat, x0, y0, z0, x1, y1, z1, group="shell", col=False, uv=0.4):
        bm = s.mesh(group, mat); lay = bm.loops.layers.uv.active
        c = [(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0),(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)]
        v = [bm.verts.new(p) for p in c]
        for f, ax in [((0,3,2,1),2),((4,5,6,7),2),((0,1,5,4),1),((2,3,7,6),1),((1,2,6,5),0),((3,0,4,7),0)]:
            face = bm.faces.new([v[i] for i in f])
            for l in face.loops:
                p = l.vert.co
                l[lay].uv = [(p.y, p.z), (p.x, p.z), (p.x, p.y)][ax]
                l[lay].uv *= uv
        if col: s.cols.append((x0,y0,z0,x1,y1,z1))
    def add(s, name, x, y, z, rz=0.0, size=None, sc=(1,1,1), group="inside"):
        me, d = PARTS[name]
        if size: sc = [size[i] / max(d[i], 0.01) if size[i] else None for i in range(3)]; u = next(v for v in sc if v); sc = [v or u for v in sc]
        M = Matrix.Translation((x,y,z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Diagonal((*sc, 1))
        src = me.uv_layers.active
        for p in me.polygons:
            mat = me.materials[p.material_index].name
            bm = s.mesh(group, mat); lay = bm.loops.layers.uv.active
            f = bm.faces.new([bm.verts.new(M @ me.vertices[i].co) for i in p.vertices])
            if src:
                for l, li in zip(f.loops, p.loop_indices): l[lay].uv = src.data[li].uv

def wall(b, mat, x0, x1, z0, z1, y, th, holes, group="shell", col=False):
    # جدار في مستوى XZ بفتحات حقيقية
    xs = sorted({x0, x1} | {h[0] for h in holes} | {h[1] for h in holes})
    zs = sorted({z0, z1} | {h[2] for h in holes} | {h[3] for h in holes})
    for i in range(len(xs)-1):
        for k in range(len(zs)-1):
            cx = (xs[i]+xs[i+1])/2; cz = (zs[k]+zs[k+1])/2
            if not any(h[0] < cx < h[1] and h[2] < cz < h[3] for h in holes):
                b.box(mat, xs[i], y, zs[k], xs[i+1], y+th, zs[k+1], group, col)

def dome(b, mat, cx, cy, z0, rad, seg):
    bm = b.mesh("shell", mat); lay = bm.loops.layers.uv.active
    ring = [(0.93, 0.0), (1.05, 0.28), (1.06, 0.55), (0.93, 0.86), (0.66, 1.14), (0.32, 1.36), (0.1, 1.54), (0.015, 1.78)]
    vs = [[bm.verts.new((cx+rad*a*math.cos(k*math.tau/seg), cy+rad*a*math.sin(k*math.tau/seg), z0+rad*z)) for k in range(seg)] for a, z in ring]
    for j in range(len(ring)-1):
        for k in range(seg):
            f = bm.faces.new((vs[j][k], vs[j][(k+1)%seg], vs[j+1][(k+1)%seg], vs[j+1][k])); f.smooth = True
            for l, uv in zip(f.loops, [(k, j), (k+1, j), (k+1, j+1), (k, j+1)]): l[lay].uv = (uv[0]*0.5, uv[1]*0.5)
    b.box("Mat_Brass", cx-0.05, cy-0.05, z0+rad*1.76, cx+0.05, cy+0.05, z0+rad*1.76+rad*0.45, "detail")

def building(i, w, floors, style, seed):
    r = random.Random(seed); b = B()
    d = 9.0; fh = 3.4; H = floors*fh
    hw = w/2; front = -d/2; back = d/2
    stone = r.choice(["Mat_Limestone", "Mat_Limestone", "Mat_ArchStone"])
    accent = r.choice(["Mat_BannerTeal", "Mat_BannerCrimson", "Mat_BannerGold", "Mat_CanopyCloth"])
    # أساس يغطي ميل الأرض
    b.box("Mat_StoneDark", -hw, front, -3.0, hw, back, 0.04)
    b.box("Mat_ZellijTile", -hw+0.3, front+0.3, 0.04, hw-0.3, back-0.3, 0.07, "inside")
    # الطابق الأرضي: باب أو دكان أو رواق
    if style == "arcade":
        n = max(3, int(w//3.4)); step = w/n
        doors = [(-hw+step*k+0.35, -hw+step*(k+1)-0.35, 0.0, 2.8) for k in range(n)]
    elif style == "shop":
        doors = [(-hw+0.8, hw-0.8, 0.0, 2.8)]
    else:
        off = r.choice([-0.22, 0, 0.22])*w
        doors = [(off-1.1, off+1.1, 0.0, 2.9)]
    wall(b, stone, -hw, hw, 0, fh, front, 0.4, doors, col=True)
    for x0, x1, _, top in doors:
        cx = (x0+x1)/2
        pointed(b, stone, cx, (x1-x0)/2, top-0.95, top-0.06, top+0.02, front, 0.4)
        # إطار مستطيل (ألفيز) من الزليج حول القوس
        orn(b, "Orn_zellij", x0-0.45, x1+0.45, top+0.06, top+0.46, front, 1.6)
        for xa in (x0-0.45, x1+0.17):
            orn(b, "Orn_stucco", xa, xa+0.28, 0.0, top+0.06, front-0.08, 0.9)
        if style == "house":
            orn(b, "Orn_door", x0-0.02, x0+0.5, 0.0, top-0.95, front+0.5, 0, "inside")
            orn(b, "Orn_door", x1-0.5, x1+0.02, 0.0, top-0.95, front+0.5, 0, "inside")
        for x in (x0-0.16, x1):
            b.box("Mat_StoneDark", x, front-0.1, 0, x+0.16, front+0.1, top-0.3, "detail")
    # جانبان وخلف
    for x0, x1 in [(-hw, -hw+0.3), (hw-0.3, hw)]:
        b.box(stone, x0, front+0.4, 0, x1, back, H, col=True)
    b.box(stone, -hw+0.3, back-0.35, 0, hw-0.3, back, H, col=True)
    # واجهة الطوابق العليا بنوافذ غائرة ومشربيات
    n = max(2, int(w//2.6)); step = w/n
    holes = [(-hw+step*k+step/2-0.55, -hw+step*k+step/2+0.55, f*fh+0.9, f*fh+2.5) for f in range(1, floors) for k in range(n)]
    wall(b, stone, -hw, hw, fh, H, front, 0.4, holes)
    if floors > 1:
        b.box("Mat_CedarWood", -hw+0.3, front+0.75, fh, hw-0.3, front+0.8, H, uv=0.6)  # خلف النوافذ: قشرة لا غرف
        b.cols.append((-hw, front, fh, hw, front+0.4, H))
    mash = r.randrange(n)
    for idx, (x0, x1, z0, z1) in enumerate(holes):
        cx = (x0+x1)/2
        pointed(b, stone, cx, 0.55, z1-0.65, z1-0.04, z1+0.01, front, 0.35)
        if not (idx % n == mash and int(z0//fh) % 2 == 1) and r.random() < 0.55:  # مصراعان مطليان
            orn(b, "Orn_door", x0-0.42, x0-0.04, z0, z1-0.45, front-0.02, 0)
            orn(b, "Orn_door", x1+0.04, x1+0.42, z0, z1-0.45, front-0.02, 0)
        b.box("Mat_StoneDark", x0-0.12, front-0.16, z0-0.14, x1+0.12, front+0.05, z0, "detail")
        f = int(z0//fh)
        if idx % n == mash and f % 2 == 1:  # مشربية بارزة
            b.box("Mat_CedarWood", x0-0.35, front-0.85, z0-0.3, x1+0.35, front, z0-0.14, "shell")
            b.box("Mat_CedarWood", x0-0.35, front-0.85, z1+0.15, x1+0.35, front, z1+0.35, "shell")
            b.add("mash", cx, front-0.8, z0-0.14, size=(1.7, 0.1, z1-z0+0.3), group="shell")
            for sx in (x0-0.33, x1+0.33):
                b.add("mash", sx, front-0.42, z0-0.14, math.pi/2, size=(0.8, 0.08, z1-z0+0.3), group="detail")
                b.box("Mat_CedarWood", sx-0.07, front-0.6, z0-0.8, sx+0.07, front, z0-0.3, "detail")
        else:
            for k in (1, 2):
                x = x0 + (x1-x0)*k/3
                b.box("Mat_WroughtIron", x-0.02, front+0.12, z0, x+0.02, front+0.16, z1, "detail")
            b.box("Mat_WroughtIron", x0, front+0.12, (z0+z1)/2, x1, front+0.16, (z0+z1)/2+0.04, "detail")
    # أرضيات وأحزمة حجرية وعوارض خشب بارزة
    for f in range(1, floors+1):
        z = f*fh
        b.box("Mat_CedarWood" if f == 1 else stone, -hw+0.3, front+0.4, z-0.18, hw-0.3, back-0.35, z, "shell", col=(f == 1 or f == floors))
        b.box("Mat_StoneDark", -hw, front-0.12, z-0.08, hw, front, z+0.1, "detail")
        orn(b, "Orn_zellij" if f == floors else "Orn_stucco", -hw, hw, z+0.1, z+0.52, front, 1.7)
        if f < floors:
            x = -hw+0.6
            while x < hw-0.5:
                b.box("Mat_CedarWood", x, front-0.45, z-0.4, x+0.16, front, z-0.24, "detail"); x += 1.3
    # السطح: سور وشرفات
    for x0, y0, x1, y1 in [(-hw, front, hw, front+0.3), (-hw, back-0.3, hw, back), (-hw, front+0.3, -hw+0.3, back-0.3), (hw-0.3, front+0.3, hw, back-0.3)]:
        b.box(stone, x0, y0, H, x1, y1, H+0.9, col=True)
    x = -hw+0.15
    while x < hw-0.6:
        b.box(stone, x, front-0.04, H+0.9, x+0.55, front+0.34, H+1.35, "detail"); x += 1.05
    top = r.choice(["dome", "canopy", "tower", "pots"]) if w >= 8 else "canopy"
    if top == "dome":
        rad = min(2.6, w*0.28)
        b.box(stone, -rad-0.2, -rad-0.2, H, rad+0.2, rad+0.2, H+1.4)
        orn(b, "Orn_zellij", -rad-0.2, rad+0.2, H+0.8, H+1.3, -rad-0.2, 1.4)
        dome(b, r.choice(["Mat_Terracotta", "Mat_ZellijTile", "Mat_ZellijTile"]), 0, 0, H+1.4, rad, 16)
    elif top == "canopy":
        for x in (-hw+0.8, hw-0.8):
            for y in (-1.6, 1.6):
                b.box("Mat_CedarWood", x-0.07, y-0.07, H, x+0.07, y+0.07, H+2.4, "detail")
        b.box(accent, -hw+0.6, -1.9, H+2.4, hw-0.6, 1.9, H+2.48, "shell")
        b.add("bed", -hw/2, 0, H, size=(1.9, 0, 0), group="detail")
    elif top == "tower":  # ملقف هواء
        x = r.choice([-1, 1])*(hw-1.6)
        b.box(stone, x-1.1, 1.2, H, x+1.1, 3.4, H+2.6)
        for k in range(3):
            b.box("Mat_WroughtIron", x-0.8+k*0.6, 1.16, H+1.3, x-0.5+k*0.6, 1.2, H+2.3, "detail")
        b.box("Mat_StoneDark", x-1.25, 1.05, H+2.6, x+1.25, 3.55, H+2.85)
    for k in range(3):
        b.add("jar", r.uniform(-hw+0.7, hw-0.7), r.uniform(front+0.8, back-0.8), H, size=(0, 0, 0.8), group="detail")
    orn(b, "Orn_stucco", -hw, hw, H+0.35, H+0.82, front, 1.5)
    # برج ركني وإيوان للمباني العالية
    if floors >= 4:
        for x in (-hw+0.45, hw-0.45):
            b.box(stone, x-0.45, front-0.2, H-1.2, x+0.45, front+0.7, H+2.0)
            orn(b, "Orn_zellij", x-0.45, x+0.45, H+1.4, H+1.75, front-0.2, 0.9)
            dome(b, "Mat_ZellijTile", x, front+0.25, H+2.0, 0.55, 8)
    # رايات ومظلات وفوانيس على الواجهة
    if style == "shop" or style == "arcade":
        b.box(accent, -hw+0.4, front-1.5, 3.0, hw-0.4, front, 3.08, "shell")
        for x in (-hw+0.5, hw-0.5):
            b.box("Mat_CedarWood", x-0.05, front-1.45, 0, x+0.05, front-1.35, 3.0, "detail")
        for k in range(int(w//2)):
            x = -hw+1.2+k*2.0
            b.add(r.choice(["basket", "crate", "barrel"]), x, front+0.9, 0.07, r.uniform(-.3, .3), size=(0.9, 0, 0), group="inside")
    elif floors >= 3:
        b.add("banner", r.choice([-1, 1])*(hw-0.8), front-0.25, fh+0.6, size=(1.0, 0.2, fh*1.5), group="detail")
    for x0, x1, _, top_ in doors[:2]:
        b.add("lantern", x1+0.45, front-0.3, 2.3, size=(0, 0, 0.55), group="detail")
    # أثاث الغرفة الأرضية
    b.box("Mat_Carpet" if r.random() < 0.6 else "Mat_BannerCrimson", -hw*0.6, -1.4, 0.07, hw*0.6, 2.4, 0.09, "inside")
    b.add("table", 0, 0.8, 0.09, size=(1.6, 0, 0))
    for sx in (-1.3, 1.3):
        b.add("pillow", sx, 0.8, 0.09, r.uniform(0, 6), size=(0.6, 0, 0))
    b.add("pot", 0.2, 0.8, 0.09+PARTS["table"][1].z*1.6/PARTS["table"][1].x, size=(0.35, 0, 0))
    b.add("bed", -hw+1.0, 1.8, 0.07, math.pi/2, size=(2.2, 0, 0))
    b.add("chest", hw-0.9, 2.8, 0.07, -math.pi/2, size=(1.2, 0, 0))
    b.add("chair", hw-1.1, 0.2, 0.07, -math.pi/2, size=(0, 0, 1.0))
    for z in (1.5, 2.3):  # رف بجرار على الجدار الخلفي
        b.box("Mat_CedarWood", -hw+0.8, back-0.75, z, hw-0.8, back-0.35, z+0.07, "inside")
        x = -hw+1.3
        while x < hw-1.2:
            b.add(r.choice(["jar", "vase", "pot"]), x, back-0.55, z+0.07, size=(0, 0, r.uniform(0.35, 0.55))); x += r.uniform(0.7, 1.3)
    for x in (-hw+0.7, hw-0.7):
        b.add("vase", x, back-0.9, 0.07, size=(0, 0, 1.1))
        b.add("lantern", x*0.6, 0.8, fh-0.75, size=(0, 0, 0.55))
    return b

def sabat(i, span):  # غرفة معلقة تعبر الشارع
    b = B(); hs = span/2
    b.box("Mat_Limestone", -2.0, -hs, 3.9, 2.0, hs, 6.9)
    b.box("Mat_StoneDark", -2.15, -hs, 6.9, 2.15, hs, 7.25)
    for y in [-hs+0.5+k*1.0 for k in range(int(span))]:
        b.box("Mat_CedarWood", -2.25, y, 3.65, 2.25, y+0.18, 3.9, "detail")
    for x in (-2.0, 2.0):
        for y in (-1.4, 1.4):
            b.add("mash", x+(0.06 if x > 0 else -0.06), y, 4.7, math.pi/2, size=(1.5, 0.1, 1.5), group="detail")
    return b

def orn(b, mat, x0, x1, z0, z1, y, tile=2.0, group="detail", th=0.04, side=False):
    # لوح زخرفة بارز قليلًا؛ U يتكرر على الطول و V يملأ الارتفاع
    bm = b.mesh(group, mat); lay = bm.loops.layers.uv.active
    pts = [(x0, y-th, z0), (x1, y-th, z0), (x1, y-th, z1), (x0, y-th, z1)]
    f = bm.faces.new([bm.verts.new(p) for p in pts])
    u = (x1-x0)/tile if tile else 1.0
    for l, uv in zip(f.loops, [(0, 0), (u, 0), (u, 1), (0, 1)]): l[lay].uv = uv

def pointed(b, mat, cx, half, zs, zt, top, y, depth, trim="Orn_stucco"):
    # قوس مدبّب: يملأ زاويتي الفتحة المستطيلة ويحيطها بشريط منقوش
    n = 8
    curve = []
    for k in range(n+1):
        t = k/n
        curve.append((half*(1-t**1.7), zs+(zt-zs)*math.sin(t*math.pi/2)**0.9))
    for sx in (-1, 1):
        for k in range(n):
            (a0, h0), (a1, h1) = curve[k], curve[k+1]
            x0, x1 = cx+sx*a0, cx+sx*a1
            for grp, m, pts in [("shell", mat, [(x0, y, h0), (x0, y, top), (x1, y, top), (x1, y, h1)]),
                                ("detail", trim, [(x0, y-0.07, h0-0.02), (x0, y-0.07, h0+0.17), (x1, y-0.07, h1+0.17), (x1, y-0.07, h1-0.02)]),
                                ("detail", "Mat_StoneDark", [(x0, y-0.07, h0-0.02), (x1, y-0.07, h1-0.02), (x1, y+depth, h1-0.02), (x0, y+depth, h0-0.02)])]:
                bm = b.mesh(grp, m); lay = bm.loops.layers.uv.active
                vs = [bm.verts.new(p) for p in (pts if sx < 0 else pts[::-1])]
                f = bm.faces.new(vs)
                for l in f.loops:
                    c = l.vert.co
                    l[lay].uv = (c.x*0.8, (c.z - h0)*5.0) if m == trim else ((c.x*0.4, c.y*0.4) if m == "Mat_StoneDark" else (c.x*0.4, c.z*0.4))

def bake(b):
    # إضاءة مخبوزة في ألوان الرؤوس: انحجاب محيطي بأشعة + تعتيم قرب الأرض
    from mathutils.bvhtree import BVHTree
    for bm in b.bm.values():
        long = [e for e in bm.edges if e.calc_length() > 1.6]
        if long: bmesh.ops.subdivide_edges(bm, edges=long, cuts=1, use_grid_fill=True)
    V, P = [], []
    for bm in b.bm.values():
        bm.normal_update(); base = len(V); bm.verts.index_update()
        V += [v.co.copy() for v in bm.verts]
        P += [[base+v.index for v in f.verts] for f in bm.faces]
    tree = BVHTree.FromPolygons(V, P)
    r = random.Random(2)
    rays = []
    while len(rays) < 14:
        v = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1)))
        if 0.1 < v.length <= 1: rays.append(v.normalized())
    for (group, mat), bm in b.bm.items():
        col = bm.loops.layers.float_color.new("Col")
        cache = {}
        for f in bm.faces:
            n = f.normal
            mid = f.calc_center_median()
            for l in f.loops:
                p = l.vert.co.lerp(mid, 0.08) + n*0.03
                key = (round(p.x, 2), round(p.y, 2), round(p.z, 2), round(n.x, 1), round(n.y, 1), round(n.z, 1))
                if key not in cache:
                    occ = 0.0
                    for d in rays:
                        if d.dot(n) < 0: d = -d
                        hit = tree.ray_cast(p, d, 2.2)
                        if hit[0] is not None: occ += 1.0 - hit[3]/2.2*0.6
                    ao = max(0.3, 1.0 - occ/len(rays)*0.9)
                    ground = 0.72 + 0.28*min(1.0, max(0.0, p.z)/2.5)
                    cache[key] = ao*ground
                c = cache[key]
                l[col] = (c, c*0.97, c*0.93, 1.0)

def emit(name, b):
    bake(b)
    root = bpy.data.objects.new(name, None); bpy.context.collection.objects.link(root)
    tris = 0
    for (group, mat), bm in b.bm.items():
        me = bpy.data.meshes.new(f"{name}_{group}_{mat}"); bm.to_mesh(me); bm.free()
        tris += sum(len(p.vertices)-2 for p in me.polygons)
        stub = bpy.data.materials.get("S_"+mat) or bpy.data.materials.new("S_"+mat)
        me.materials.append(stub)
        o = bpy.data.objects.new(f"{name}_{group}_{mat.replace('.', '_')}", me); bpy.context.collection.objects.link(o); o.parent = root
    for k, (x0,y0,z0,x1,y1,z1) in enumerate(b.cols):
        e = bpy.data.objects.new(f"{name}_COL_{k}", None); bpy.context.collection.objects.link(e); e.parent = root
        e.location = ((x0+x1)/2, (y0+y1)/2, (z0+z1)/2); e.scale = (x1-x0, y1-y0, z1-z0)
    print(name, "tris", tris, "meshes", len(b.bm), "cols", len(b.cols))

# (العرض، الطوابق، النمط) — الأسماء في lib/city.gd بالترتيب نفسه
SPEC = [(7,2,"house"), (9,3,"house"), (11,4,"house"), (8,5,"house"), (14,3,"arcade"), (10,2,"shop"), (12,5,"arcade"), (6,3,"shop")]
for i, (w, f, s) in enumerate(SPEC):
    emit(f"B{i}", building(i, w, f, s, 31+i*7))
emit("B8", sabat(8, 6.4))
bpy.ops.export_scene.gltf(filepath="assets/buildings/city.glb", export_format="GLB", export_image_format="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=True)
