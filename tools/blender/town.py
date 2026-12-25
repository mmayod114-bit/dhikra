# طقم مدن وقرى وأشجار وأغراض بخامات Poly Haven — كل صنف كائن واحد ليُكرَّر بكفاءة
import bpy, sys, os, json, math, random, urllib.request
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
    hits = [s for s in ASSETS if all(w in s for w in words)]
    return sorted(hits)[0]

def tex(name, wanted, words, tint=(1, 1, 1)):
    s = slug(wanted, words)
    f = json.loads(get("https://api.polyhaven.com/files/" + s))
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.9
    for key, sock in (("Diffuse", "Base Color"), ("nor_gl", "Normal")):
        p = f"{out}/{name}_{key}.jpg"
        open(p, "wb").write(get(f[key]["1k"]["jpg"]["url"]))
        img = bpy.data.images.load(p)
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
    N = 128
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
    if palm:  # سعفة: ساق وسطي ووريقات مائلة
        for x in range(4, 124, 4):
            w = 56 * math.sin(math.pi * x / 132) + 6
            for s in (1, -1):
                blob(x + 8, 64 + s * w * 0.5, s * 1.1, w * 0.55, 2.6, random.uniform(0.75, 1.25))
        for x in range(2, 126, 2):
            blob(x, 64, 0, 3, 1.6, 1.3)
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

PLASTER = tex("plaster", ["beige_wall_001", "painted_plaster_wall"], ["plaster"])
MUD = tex("mud", ["clay_plaster", "brown_mud_02"], ["mud"])
STONE = tex("stone", ["sandstone_blocks_05", "rock_wall_08"], ["wall"])
BRICK = tex("brick", ["red_brick_03", "brick_wall_02"], ["brick"])
WOOD = tex("wood", ["weathered_brown_planks", "wood_planks"], ["planks"])
BARK = tex("bark", ["bark_brown_02", "bark_willow"], ["bark"])
ROOF = tex("roof", ["clay_roof_tiles_02", "roof_tiles_14"], ["roof"])
DARK = flat("dark", (0.015, 0.012, 0.01), 0.6)
CLOTH = [flat("cloth%d" % i, c) for i, c in enumerate([(0.35, 0.06, 0.04), (0.04, 0.16, 0.22), (0.55, 0.38, 0.1)])]
LAMP = flat("lampglow", (1.0, 0.62, 0.25), 0.5, 3.0)
STRAW = flat("straw", (0.45, 0.32, 0.08))
LEAF = leaves("leaf_a", (0.09, 0.2, 0.04))
LEAF2 = leaves("leaf_b", (0.2, 0.26, 0.06))
FROND = leaves("frond", (0.11, 0.24, 0.06), True)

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
            m.box(x-0.6, y+s*0.0-0.1, z-0.12, x+0.6, y+0.1, z, WOOD)
            m.box(x-0.04, y-0.06, z, x+0.04, y+0.06, z+1.0, WOOD)
            for side in (-0.68, 0.46):
                m.box(x+side, y-0.07, z, x+side+0.22, y+0.07, z+1.0, WOOD)

def block(m, w, d, h, wall, z=0.0, parapet=True):
    m.box(-w/2, -d/2, z-1.6 if z == 0 else z, w/2, d/2, z+h, wall)
    top = z + h
    if parapet:
        for x0, y0, x1, y1 in ((-w/2,-d/2,w/2,-d/2+0.25), (-w/2,d/2-0.25,w/2,d/2), (-w/2,-d/2,-w/2+0.25,d/2), (w/2-0.25,-d/2,w/2,d/2)):
            m.box(x0, y0, top, x1, y1, top+0.6, wall)
    for k in range(int(w/1.2)):
        x = -w/2 + 0.6 + k*1.2
        m.prism((x, -d/2-0.35, top-0.25), (x, -d/2, top-0.25), 0.08, 0.08, WOOD, 6)

