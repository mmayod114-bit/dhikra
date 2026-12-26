# طقم مدن وقرى وأشجار وأغراض بخامات Poly Haven — كل صنف كائن واحد ليُكرَّر بكفاءة
import bpy, sys, os, json, math, random, shutil, urllib.request
out = sys.argv[sys.argv.index("--") + 1]
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)

def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "mirage-town"}), timeout=120).read()

ASSETS = json.loads(get("https://api.polyhaven.com/assets?t=textures"))

def slug(wanted, words):
    for s in wanted:
        if s in ASSETS:
            return s
    hits = [s for s in ASSETS if all(w in s for w in words)] or ["rock_wall_08"]
    return sorted(hits)[0]

def tex(name, wanted, words, tint=(1, 1, 1), res="1k"):
    s = slug(wanted, words)
    f = json.loads(get("https://api.polyhaven.com/files/" + s))
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.9
    for key, sock in (("Diffuse", "Base Color"), ("nor_gl", "Normal")):
        p = f"{out}/{name}_{key}.jpg"
        fk = key if key in f else next((k for k in sorted(f) if k.lower().startswith(("col", "diff"))), None)
        if fk is None:
            continue
        open(p, "wb").write(get(f[fk][res if key == "Diffuse" else "1k"]["jpg"]["url"]))
        img = bpy.data.images.load(p)
        if key == "Diffuse" and tint != (1, 1, 1):
            import numpy as np
            a = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
            lum = a[:, :3].mean(axis=1, keepdims=True)
            a[:, :3] = np.clip((lum / max(float(lum.mean()), 0.05)) ** 0.45 * np.array(tint, dtype=np.float32), 0, 1)
            img.pixels = a.ravel().tolist()
            img.file_format = "JPEG"
            img.filepath_raw = p
            img.save()
        img.pack()
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        if key == "nor_gl":
            img.colorspace_settings.name = "Non-Color"
            n = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(t.outputs["Color"], n.inputs["Color"])
            nt.links.new(n.outputs["Normal"], b.inputs["Normal"])
        else:
            nt.links.new(t.outputs["Color"], b.inputs[sock])
    print("TEX", name, s)
    return m

def flat(name, c, rough=0.8, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*c, 1)
    b.inputs["Roughness"].default_value = rough
    if emit:
        k = "Emission Color" if "Emission Color" in b.inputs else "Emission"
        b.inputs[k].default_value = (*c, 1)
        b.inputs["Emission Strength"].default_value = emit
    return m

def leaves(name, base, palm=False):
    N = 256 if palm else 128
    px = [0.0] * (N * N * 4)
    for i in range(N * N):
        px[i*4:i*4+3] = base
    def blob(cx, cy, a, rx, ry, shade):
        ca, sa = math.cos(a), math.sin(a)
        for y in range(max(0, int(cy - rx)), min(N, int(cy + rx) + 1)):
            for x in range(max(0, int(cx - rx)), min(N, int(cx + rx) + 1)):
                u = (x - cx) * ca + (y - cy) * sa
                v = -(x - cx) * sa + (y - cy) * ca
                if (u / rx) ** 2 + (v / ry) ** 2 <= 1:
                    px[(y*N+x)*4:(y*N+x)*4+4] = [base[0]*shade, base[1]*shade, base[2]*shade, 1.0]
    if palm:  # سعفة: ساق وسطي ووريقات رفيعة كثيرة
        for x in range(6, 248, 7):
            w = 118 * math.sin(math.pi * x / 270) + 10
            for s in (1, -1):
                blob(x + 17, 128 + s * w * 0.5, s * 1.0, w * 0.58, 2.7, random.uniform(0.8, 1.5))
        for x in range(2, 252, 2):
            blob(x, 128, 0, 3, 2.2, 1.6)
    else:
        for _ in range(150):
            r, t = 56 * math.sqrt(random.random()), random.random() * 6.283
            blob(64 + r*math.cos(t), 64 + r*math.sin(t), random.random()*6.283, 9, 4.5, random.uniform(0.6, 1.4))
    img = bpy.data.images.new(name, N, N, alpha=True)
    img.pixels = px
    img.filepath_raw = f"{out}/{name}.png"
    img.file_format = "PNG"
    img.save()
    img.pack()
    m = flat(name, base, 0.85)
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    cut = nt.nodes.new("ShaderNodeMath")
    cut.operation = "GREATER_THAN"
    cut.inputs[1].default_value = 0.5
    nt.links.new(t.outputs["Alpha"], cut.inputs[0])
    nt.links.new(cut.outputs[0], b.inputs["Alpha"])
    if hasattr(m, "blend_method"):
        m.blend_method = "CLIP"
    m.use_backface_culling = False
    return m

PLASTER = tex("plaster", ["worn_plaster_wall", "beige_wall_001", "painted_plaster_wall"], ["plaster"], (0.74, 0.60, 0.43), "2k")
MUD = tex("mud", ["cracked_concrete_wall", "clay_plaster", "brown_mud_02"], ["plaster"], (0.66, 0.49, 0.32), "2k")
STONE = tex("stone", ["sandstone_blocks_05", "rock_wall_08"], ["wall"], (0.72, 0.60, 0.43))
BRICK = tex("brick", ["red_brick_03", "brick_wall_02"], ["brick"])
WOOD = tex("wood", ["weathered_brown_planks", "wood_planks"], ["planks"])
BARK = tex("bark", ["bark_brown_02", "bark_willow"], ["bark"])
ROOF = tex("roof", ["clay_roof_tiles_02", "roof_tiles_14"], ["roof"])
CLAY = tex("clay", ["red_sandstone_wall", "clay_floor_001"], ["clay"], (0.62, 0.34, 0.2))
FABRIC = ["fabric_pattern_07", "fabric_pattern_05"]
THATCH = tex("thatch", ["thatch_roof_angled", "reed_roof_03"], ["thatch"], (0.6, 0.45, 0.2))
DARK = flat("dark", (0.015, 0.012, 0.01), 0.6)
CLOTH = [tex("cloth%d" % i, FABRIC, ["fabric"], c) for i, c in enumerate([(0.35, 0.06, 0.04), (0.04, 0.16, 0.22), (0.55, 0.38, 0.1)])]
LAMP = flat("lampglow", (1.0, 0.62, 0.25), 0.5, 3.0)
STRAW = THATCH
LEAF = leaves("leaf_a", (0.09, 0.2, 0.04))
LEAF2 = leaves("leaf_b", (0.2, 0.26, 0.06))
FROND = leaves("frond", (0.17, 0.27, 0.07), True)