def door(m, d, x=0.0, h=2.2):
    m.box(x-0.8, -d/2-0.08, 0, x+0.8, -d/2+0.02, h+0.15, STONE)
    m.box(x-0.6, -d/2-0.12, 0, x+0.6, -d/2-0.02, h, WOOD)
    m.box(x-0.95, -d/2-0.6, -0.4, x+0.95, -d/2, 0.12, STONE)

def house(name, w, d, floors, wall, pitched=False, awning=None, extra=False):
    m = M()
    block(m, w, d, 3.0*floors, wall, 0.0, not pitched)
    door(m, d)
    for i in range(floors):
        windows(m, w, d, 1.1 + 3.0*i, max(2, int(w/2.6)) | 1)
        if i:
            m.box(-w/2-0.08, -d/2-0.08, 3.0*i-0.12, w/2+0.08, d/2+0.08, 3.0*i+0.08, STONE)
    top = 3.0*floors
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
house("H_tall", 7, 7, 3, PLASTER, extra=True)
house("H_shop", 8, 5, 1, MUD, awning=CLOTH[0])
house("H_shop2", 7, 5, 2, BRICK, awning=CLOTH[1])
house("BigHouse", 18, 11, 2, PLASTER, awning=CLOTH[2], extra=True)

m = M(); block(m, 4.5, 4.5, 11, STONE)
for x in (-1.8, 1.8):
    for y in (-1.8, 1.8):
        m.box(x-0.15, y-0.15, 11, x+0.15, y+0.15, 13, WOOD)
m.box(-2.6, -2.6, 13, 2.6, 2.6, 13.3, ROOF); door(m, 4.5); m.done("Tower")
m = M(); m.box(-5, -0.6, -2, 5, 0.6, 3.6, STONE)
for k in range(5):
    m.box(-4.7+k*2.1, -0.6, 3.6, -3.6+k*2.1, 0.6, 4.4, STONE)
m.done("Wall")
m = M()
for x in (-5, 3):
    m.box(x, -1, -2, x+2, 1, 6, STONE)
m.box(-3, -0.8, 4.4, 3, 0.8, 6, STONE); m.box(-3.2, -1, 4.1, 3.2, 1, 4.4, WOOD); m.done("Gate")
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
m = M(); m.prism((0,0,0),(0,0,0.5),0.22,0.42,MUD,10); m.prism((0,0,0.5),(0,0,0.95),0.42,0.16,MUD,10); m.prism((0,0,0.95),(0,0,1.1),0.16,0.21,MUD,10); m.done("Jar")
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
    for k in range(14):
        a = k*2.4
        up = 0.9 - (k % 3)*0.55
        dx, dy = math.cos(a), math.sin(a)
        side = (-dy, dx, 0)
        pts = [(prev[0]+dx*r, prev[1]+dy*r, prev[2]+z) for r, z in ((0, 0), (1.1, up), (2.2, up*1.1-0.35), (3.2, up*0.6-1.2))]
        for j in range(3):
            q = [tuple(pts[j][n]-side[n]*0.6 for n in range(3)), tuple(pts[j+1][n]-side[n]*0.6 for n in range(3)),
                 tuple(pts[j+1][n]+side[n]*0.6 for n in range(3)), tuple(pts[j][n]+side[n]*0.6 for n in range(3))]
            m.face(q, FROND, [(j/3, 0), ((j+1)/3, 0), ((j+1)/3, 1), (j/3, 1)])
    m.done("Palm%d" % i)

bpy.ops.export_scene.gltf(filepath=out + "/town.glb", export_format="GLB", export_yup=True, export_image_format="AUTO")

# معاينة
x = y = 0.0
for k, o in enumerate(bpy.context.scene.collection.objects):
    o.location = ((k % 7)*16, (k // 7)*18, 0)
sc = bpy.context.scene
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.location = (48, -75, 62)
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
sc.cycles.samples = 16
sc.cycles.use_denoising = False
sc.render.resolution_x, sc.render.resolution_y = 1280, 800
sc.render.filepath = out + "/town.png"
bpy.ops.render.render(write_still=True)
for f in os.listdir(out):
    if f not in ("town.glb", "town.png"):
        os.remove(os.path.join(out, f))