class M:
    def __init__(s):
        s.v, s.f, s.uv, s.mi, s.mats = [], [], [], [], []

    def face(s, pts, mat, uvs=None):
        if mat not in s.mats:
            s.mats.append(mat)
        if uvs is None:  # إسقاط مستوٍ حسب اتجاه الوجه: بلاطة كل 2.5 م
            a, b, c = pts[0], pts[1], pts[2]
            u = [b[i]-a[i] for i in range(3)]
            w = [c[i]-a[i] for i in range(3)]
            n = [abs(u[1]*w[2]-u[2]*w[1]), abs(u[2]*w[0]-u[0]*w[2]), abs(u[0]*w[1]-u[1]*w[0])]
            k = n.index(max(n))
            i, j = [(1, 2), (0, 2), (0, 1)][k]
            uvs = [(p[i] / 2.5, p[j] / 2.5) for p in pts]
        k = len(s.v)
        s.v += pts
        s.f.append(list(range(k, k + len(pts))))
        s.uv += uvs
        s.mi.append(s.mats.index(mat))

    def box(s, x0, y0, z0, x1, y1, z1, mat):
        p = [(x0,y0,z0), (x1,y0,z0), (x1,y1,z0), (x0,y1,z0), (x0,y0,z1), (x1,y0,z1), (x1,y1,z1), (x0,y1,z1)]
        for q in ((0,3,2,1), (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)):
            s.face([p[i] for i in q], mat)

    def prism(s, a, b, r0, r1, mat, n=8):
        ax = [b[i]-a[i] for i in range(3)]
        L = math.sqrt(sum(c*c for c in ax))
        ax = [c/L for c in ax]
        h = (1, 0, 0) if abs(ax[0]) < 0.9 else (0, 1, 0)
        u = [ax[1]*h[2]-ax[2]*h[1], ax[2]*h[0]-ax[0]*h[2], ax[0]*h[1]-ax[1]*h[0]]
        l = math.sqrt(sum(c*c for c in u))
        u = [c/l for c in u]
        w = [ax[1]*u[2]-ax[2]*u[1], ax[2]*u[0]-ax[0]*u[2], ax[0]*u[1]-ax[1]*u[0]]
        ring = lambda c, r, t: tuple(c[i] + r*(math.cos(t)*u[i] + math.sin(t)*w[i]) for i in range(3))
        ts = [6.283185*k/n for k in range(n+1)]
        for k in range(n):
            s.face([ring(a, r0, ts[k]), ring(a, r0, ts[k+1]), ring(b, r1, ts[k+1]), ring(b, r1, ts[k])], mat,
                   [(k/n*2, 0), ((k+1)/n*2, 0), ((k+1)/n*2, L/1.5), (k/n*2, L/1.5)])
        s.face([ring(b, r1, t) for t in ts[:-1]], mat)

    def card(s, c, u, w, mat):
        p = [tuple(c[i] + a*u[i] + b*w[i] for i in range(3)) for a, b in ((-1,-1), (1,-1), (1,1), (-1,1))]
        s.face(p, mat, [(0,0), (1,0), (1,1), (0,1)])

    def done(s, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata(s.v, [], s.f)
        for m in s.mats:
            me.materials.append(m)
        layer = me.uv_layers.new()
        for i, uv in enumerate(s.uv):
            layer.data[i].uv = uv
        for i, p in enumerate(me.polygons):
            p.material_index = s.mi[i]
        me.update()
        o = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(o)

def windows(m, w, d, z, n):
    for k in range(n):
        x = -w/2 + w*(k+0.5)/n
        for y, s in ((-d/2, -1), (d/2, 1)):
            if z < 2 and k == n//2 and s < 0:
                continue
            m.box(x-0.45, y-0.03, z, x+0.45, y+0.03, z+1.0, DARK)
            for t in range(1, 4):
                m.box(x-0.45, y-0.05, z+t*0.25-0.02, x+0.45, y+0.05, z+t*0.25+0.02, WOOD)
            m.box(x-0.24, y-0.05, z, x-0.2, y+0.05, z+1.0, WOOD)
            m.box(x+0.2, y-0.05, z, x+0.24, y+0.05, z+1.0, WOOD)
            arch(m, x, y, z+1.0, 0.62, wall_of[0])
            m.box(x-0.6, y+s*0.0-0.1, z-0.12, x+0.6, y+0.1, z, WOOD)
            m.box(x-0.04, y-0.06, z, x+0.04, y+0.06, z+1.0, WOOD)
            for side in (-0.68, 0.46):
                m.box(x+side, y-0.07, z, x+side+0.22, y+0.07, z+1.0, WOOD)

wall_of = [PLASTER]

def arch(m, x, y, z, r, mat, th=0.14):
    for k in range(7):
        a, b = math.pi*k/7, math.pi*(k+1)/7
        m.prism((x+r*math.cos(a), y, z+r*0.6*math.sin(a)), (x+r*math.cos(b), y, z+r*0.6*math.sin(b)), th/2, th/2, mat, 5)

def merlons(m, w, d, top, wall):
    for k in range(int(w/1.0)):
        x = -w/2 + 0.15 + k*1.0
        for y in (-d/2, d/2-0.25):
            m.box(x, y, top, x+0.55, y+0.25, top+0.3, wall)
            m.box(x+0.15, y, top+0.3, x+0.4, y+0.25, top+0.5, wall)
    for k in range(1, int(d/1.0)):
        y = -d/2 + 0.15 + k*1.0
        for x in (-w/2, w/2-0.25):
            m.box(x, y, top, x+0.25, y+0.55, top+0.3, wall)

def dome(m, x, y, z, r, mat):
    for k in range(5):
        a, b = 1.45*k/5, 1.45*(k+1)/5
        m.prism((x, y, z+r*math.sin(a)), (x, y, z+r*math.sin(b)), r*math.cos(a), r*math.cos(b), mat, 14)

def windtower(m, x, y, z, wall):
    m.box(x-0.9, y-0.9, z, x+0.9, y+0.9, z+1.4, wall)
    for dx in (-0.85, 0.0, 0.85):
        for dy in (-0.85, 0.85):
            m.box(x+dx-0.1, y+dy-0.1, z+1.4, x+dx+0.1, y+dy+0.1, z+2.6, wall)
    m.box(x-0.3, y-0.3, z+1.4, x+0.3, y+0.3, z+2.6, DARK)
    m.box(x-1.05, y-1.05, z+2.6, x+1.05, y+1.05, z+2.9, wall)

def block(m, w, d, h, wall, z=0.0, parapet=True):
    wall_of[0] = wall
    m.box(-w/2, -d/2, z-1.6 if z == 0 else z, w/2, d/2, z+h, wall)
    top = z + h
    if z == 0:  # قاعدة حجرية وبقع طين متساقط يظهر تحتها الآجر
        m.box(-w/2-0.1, -d/2-0.1, -0.6, w/2+0.1, d/2+0.1, 0.45, STONE)
        for _ in range(3):
            x, pz = random.uniform(-w/2+0.2, w/2-1.3), random.choice([0.45, h-0.7, h*0.5])
            y = random.choice([-d/2, d/2])
            m.box(x, y-0.025, pz, x+random.uniform(0.5, 1.1), y+0.025, pz+random.uniform(0.25, 0.55), BRICK)
    if parapet:
        for x0, y0, x1, y1 in ((-w/2,-d/2,w/2,-d/2+0.25), (-w/2,d/2-0.25,w/2,d/2), (-w/2,-d/2,-w/2+0.25,d/2), (w/2-0.25,-d/2,w/2,d/2)):
            m.box(x0, y0, top, x1, y1, top+0.6, wall)
        merlons(m, w, d, top+0.6, wall)
    for k in range(int(w/1.2)):
        x = -w/2 + 0.6 + k*1.2
        m.prism((x, -d/2-0.35, top-0.25), (x, -d/2, top-0.25), 0.08, 0.08, WOOD, 6)

def door(m, d, x=0.0, h=2.2):
    m.box(x-0.8, -d/2-0.08, 0, x+0.8, -d/2+0.02, h+0.15, STONE)
    m.box(x-0.6, -d/2-0.12, 0, x+0.6, -d/2-0.02, h, WOOD)
    m.box(x-0.95, -d/2-0.6, -0.4, x+0.95, -d/2, 0.12, STONE)
    arch(m, x, -d/2-0.1, h+0.1, 0.8, STONE, 0.24)
    for t in (0.5, 1.1, 1.7):
        for dx in (-0.4, 0.0, 0.4):
            m.box(x+dx-0.04, -d/2-0.15, t, x+dx+0.04, -d/2-0.12, t+0.08, DARK)

def house(name, w, d, floors, wall, pitched=False, awning=None, extra=False, top_kind=None):
    m = M()
    block(m, w, d, 3.0*floors, wall, 0.0, not pitched)
    door(m, d)
    for i in range(floors):
        windows(m, w, d, 1.1 + 3.0*i, max(2, int(w/2.6)) | 1)
        if i:
            m.box(-w/2-0.08, -d/2-0.08, 3.0*i-0.12, w/2+0.08, d/2+0.08, 3.0*i+0.08, STONE)
    top = 3.0*floors
    if top_kind == "wind":
        windtower(m, w*0.22, d*0.15, top, wall)
        windtower(m, -w*0.25, d*0.15, top, wall)
    elif top_kind == "dome":
        m.prism((0, 0, top), (0, 0, top+0.8), w*0.27, w*0.27, wall, 14)
        dome(m, 0, 0, top+0.8, w*0.27, wall)
    if pitched:
        a, b, r = w/2+0.4, d/2+0.4, top+2.0
        m.face([(-a,-b,top), (a,-b,top), (a,0,r), (-a,0,r)], ROOF)
        m.face([(a,b,top), (-a,b,top), (-a,0,r), (a,0,r)], ROOF)
        m.face([(a,-b,top), (a,b,top), (a,0,r)], wall)
        m.face([(-a,b,top), (-a,-b,top), (-a,0,r)], wall)
    elif extra:
        block(m, w*0.45, d*0.55, 2.4, wall, top)
    if awning is not None:
        m.face([(-w/2+0.3,-d/2,2.7), (-w/2+0.3,-d/2-1.6,2.3), (w/2-0.3,-d/2-1.6,2.3), (w/2-0.3,-d/2,2.7)], awning)
        for x in (-w/2+0.4, w/2-0.4):
            m.prism((x,-d/2-1.5,-0.3), (x,-d/2-1.5,2.32), 0.07, 0.07, WOOD, 6)
    m.done(name)

house("H_mud", 6, 5, 1, MUD)
house("H_plaster", 8, 6, 2, PLASTER, extra=True)
house("H_brick", 7, 6, 2, BRICK, pitched=True)
house("H_stone", 9, 7, 1, STONE, extra=True)
house("H_tall", 7, 7, 3, PLASTER, top_kind="wind")
house("H_dome", 8, 7, 1, PLASTER, top_kind="dome")
house("H_shop", 8, 5, 1, MUD, awning=CLOTH[0])
house("H_shop2", 7, 5, 2, BRICK, awning=CLOTH[1])
house("BigHouse", 18, 11, 2, PLASTER, awning=CLOTH[2], extra=True)

def ring_merlons(m, r, z, mat, n=12):
    for k in range(n):
        t = 6.283*k/n
        x, y = r*math.cos(t), r*math.sin(t)
        m.box(x-0.3, y-0.3, z, x+0.3, y+0.3, z+0.7, mat)

m = M(); m.prism((0,0,-2), (0,0,9), 2.9, 2.4, MUD, 16); m.prism((0,0,9), (0,0,9.5), 2.8, 2.8, MUD, 16)
ring_merlons(m, 2.5, 9.5, MUD)
for k in range(6):
    t = 6.283*k/6
    m.box(2.45*math.cos(t)-0.15, 2.45*math.sin(t)-0.15, 7.2, 2.45*math.cos(t)+0.15, 2.45*math.sin(t)+0.15, 8.1, DARK)
m.done("Tower")
m = M(); m.box(-5, -0.6, -2, 5, 0.6, 3.6, MUD); m.box(-5, -0.75, 3.4, 5, 0.75, 3.65, MUD)
for k in range(8):
    m.box(-4.85+k*1.25, -0.65, 3.65, -4.15+k*1.25, -0.25, 4.35, MUD)
m.done("Wall")
m = M()
for x in (-5, 3):
    m.box(x, -1, -2, x+2, 1, 6, MUD)
m.box(-3, -0.8, 4.4, 3, 0.8, 6, MUD); arch(m, 0, -0.85, 3.0, 3.0, STONE, 0.5); m.box(-3.2, -1, 4.1, 3.2, 1, 4.4, WOOD); m.done("Gate")
m = M(); m.prism((0,0,-0.5), (0,0,0.9), 1.1, 1.1, STONE, 12); m.prism((0,0,0.9), (0,0,0.91), 0.85, 0.85, DARK, 12)
for x in (-1, 1):
    m.prism((x,0,0), (x,0,2.4), 0.09, 0.09, WOOD)
m.prism((-1.1,0,2.2), (1.1,0,2.2), 0.08, 0.08, WOOD); m.box(-1.3,-0.9,2.4,1.3,0.9,2.55,ROOF); m.done("Well")
for i in range(3):
    m = M(); m.box(-1.4,-0.7,0,1.4,0.7,0.85,WOOD)
    for x in (-1.45, 1.45):
        for y in (-0.75, 0.75):
            m.prism((x,y,-0.3), (x,y,2.4), 0.06, 0.06, WOOD, 6)
    m.face([(-1.7,1.0,2.6), (-1.7,-1.1,2.2), (1.7,-1.1,2.2), (1.7,1.0,2.6)], CLOTH[i])
    for k in range(12):
        x, y = -1.15 + (k%6)*0.46, -0.3 + (k//6)*0.5
        m.prism((x,y,0.85), (x,y,1.05), 0.17, 0.12, STRAW if (k+i)%3 else CLOTH[(i+1)%3], 8)
    m.done("Stall%d" % i)
m = M(); m.box(-0.5,-0.5,0,0.5,0.5,1,WOOD)
for z in (0.02, 0.9):
    m.box(-0.54,-0.54,z,0.54,0.54,z+0.09,BARK)
m.done("Crate")
m = M(); m.prism((0,0,0),(0,0,0.55),0.34,0.44,WOOD,10); m.prism((0,0,0.55),(0,0,1.1),0.44,0.34,WOOD,10)
for z in (0.2, 0.85):
    m.prism((0,0,z),(0,0,z+0.07),0.43,0.43,DARK,10)
m.done("Barrel")
m = M(); m.prism((0,0,0),(0,0,0.5),0.22,0.42,CLAY,10); m.prism((0,0,0.5),(0,0,0.95),0.42,0.16,CLAY,10); m.prism((0,0,0.95),(0,0,1.1),0.16,0.21,CLAY,10); m.done("Jar")
m = M(); m.box(-1,-0.3,0.4,1,0.3,0.52,WOOD); m.box(-1,0.22,0.52,1,0.3,1.0,WOOD)
for x in (-0.85, 0.75):
    m.box(x,-0.28,-0.1,x+0.1,0.28,0.4,BARK)
m.done("Bench")
m = M(); m.box(-1.2,-0.7,0.55,1.2,0.7,0.7,WOOD)
for y in (-0.7, 0.62):
    m.box(-1.2,y,0.7,1.2,y+0.08,1.15,WOOD)
for y in (-0.95, 0.8):
    m.prism((0,y,0.55),(0,y+0.15,0.55),0.55,0.55,BARK,14)
m.prism((1.2,0,0.6),(2.4,0,0.25),0.06,0.06,WOOD,6); m.done("Cart")
m = M(); m.prism((0,0,-0.3),(0,0,3.0),0.09,0.07,WOOD); m.box(-0.18,-0.18,3.0,0.18,0.18,3.4,LAMP); m.box(-0.26,-0.26,3.4,0.26,0.26,3.5,DARK); m.done("Lamp")
m = M()
for x in (-2.2, 0, 2.2):
    m.prism((x,0,-0.6),(x,0,1.15),0.09,0.08,BARK,6)
for z in (0.45, 0.9):
    m.box(-2.3,-0.05,z,2.3,0.05,z+0.14,WOOD)
m.done("Fence")
m = M(); m.prism((-0.8,0,0.55),(0.8,0,0.55),0.65,0.65,STRAW,12); m.done("Hay")

TENT_D = tex("tent_dark", FABRIC, ["fabric"], (0.09, 0.07, 0.05))
TENT_L = tex("tent_light", FABRIC, ["fabric"], (0.62, 0.5, 0.32))
GREEN = flat("veg", (0.05, 0.16, 0.03), 0.9)
REED = flat("reed", (0.28, 0.27, 0.09), 0.9)
RUG2 = flat("rug_line", (0.55, 0.42, 0.22))

def pot(m, x, y, s, mat):
    for z0, z1, r0, r1 in ((0, .45, .2, .4), (.45, .8, .4, .18), (.8, .95, .18, .23)):
        m.prism((x,y,z0*s), (x,y,z1*s), r0*s, r1*s, mat, 10)

def sack(m, x, y, fill):
    m.prism((x,y,0), (x,y,0.3), 0.28, 0.34, TENT_L, 9); m.prism((x,y,0.3), (x,y,0.55), 0.34, 0.27, TENT_L, 9)
    m.prism((x,y,0.55), (x,y,0.68), 0.25, 0.05, fill, 9)

def rug(m, x0, y0, x1, y1, mat):
    m.box(x0, y0, -0.05, x1, y1, 0.06, mat)
    for t in (0.2, 0.5, 0.8):
        x = x0 + (x1-x0)*t
        m.box(x-0.07, y0+0.1, 0.06, x+0.07, y1-0.1, 0.066, RUG2)

m = M(); rug(m, -1.6, -1.1, 1.6, 0.6, CLOTH[0])
for i, (x, y) in enumerate([(-1.2,0), (-0.5,0.15), (0.2,-0.05)]):
    sack(m, x, y, [STRAW, CLOTH[0], BARK][i])
for x, y, s in ((0.9,0.2,1.2), (1.35,-0.35,0.8), (-1.1,-0.7,0.7), (0.5,-0.6,0.55)):
    pot(m, x, y, s, CLAY)
for k, x in enumerate((-0.4, 0.05)):
    m.prism((x,0.65,0), (x,0.55,1.6), 0.18, 0.18, CLOTH[k+1], 9)
m.done("Goods")
m = M()
for x, y, s in ((0,0,1.3), (0.6,0.2,0.9), (-0.55,0.15,1.0), (0.2,-0.55,0.7)):
    pot(m, x, y, s, CLAY)
m.done("Pots")
m = M(); rug(m, -2.4, -1.8, 2.4, 1.8, CLOTH[0])
for x in (-2.3, 1.7):
    m.box(x, -1.4, 0.06, x+0.6, 1.4, 0.45, CLOTH[1]); m.box(x+(0 if x < 0 else 0.45), -1.4, 0.45, x+(0.15 if x < 0 else 0.6), 1.4, 0.85, CLOTH[2])
m.box(-0.7,-0.45,0.35,0.7,0.45,0.45,WOOD)
for x in (-0.6, 0.55):
    for y in (-0.35, 0.3):
        m.box(x, y, 0.06, x+0.06, y+0.06, 0.35, WOOD)
pot(m, 0.3, 0.1, 0.35, ROOF); pot(m, -0.2, -0.1, 0.25, ROOF)
for x in (-2.7, 2.7):
    for y in (-2.1, 2.1):
        m.prism((x,y,-0.4), (x,y,2.7), 0.09, 0.08, WOOD, 6)
for k in range(16):
    m.box(-2.9+k*0.37, -2.3, 2.7, -2.66+k*0.37, 2.3, 2.76, STRAW)
m.done("Majlis")
m = M(); m.box(-1,-0.5,0.35,1,0.5,0.5,WOOD); m.box(-0.95,-0.45,0.5,0.95,0.45,0.62,CLOTH[2]); m.box(-0.9,-0.35,0.62,-0.55,0.35,0.74,CLOTH[1])
for x in (-1.0, 0.9):
    for y in (-0.5, 0.4):
        m.box(x, y, -0.1, x+0.1, y+0.1, 0.35, WOOD)
for z in (0.0, 0.55, 1.1, 1.65):
    m.box(1.5,-0.25,z,2.7,0.25,z+0.07,WOOD)
    pot(m, 1.85, 0, 0.0001, MUD)
    m.box(1.7,-0.18,z+0.07,2.05,0.18,z+0.32,TENT_L); m.box(2.2,-0.15,z+0.07,2.5,0.15,z+0.38,MUD)
for x in (1.5, 2.64):
    m.box(x,-0.25,-0.1,x+0.06,0.25,1.75,WOOD)
m.done("Furniture")
m = M()
for k in range(10):
    x0, x1 = -2.5+k*0.5, -2.0+k*0.5
    mat = TENT_D if k % 2 else TENT_L
    for y, s in ((-2.2, -1), (2.2, 1)):
        h0, h1 = 2.3 - 0.35*abs(x0)/2.5, 2.3 - 0.35*abs(x1)/2.5
        m.face([(x0,y,0.9), (x1,y,0.9), (x1,0,h1), (x0,0,h0)], mat)
        if s > 0:
            m.face([(x0,y,-0.3), (x1,y,-0.3), (x1,y,0.9), (x0,y,0.9)], mat)
for x in (-2.5, 2.5):
    m.face([(x,-2.2,-0.3), (x,0,-0.3), (x,0,1.95), (x,-2.2,0.9)], TENT_D)
    m.face([(x,0,-0.3), (x,2.2,-0.3), (x,2.2,0.9), (x,0,1.95)], TENT_D)
for x in (-2.4, 0, 2.4):
    m.prism((x,-2.2,-0.3), (x,-2.2,0.95), 0.06, 0.06, WOOD, 6)
rug(m, -1.8, -1.6, 1.8, 1.4, CLOTH[0]); pot(m, 1.2, 0.8, 0.9, CLAY); sack(m, -1.3, 0.9, STRAW)
m.done("Tent")
m = M()
for x0, y0, x1, y1 in ((-5,-4,5,-3.6), (-5,3.6,5,4), (-5,-4,-4.6,4), (4.6,-4,5,4)):
    m.box(x0, y0, -1.5, x1, y1, 0.9, MUD)
for r in range(6):
    y = -3.0 + r*1.15
    m.box(-4.2, y-0.32, -0.2, 4.2, y+0.32, 0.1, BARK)
    for k in range(13):
        x = -3.9 + k*0.65
        m.prism((x,y,0.05), (x,y,0.25+0.2*random.random()), 0.24, 0.05, GREEN, 6)
m.done("Garden")
m = M()
for k in range(30):
    a, r = random.random()*6.283, random.random()*0.5
    m.prism((math.cos(a)*r*0.3, math.sin(a)*r*0.3, -0.1), (math.cos(a)*r*1.6, math.sin(a)*r*1.6, 0.35+random.random()*0.45), 0.025, 0.004, REED, 4)
m.done("Shrub")
m = M()
for k in range(40):
    x, y = random.uniform(-0.9, 0.9), random.uniform(-0.9, 0.9)
    m.prism((x,y,-0.4), (x+random.uniform(-.2,.2), y+random.uniform(-.2,.2), 1.0+random.random()*0.9), 0.03, 0.008, REED if k % 4 else GREEN, 4)
m.done("Reeds")
m = M()
hull = [(-4.5,0.1), (-3,1.0), (0,1.35), (2.8,1.0), (4.6,0.1)]
for (x0,w0), (x1,w1) in zip(hull, hull[1:]):
    for s in (-1, 1):
        q = [(x0,s*w0*0.55,-0.4), (x1,s*w1*0.55,-0.4), (x1,s*w1,0.7), (x0,s*w0,0.7)]
        m.face(q if s < 0 else q[::-1], BARK)
    m.face([(x0,-w0*0.9,0.45), (x1,-w1*0.9,0.45), (x1,w1*0.9,0.45), (x0,w0*0.9,0.45)], WOOD)
m.prism((0.3,0,0.4), (0.3,0,6.2), 0.11, 0.07, WOOD)
m.prism((-2.2,0,3.0), (2.6,0,7.0), 0.06, 0.04, WOOD)
tri = [(-2.2,0.05,3.0), (2.6,0.05,7.0), (2.2,0.05,1.5)]
SAIL = flat("sail", (0.7, 0.62, 0.45), 0.9)
SAIL.use_backface_culling = False
m.face(tri, SAIL)
m.done("Boat")

def rv(s):
    return [random.uniform(-s, s) for _ in range(3)]

for i, (leaf, height, spread) in enumerate([(LEAF, 4.2, 2.4), (LEAF2, 3.0, 2.0), (LEAF, 6.0, 2.8)]):
    m = M()
    m.prism((0,0,-0.5), (0.15,0,height*0.6), 0.28, 0.17, BARK)
    for k in range(5):
        a = k*1.26
        tip = (math.cos(a)*spread*0.6, math.sin(a)*spread*0.6, height*(0.8+0.07*(k%3)))
        m.prism((0.15,0,height*(0.4+0.05*k)), tip, 0.11, 0.04, BARK, 6)
    for _ in range(46):
        a, r, t = random.random()*6.283, spread*math.sqrt(random.random()), random.uniform(-1, 1)
        c = (math.cos(a)*r, math.sin(a)*r, height + t*spread*0.55*math.sqrt(1-(r/spread)**2*0.6))
        u = rv(1.0)
        w = rv(1.0)
        k = sum(x*y for x, y in zip(u, w)) / max(sum(x*x for x in u), 0.01)
        w = [y - k*x for x, y in zip(u, w)]
        lu, lw = math.sqrt(sum(x*x for x in u)) or 1, math.sqrt(sum(x*x for x in w)) or 1
        m.card(c, [x/lu*0.85 for x in u], [x/lw*0.85 for x in w], leaf)
    m.done("Tree%d" % i)

for i, height in enumerate([6.5, 9.0]):
    m = M()
    prev = (0, 0, -0.5)
    for k in range(1, 7):
        p = (0.09*k*k*0.35, 0, height*k/6)
        m.prism(prev, p, 0.27-0.012*k, 0.25-0.012*k, BARK)
        prev = p
    for k in range(22):
        a = k*2.4
        up = 0.9 - (k % 3)*0.55
        dx, dy = math.cos(a), math.sin(a)
        side = (-dy, dx, 0)
        pts = [(prev[0]+dx*r, prev[1]+dy*r, prev[2]+z) for r, z in ((0, 0), (1.1, up), (2.2, up*1.1-0.35), (3.2, up*0.6-1.2))]
        for j in range(3):
            q = [tuple(pts[j][n]-side[n]*0.75 for n in range(3)), tuple(pts[j+1][n]-side[n]*0.75 for n in range(3)),
                 tuple(pts[j+1][n]+side[n]*0.75 for n in range(3)), tuple(pts[j][n]+side[n]*0.75 for n in range(3))]
            m.face(q, FROND, [(j/3, 0), ((j+1)/3, 0), ((j+1)/3, 1), (j/3, 1)])
    m.done("Palm%d" % i)

MODELS = json.loads(get("https://api.polyhaven.com/assets?t=models"))

def real(name, wanted, words, height, tris=1500):
    ids = [s for s in wanted if s in MODELS] or sorted(s for s in MODELS if all(w in s.lower() for w in words))
    if not ids:
        print("MODEL none", name)
        return
    try:
        g = json.loads(get("https://api.polyhaven.com/files/" + ids[0]))["gltf"]["1k"]["gltf"]
        d = f"{out}/m_{name}"
        files = dict(g.get("include", {}))
        files["model.gltf"] = g
        for path, info in files.items():
            p = os.path.join(d, path)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, "wb").write(get(info["url"]))
        before = set(o.name for o in bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=d + "/model.gltf")
        new = [o for o in bpy.data.objects if o.name not in before]
        names = [o.name for o in new]
        meshes = [o for o in new if o.type == "MESH"]
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if len(meshes) > 1:
            bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active
        for nm in names:
            x = bpy.data.objects.get(nm)
            if x and x != o:
                bpy.data.objects.remove(x)
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        if n > tris:
            mod = o.modifiers.new("d", "DECIMATE")
            mod.ratio = tris / n
            bpy.ops.object.modifier_apply(modifier=mod.name)
        vs = [v.co for v in o.data.vertices]
        lo = [min(v[i] for v in vs) for i in range(3)]
        hi = [max(v[i] for v in vs) for i in range(3)]
        k = height / max(hi[2] - lo[2], 1e-3)
        for v in o.data.vertices:
            v.co = ((v.co.x - (lo[0]+hi[0])/2)*k, (v.co.y - (lo[1]+hi[1])/2)*k, (v.co.z - lo[2])*k)
        for m in o.data.materials:
            for node in m.node_tree.nodes:
                if node.type == "TEX_IMAGE" and node.image and node.image.size[0] > 512:
                    node.image.scale(512, 512)
                    node.image.pack()
        old = bpy.data.objects.get(name)
        if old and old != o:
            bpy.data.objects.remove(old)
        o.name = name
        o.data.name = name
        print("MODEL", name, ids[0], n)
    except Exception as e:
        print("MODEL fail", name, e)

real("Barrel", ["Barrel_01", "wooden_barrels_01"], ["barrel"], 1.1)
real("Crate", ["wooden_crate_02", "wooden_crate_01"], ["crate"], 0.9)
real("Jar", ["ceramic_vase_01", "antique_ceramic_vase_01"], ["vase"], 1.0)
real("Bench", ["painted_wooden_bench", "wooden_bench"], ["bench"], 0.95)
real("Pots", ["wicker_basket_01", "wicker_basket_02"], ["basket"], 0.6)
real("Cabinet", ["GothicCabinet_01", "wooden_display_shelves_01"], ["shelves"], 1.9, 2500)
real("Table", ["wooden_table_02", "WoodenTable_01"], ["table"], 0.85)
real("Chair", ["WoodenChair_01", "painted_wooden_chair_01"], ["chair"], 1.1)
real("Chest", ["treasure_chest"], ["chest"], 0.8, 2500)
real("Bucket", ["wooden_bucket_01"], ["bucket"], 0.55)

# تخفيف الثقل: سقف لدقة الخامات
for img in bpy.data.images:
    w, h = img.size
    if max(w, h) > 1024:
        img.scale(w * 1024 // max(w, h), h * 1024 // max(w, h))
        img.pack()

# أشجار Poly Haven الحقيقية: نخفّف أوراقها (نبقي جزءًا من البطاقات ونكبّره) ونبسّط الجذع
MODELS_SEEN = set()
def tree_real(name, wanted, words, height, leaf_tris=3500, wood_tris=900):
    ids = [s for s in wanted if s in MODELS] + sorted(s for s in MODELS if all(w in s.lower() for w in words) and s not in wanted)
    try:
        # لا نأخذ النماذج الضخمة: تبطئ البناء حتى تنتهي مهلته
        for i in ids:
            if i in MODELS_SEEN:
                continue
            g = json.loads(get("https://api.polyhaven.com/files/" + i))["gltf"]["1k"]["gltf"]
            mb = sum(x.get("size", 0) for x in g.get("include", {}).values()) / 1e6
            print("TREE size", i, round(mb, 1), flush=True)
            if mb <= 35:
                break
        else:
            print("TREE none", name, flush=True)
            return
        MODELS_SEEN.add(i)
        ids = [i]
        d = f"{out}/t_{name}"
        files = dict(g.get("include", {}))
        files["model.gltf"] = g
        for path, info in files.items():
            p = os.path.join(d, path)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, "wb").write(get(info["url"]))
        before = set(o.name for o in bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=d + "/model.gltf")
        names = [o.name for o in bpy.data.objects if o.name not in before]
        meshes = [bpy.data.objects[n] for n in names if bpy.data.objects[n].type == "MESH"]
        V, F, UV, MI, mats = [], [], [], [], []
        for o in meshes:
            me, base = o.data, len(V)
            V += [o.matrix_world @ v.co for v in me.vertices]
            uvl = me.uv_layers.active.data if me.uv_layers else None
            for p in me.polygons:
                mat = me.materials[p.material_index]
                if mat not in mats:
                    mats.append(mat)
                F.append([base + i for i in p.vertices])
                UV.append([tuple(uvl[i].uv) for i in p.loop_indices] if uvl else [(0, 0)] * len(p.vertices))
                MI.append(mats.index(mat))
        root = list(range(len(V)))
        def find(a):
            while root[a] != a:
                root[a] = root[root[a]]
                a = root[a]
            return a
        for f in F:
            r = find(f[0])
            for i in f[1:]:
                root[find(i)] = r
        isl = {}
        for k, f in enumerate(F):
            isl.setdefault(find(f[0]), []).append(k)
        cards = [v for v in isl.values() if len(v) <= 80]
        wood = [k for v in isl.values() if len(v) > 80 for k in v]
        random.shuffle(cards)
        keep, n = [], 0
        for v in cards:
            if n >= leaf_tris:
                break
            keep.append(v)
            n += sum(len(F[k]) - 2 for k in v)
        total = sum(len(F[k]) - 2 for v in cards for k in v)
        grow = min(3.2, max(1.0, (total / max(n, 1)) ** 0.5))
        for x in names:
            bpy.data.objects.remove(bpy.data.objects[x])
        def make(nm, faces, pts):
            used = sorted({i for k in faces for i in F[k]})
            mp = {v: j for j, v in enumerate(used)}
            me = bpy.data.meshes.new(nm)
            me.from_pydata([pts[i] for i in used], [], [[mp[i] for i in F[k]] for k in faces])
            for m in mats:
                me.materials.append(m)
            layer = me.uv_layers.new()
            layer.data.foreach_set("uv", [c for k in faces for uv in UV[k] for c in uv])
            me.polygons.foreach_set("material_index", [MI[k] for k in faces])
            o = bpy.data.objects.new(nm, me)
            bpy.context.scene.collection.objects.link(o)
            return o
        pts = list(V)
        for v in keep:
            ids_v = {i for k in v for i in F[k]}
            c = sum((V[i] for i in ids_v), V[F[v[0]][0]] * 0) / len(ids_v)
            for i in ids_v:
                pts[i] = c + (V[i] - c) * grow
        parts = [make("leaves", [k for v in keep for k in v], pts)] if keep else []
        if wood:
            w = make("wood", wood, pts)
            wt = sum(len(F[k]) - 2 for k in wood)
            if wt > wood_tris:
                bpy.context.view_layer.objects.active = w
                mod = w.modifiers.new("d", "DECIMATE")
                mod.ratio = wood_tris / wt
                bpy.ops.object.modifier_apply(modifier=mod.name)
            parts.append(w)
        bpy.ops.object.select_all(action="DESELECT")
        for o in parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        if len(parts) > 1:
            bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active
        vs = [v.co for v in o.data.vertices]
        lo = [min(v[i] for v in vs) for i in range(3)]
        hi = [max(v[i] for v in vs) for i in range(3)]
        k = height / max(hi[2] - lo[2], 1e-3)
        for v in o.data.vertices:
            v.co = ((v.co.x - (lo[0]+hi[0])/2)*k, (v.co.y - (lo[1]+hi[1])/2)*k, (v.co.z - lo[2])*k - 0.2)
        for m in o.data.materials:
            for node in m.node_tree.nodes:
                if node.type == "TEX_IMAGE" and node.image and node.image.size[0] > 512:
                    node.image.scale(512, 512)
                    node.image.pack()
        old = bpy.data.objects.get(name)
        if old and old != o:
            bpy.data.objects.remove(old)
        o.name = name
        o.data.name = name
        print("TREE", name, ids[0], total, "->", n, "grow", round(grow, 2), flush=True)
    except Exception as e:
        print("TREE fail", name, e)

tree_real("Tree0", ["tree_small_02", "island_tree_01"], ["tree"], 5.5)
tree_real("Tree1", ["island_tree_02", "island_tree_03"], ["sapling"], 4.0)
tree_real("Tree2", ["pine_sapling_medium", "fir_sapling_medium", "pine_sapling_small"], ["pine"], 8.0)

# بيوت صينية: جدران بيضاء وأعمدة حمراء وأسقف قرميد داكنة منحنية
TILE = tex("cntile", ["roof_tiles_14", "grey_roof_tiles", "clay_roof_tiles_02"], ["roof"], (0.34, 0.37, 0.4))
WHITE = tex("cnwall", ["white_plaster_02", "painted_plaster_wall"], ["plaster"], (1.0, 0.98, 0.94))
WOOD = tex("cnwood", ["wood_planks_grey", "weathered_planks"], ["planks"], (0.45, 0.2, 0.14))
STONE = tex("cnstone", ["stone_wall", "castle_wall_slates"], ["stone"], (0.75, 0.75, 0.73))

def cn_roof(m, w, d, z, rise, lift):
    nx, ny = 10, 6
    def pt(u, v):
        return (u * (w/2 + 0.9), v * (d/2 + 0.9), z + rise * (1 - abs(v)) ** 1.6 + lift * abs(u) ** 4 * abs(v) ** 2)
    for i in range(nx):
        for j in range(ny):
            u0, u1 = -1 + 2*i/nx, -1 + 2*(i+1)/nx
            v0, v1 = -1 + 2*j/ny, -1 + 2*(j+1)/ny
            q = [pt(u0, v0), pt(u1, v0), pt(u1, v1), pt(u0, v1)]
            m.face(q, TILE, [(p[0]/2, p[1]/2) for p in q])
    m.prism((-w/2 - 0.5, 0, z + rise + 0.05), (w/2 + 0.5, 0, z + rise + 0.05), 0.16, 0.16, TILE)

def cn_block(m, w, d, z0, h, mat):
    c = [(-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2)]
    for i in range(4):
        a, b = c[i], c[(i+1) % 4]
        L = math.dist(a, b)
        m.face([(a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z0+h), (a[0], a[1], z0+h)], mat, [(0, 0), (L/2.5, 0), (L/2.5, h/2.5), (0, h/2.5)])

for idx, (w, d, floors) in enumerate([(8.0, 5.5, 1), (7.0, 5.0, 2)]):
    m = M()
    cn_block(m, w + 0.8, d + 0.8, -0.8, 1.2, STONE)
    z = 0.4
    for fl in range(floors):
        cn_block(m, w, d, z, 2.8, WHITE)
        for k in range(5):
            x = -w/2 + k * w / 4
            for sy in (-1, 1):
                m.prism((x, sy*(d/2 + 0.06), z), (x, sy*(d/2 + 0.06), z + 2.8), 0.11, 0.11, WOOD)
                if k < 4:
                    y = sy*(d/2 + 0.03)
                    m.face([(x+0.45, y, z+0.9), (x+w/4-0.45, y, z+0.9), (x+w/4-0.45, y, z+2.1), (x+0.45, y, z+2.1)], WOOD)
        z += 2.8
        cn_roof(m, w, d, z, 0.7 if fl < floors - 1 else 2.0, 0.7)
        z += 0.45
        w, d = w - 0.9, d - 0.7
    m.done("CnHouse%d" % idx)

# جسر حجري مقوّس
m = M()
for i in range(16):
    x0, x1 = -10 + 20*i/16, -10 + 20*(i+1)/16
    z0, z1 = 3.2*(1 - (x0/10)**2), 3.2*(1 - (x1/10)**2)
    m.face([(x0, -2, z0), (x1, -2, z1), (x1, 2, z1), (x0, 2, z0)], STONE, [(x0/2, 0), (x1/2, 0), (x1/2, 2), (x0/2, 2)])
    for sy in (-2, 2):
        m.face([(x0, sy, z0-0.7), (x1, sy, z1-0.7), (x1, sy, z1+0.8), (x0, sy, z0+0.8)], STONE, [(x0/2, 0), (x1/2, 0), (x1/2, 0.8), (x0/2, 0.8)])
m.done("CnBridge")

bpy.ops.export_scene.gltf(filepath=out + "/town.glb", export_format="GLB", export_yup=True, export_image_format="AUTO")

# معاينة
x = y = 0.0
for k, o in enumerate(bpy.context.scene.collection.objects):
    o.location = ((k % 8)*14, (k // 8)*15, 0)
sc = bpy.context.scene
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.location = (49, -70, 68)
cam.rotation_euler = (math.radians(58), 0, 0)
cam.data.lens = 35
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3.5
sun.rotation_euler = (math.radians(50), math.radians(-30), 0)
sc.collection.objects.link(sun)
wd = bpy.data.worlds.new("w")
wd.use_nodes = True
wd.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.65, 0.85, 1)
sc.world = wd
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 4
sc.render.resolution_percentage = 60
sc.cycles.use_denoising = False
sc.render.resolution_x, sc.render.resolution_y = 1280, 800
sc.render.filepath = out + "/town.png"
bpy.ops.render.render(write_still=True)
for f in os.listdir(out):
    if f not in ("town.glb", "town.png"):
        p = os.path.join(out, f)
        shutil.rmtree(p) if os.path.isdir(p) else os.remove(p)
