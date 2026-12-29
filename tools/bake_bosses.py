# شخصيات الزعماء (آلات فقط) من صور المستخدم ومن قائمة الأنماط العشرة. التشغيل: python3 tools/bake_bosses.py [معاينة.png]
import bpy, bmesh, math, sys, random
import numpy as np
from mathutils import Vector, Matrix, Euler

OUT = "mirage/assets/chars/"
PI = math.pi
# المحاور في بلندر: Z أعلى، الأمام -Y (يصير +Z في المحرك)

def tex(name, rgb, scratch, seed):
    rng = np.random.default_rng(seed)
    n = 256
    def noise(c):
        a = rng.random((c, c))
        i = np.linspace(0, c, n, endpoint=False)
        i0 = i.astype(int); f = i - i0; f = f * f * (3 - 2 * f); i1 = (i0 + 1) % c
        top = a[i0][:, i0] * (1 - f) + a[i0][:, i1] * f
        bot = a[i1][:, i0] * (1 - f) + a[i1][:, i1] * f
        return top * (1 - f[:, None]) + bot * f[:, None]
    v = 0.55 + noise(6) * 0.45 + noise(24) * 0.3 + noise(96) * 0.2
    v /= v.mean()
    col = np.clip(np.array(rgb)[None, None, :] * v[..., None], 0, 1)
    grime = np.clip((noise(10) - 0.55) * 2.5, 0, 1)[..., None]
    col = col * (1 - grime * 0.45) + np.array([0.16, 0.10, 0.05]) * grime * 0.45
    for _ in range(scratch):  # خدوش
        x, y, a, l = rng.random() * n, rng.random() * n, rng.random() * PI, rng.integers(6, 30)
        for t in range(l):
            col[int(y + math.sin(a) * t) % n, int(x + math.cos(a) * t) % n] = np.clip(col[int(y + math.sin(a) * t) % n, int(x + math.cos(a) * t) % n] * 1.5 + 0.05, 0, 1)
    img = bpy.data.images.new(name, n, n, alpha=True)
    img.pixels[:] = np.dstack([col, np.ones((n, n))]).astype(np.float32).ravel()
    img.pack()
    return img

SPEC = {  # لون، معدنية، خشونة، خدوش، توهج
    "brass": ((0.66, 0.47, 0.20), 0.9, 0.34, 90, 0), "bronze": ((0.42, 0.27, 0.14), 0.85, 0.45, 70, 0),
    "iron": ((0.17, 0.15, 0.14), 0.8, 0.5, 80, 0), "clay": ((0.55, 0.39, 0.23), 0.15, 0.85, 30, 0),
    "teal": ((0.08, 0.27, 0.27), 0.55, 0.45, 60, 0), "ochre": ((0.70, 0.45, 0.10), 0.7, 0.42, 70, 0),
    "rubber": ((0.07, 0.06, 0.055), 0.0, 0.92, 20, 0), "cloth": ((0.45, 0.11, 0.07), 0.0, 0.95, 0, 0),
    "parch": ((0.62, 0.50, 0.27), 0.0, 0.95, 0, 0), "red": ((1.0, 0.07, 0.03), 0.0, 0.4, 0, 6),
    "amber": ((1.0, 0.55, 0.08), 0.0, 0.4, 0, 5), "cyan": ((0.08, 0.95, 0.9), 0.0, 0.3, 0, 4)}
MATS = {}

def mat(k):
    if k not in MATS:
        rgb, met, rough, sc, glow = SPEC[k]
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Metallic"].default_value = met
        b.inputs["Roughness"].default_value = rough
        lin = [c ** 2.2 for c in rgb]
        if glow:
            b.inputs["Base Color"].default_value = (*lin, 1)
            b.inputs["Emission Color"].default_value = (*lin, 1)
            b.inputs["Emission Strength"].default_value = glow
        else:
            t = m.node_tree.nodes.new("ShaderNodeTexImage")
            t.image = tex(k, rgb, sc, len(MATS) + 3)
            m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
        if k in ("cloth", "parch"):
            m.use_backface_culling = False
        MATS[k] = m
    return MATS[k]

class Char:
    def __init__(self, name):
        self.name = name
        self.nodes = {"root": (Vector((0, 0, 0)), None)}
        self.geo = {}

    def node(self, name, at, parent="root"):
        self.nodes[name] = (Vector(at), parent)
        return name

    def add(self, node, m, bm, at=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
        # at بإحداثيات العالم (وضع الوقوف)
        M = Matrix.Translation(Vector(at) - self.nodes[node][0]) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1))
        bm.transform(M)
        me = bpy.data.meshes.new("t")
        bm.to_mesh(me)
        bm.free()
        dst = self.geo.setdefault((node, m), bmesh.new())
        dst.from_mesh(me)
        bpy.data.meshes.remove(me)

    # ——— أشكال أساسية بحواف مشطوفة ———
    def box(self, node, m, size, at, rot=(0, 0, 0), bev=0.04, taper=1.0):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co.x *= size[0] * (taper if v.co.z > 0 else 1)
            v.co.y *= size[1] * (taper if v.co.z > 0 else 1)
            v.co.z *= size[2]
        b = min(bev, min(size) * 0.3)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=2, affect="EDGES", profile=0.6)
        self.add(node, m, bm, at, rot)

    def cyl(self, node, m, r, h, at, rot=(0, 0, 0), seg=20, top=None, bev=0.025):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if top is None else top, depth=h)
        rim = [e for e in bm.edges if len(e.link_faces) == 2 and any(len(f.verts) > 4 for f in e.link_faces)]
        if bev > 0 and rim:
            bmesh.ops.bevel(bm, geom=rim, offset=min(bev, h * 0.3, r * 0.3), segments=2, affect="EDGES")
        self.add(node, m, bm, at, rot)

    def ball(self, node, m, r, at, scale=(1, 1, 1), sub=2):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        self.add(node, m, bm, at, (0, 0, 0), scale)

    def torus(self, node, m, R, r, at, rot=(0, 0, 0), seg=32, sec=8):
        bm = bmesh.new()
        vs = [[bm.verts.new(((R + r * math.cos(j * 2 * PI / sec)) * math.cos(i * 2 * PI / seg), (R + r * math.cos(j * 2 * PI / sec)) * math.sin(i * 2 * PI / seg), r * math.sin(j * 2 * PI / sec))) for j in range(sec)] for i in range(seg)]
        for i in range(seg):
            for j in range(sec):
                bm.faces.new((vs[i][j], vs[(i + 1) % seg][j], vs[(i + 1) % seg][(j + 1) % sec], vs[i][(j + 1) % sec]))
        self.add(node, m, bm, at, rot)

    def prism(self, node, m, pts, depth, at, rot=(0, 0, 0)):
        # مضلع في مستوى XZ مبثوق نحو الأمام
        bm = bmesh.new()
        f = bm.faces.new([bm.verts.new((x, depth / 2, z)) for x, z in pts])
        ext = bmesh.ops.extrude_face_region(bm, geom=[f])
        for v in [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]:
            v.co.y -= depth
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.add(node, m, bm, at, rot)

    def tube(self, node, m, pts, r, seg=8):
        P = [Vector(p) for p in pts]
        path = []
        for i in range(len(P) - 1):  # Catmull-Rom
            a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
            for k in range(6):
                t = k / 6
                path.append(0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3))
        path.append(P[-1])
        bm = bmesh.new()
        rings = []
        for i, p in enumerate(path):
            d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            u = d.orthogonal().normalized()
            if rings:
                u = (prev - d * prev.dot(d)).normalized()
            prev = u
            w = d.cross(u)
            rings.append([bm.verts.new(p + (u * math.cos(j * 2 * PI / seg) + w * math.sin(j * 2 * PI / seg)) * r) for j in range(seg)])
        for a, b in zip(rings, rings[1:]):
            for j in range(seg):
                bm.faces.new((a[j], a[(j + 1) % seg], b[(j + 1) % seg], b[j]))
        self.add(node, m, bm)

    # ——— زخارف ———
    def star(self, node, at, r, m="brass", rot=(0, 0, 0), points=8):
        pts = [((r if i % 2 == 0 else r * 0.62) * math.sin(i * PI / points), (r if i % 2 == 0 else r * 0.62) * math.cos(i * PI / points)) for i in range(points * 2)]
        M = Euler(rot).to_matrix()
        self.prism(node, m, pts, 0.04, at, rot)
        self.prism(node, "iron", [(x * 0.6, z * 0.6) for x, z in pts], 0.06, at, rot)
        c = Vector(at) + M @ Vector((0, -0.035, 0))
        self.ball(node, m, r * 0.2, c, (1, 0.6, 1), 1)

    def rivets(self, node, centre, r, n, axis="y", size=0.035, m="brass"):
        for i in range(n):
            a = i * 2 * PI / n
            o = {"y": (math.cos(a) * r, 0, math.sin(a) * r), "z": (math.cos(a) * r, math.sin(a) * r, 0), "x": (0, math.cos(a) * r, math.sin(a) * r)}[axis]
            self.ball(node, m, size, Vector(centre) + Vector(o), (1, 1, 1), 1)

    def plate(self, node, at, w, h, m="bronze", rot=(0, 0, 0), ornament=True):
        hex_ = [(-w / 2, h * 0.25), (-w * 0.3, h / 2), (w * 0.3, h / 2), (w / 2, h * 0.25), (w * 0.36, -h / 2), (-w * 0.36, -h / 2)]
        self.prism(node, "brass", hex_, 0.07, at, rot)
        M = Euler(rot).to_matrix()
        front = Vector(at) + M @ Vector((0, -0.025, 0))
        self.prism(node, m, [(x * 0.84, z * 0.84) for x, z in hex_], 0.07, front, rot)
        if ornament:
            self.star(node, Vector(at) + M @ Vector((0, -0.075, 0)), min(w, h) * 0.26, "brass", rot)

    def lattice(self, node, centre, r, m="brass", lat=3, lon=4, thick=0.03):
        for i in range(lon):
            self.torus(node, m, r, thick, centre, (PI / 2, 0, i * PI / lon), 32, 6)
        for i in range(lat):
            z = (i - (lat - 1) / 2) * r * 0.55
            self.torus(node, m, math.sqrt(r * r - z * z), thick, (centre[0], centre[1], centre[2] + z), (0, 0, 0), 32, 6)

    def chimney(self, node, at, r, h, fire=True):
        self.cyl(node, "iron", r, h, (at[0], at[1], at[2] + h / 2), top=r * 0.85)
        for k in (0.12, 0.55, 0.96):
            self.torus(node, "bronze", r * (1 - 0.15 * k) + 0.02, 0.04, (at[0], at[1], at[2] + h * k))
        if fire:
            self.cyl(node, "amber", r * 0.66, 0.05, (at[0], at[1], at[2] + h + 0.01), bev=0)

    # ——— حركة وأطراف ———
    def piston(self, node, a, b, r=0.09):
        a, b = Vector(a), Vector(b)
        d = b - a
        q = d.to_track_quat("Z", "Y").to_euler()
        self.cyl(node, "iron", r, d.length * 0.62, a + d * 0.31, q, 14)
        self.cyl(node, "brass", r * 0.62, d.length * 0.5, a + d * 0.72, q, 14)
        for p in (a, b):
            self.ball(node, "bronze", r * 1.35, p, (1, 1, 1), 2)

    def joint(self, node, at, r, width, m="bronze"):
        self.cyl(node, m, r, width, at, (0, PI / 2, 0))
        for s in (-1, 1):
            c = (at[0] + s * width * 0.52, at[1], at[2])
            self.torus(node, "brass", r * 0.68, r * 0.09, c, (0, PI / 2, 0), 24, 6)
            self.rivets(node, c, r * 0.4, 6, "x", r * 0.09)
            self.ball(node, "iron", r * 0.22, c, (0.6, 1, 1), 2)

    def wheel(self, name, at, r, w, parent="hips"):
        n = self.node(name, at, parent)
        self.torus(n, "rubber", r * 0.8, r * 0.2, at, (0, PI / 2, 0), 28, 10)
        self.cyl(n, "rubber", r * 0.93, w, at, (0, PI / 2, 0), 28)
        for i in range(18):
            a = i * 2 * PI / 18
            self.box(n, "rubber", (w * 1.08, r * 0.17, r * 0.13), (at[0], at[1] + math.cos(a) * r * 0.97, at[2] + math.sin(a) * r * 0.97), (a - PI / 2, 0, 0), 0.015)
        for s in (-1, 1):
            c = (at[0] + s * w * 0.52, at[1], at[2])
            self.torus(n, "brass", r * 0.6, r * 0.07, c, (0, PI / 2, 0), 28, 6)
            for i in range(6):
                self.box(n, "bronze", (0.04, r * 1.15, r * 0.09), c, (i * PI / 6, 0, 0), 0.012)
            self.ball(n, "brass", r * 0.2, c, (0.7, 1, 1), 2)

    def track(self, node, x, y0, y1, r, w, z=None):
        # سير مجنزر: حلقات على مسار بيضوي
        z = r if z is None else z
        L = y1 - y0
        per = 2 * L + 2 * PI * r
        n = int(per / 0.16)
        for i in range(n):
            s = i * per / n
            if s < L:
                p, a = (y0 + s, z - r), 0
            elif s < L + PI * r:
                t = (s - L) / r
                p, a = (y1 + math.sin(t) * r, z - math.cos(t) * r), t
            elif s < 2 * L + PI * r:
                p, a = (y1 - (s - L - PI * r), z + r), PI
            else:
                t = (s - 2 * L - PI * r) / r
                p, a = (y0 - math.sin(t) * r, z + math.cos(t) * r), PI + t
            self.box(node, "iron", (w, 0.13, 0.07), (x, p[0], p[1]), (a, 0, 0), 0.015)
            self.box(node, "rubber", (w * 0.7, 0.06, 0.05), (x, p[0] - math.sin(a) * -0.05, p[1] - math.cos(a) * 0.05), (a, 0, 0), 0.01)
        wheels = max(2, int(L / (r * 1.25)) + 1)
        for k in range(wheels):
            c = (x, y0 + L * k / (wheels - 1), z)
            self.cyl(node, "bronze", r * 0.78, w * 0.7, c, (0, PI / 2, 0))
            for s in (-1, 1):
                cc = (x + s * w * 0.38, c[1], c[2])
                self.torus(node, "brass", r * 0.5, 0.03, cc, (0, PI / 2, 0), 20, 6)
                self.rivets(node, cc, r * 0.28, 6, "x", 0.03)

    def build(self):
        objs = {}
        for name, (at, parent) in self.nodes.items():
            o = bpy.data.objects.new(self.name if name == "root" else name, None)
            bpy.context.scene.collection.objects.link(o)
            objs[name] = o
        for name, (at, parent) in self.nodes.items():
            if parent:
                objs[name].parent = objs[parent]
                objs[name].location = at - self.nodes[parent][0]
        for (node, m), bm in self.geo.items():
            uv = bm.loops.layers.uv.new("UVMap")
            bm.normal_update()
            for f in bm.faces:  # إسقاط صندوقي
                ax = max(range(3), key=lambda i: abs(f.normal[i]))
                for l in f.loops:
                    c = l.vert.co
                    l[uv].uv = [(c.y, c.z), (c.x, c.z), (c.x, c.y)][ax]
                f.smooth = False
            me = bpy.data.meshes.new(node + "_" + m)
            bm.to_mesh(me)
            bm.free()
            me.materials.append(mat(m))
            me.set_sharp_from_angle(angle=math.radians(35))
            for p in me.polygons:
                p.use_smooth = True
            o = bpy.data.objects.new(node + "_" + m, me)
            bpy.context.scene.collection.objects.link(o)
            o.parent = objs[node]
        self.root = objs["root"]
        self.objs = list(objs.values()) + [c for o in objs.values() for c in o.children if c.type == "MESH"]
        return self

# ——— هيكل بشري آلي مشترك ———
def skeleton(c, hz=2.0, cz=2.6, shz=3.3, sw=1.05, headz=3.75):
    c.node("hips", (0, 0, hz))
    c.node("torso", (0, 0, hz + 0.25), "hips")
    c.node("head", (0, 0, headz - 0.35), "torso")
    for s, k in ((-1, "L"), (1, "R")):
        c.node("arm_" + k, (s * sw, 0, shz), "torso")
        c.node("fore_" + k, (s * (sw + 0.35), 0, shz - 0.85), "arm_" + k)

def pelvis(c, z, w=1.0):
    c.cyl("hips", "iron", 0.34 * w, 0.4, (0, 0, z + 0.15), seg=24)
    c.box("hips", "clay", (1.0 * w, 0.7 * w, 0.42), (0, 0, z - 0.1), bev=0.12, taper=0.85)
    c.torus("hips", "brass", 0.42 * w, 0.06, (0, 0, z + 0.22))
    c.plate("hips", (0, -0.4 * w, z - 0.12), 0.55 * w, 0.55, "clay")

def legs(c, hz=2.0, w=0.62, m="bronze", thick=1.0):
    for s, k in ((-1, "L"), (1, "R")):
        c.node("leg_" + k, (s * w * 0.75, 0, hz - 0.1), "hips")
        c.node("shin_" + k, (s * w, -0.1, hz * 0.52), "leg_" + k)
        c.joint("leg_" + k, (s * w * 0.75, 0, hz - 0.15), 0.27 * thick, 0.36 * thick)
        c.box("leg_" + k, m, (0.44 * thick, 0.5 * thick, hz * 0.4), (s * w * 0.88, -0.05, hz * 0.73), (0, -s * 0.12, 0), 0.1, 1.15)
        c.plate("leg_" + k, (s * w * 0.9, -0.33 * thick, hz * 0.74), 0.42 * thick, 0.5, m)
        c.joint("shin_" + k, (s * w, -0.1, hz * 0.52), 0.21 * thick, 0.4 * thick, "iron")
        c.box("shin_" + k, m, (0.52 * thick, 0.56 * thick, hz * 0.36), (s * w * 1.04, -0.02, hz * 0.29), bev=0.1, taper=0.82)
        c.plate("shin_" + k, (s * w * 1.04, -0.34 * thick, hz * 0.32), 0.46 * thick, 0.52, m)
        c.piston("shin_" + k, (s * w * 0.9, 0.28, hz * 0.48), (s * w, 0.34, hz * 0.14), 0.07)
        c.box("shin_" + k, "iron", (0.66 * thick, 0.95 * thick, 0.2), (s * w * 1.06, -0.12, 0.11), bev=0.07)
        c.box("shin_" + k, "brass", (0.56 * thick, 0.3, 0.14), (s * w * 1.06, -0.5 * thick, 0.24), bev=0.05)

def arm(c, k, s, sw=1.05, shz=3.3, m="bronze", thick=1.0, hand="fist"):
    a, f = "arm_" + k, "fore_" + k
    x = s * sw
    c.joint(a, (x, 0, shz), 0.33 * thick, 0.4)
    c.ball(a, m, 0.48 * thick, (x + s * 0.12, 0, shz + 0.14), (1, 1, 0.82), 3)
    c.torus(a, "brass", 0.47 * thick, 0.05, (x + s * 0.12, 0, shz + 0.1))
    c.star(a, (x + s * 0.16, -0.48 * thick, shz + 0.16), 0.2 * thick)
    c.piston(a, (x + s * 0.05, 0, shz - 0.25), (x + s * 0.33, 0, shz - 0.78), 0.14 * thick)
    fx = x + s * 0.38
    c.joint(f, (x + s * 0.35, 0, shz - 0.85), 0.23 * thick, 0.38, "iron")
    c.cyl(f, m, 0.34 * thick, 0.75, (fx + s * 0.05, -0.2, shz - 1.22), (-0.5, 0, 0), 24, 0.25 * thick)
    for q in (-0.22, 0.2):
        c.torus(f, "brass", 0.33 * thick, 0.045, (fx + s * 0.05, -0.2 + q * 0.48, shz - 1.22 + q * 0.88), (-0.5, 0, 0))
    h = Vector((fx + s * 0.06, -0.46, shz - 1.68))
    if hand == "fist":
        c.box(f, "iron", (0.46 * thick, 0.44 * thick, 0.36 * thick), h, (-0.5, 0, 0), 0.09)
        for i in range(4):
            c.box(f, "bronze", (0.095 * thick, 0.2, 0.34 * thick), h + Vector(((i - 1.5) * 0.11 * thick, -0.22 * thick, -0.05)), (-0.7, 0, 0), 0.035)
    elif hand == "claw":
        c.cyl(f, "iron", 0.2 * thick, 0.2, h, (-0.5, 0, 0))
        for i in range(3):
            an = i * 2 * PI / 3 + PI / 2
            o = Vector((math.cos(an), math.sin(an) * 0.7, 0))
            c.tube(f, "bronze", [h + o * 0.14, h + o * 0.42 + Vector((0, -0.12, -0.3)), h + o * 0.16 + Vector((0, -0.25, -0.68))], 0.075 * thick, 8)
            c.ball(f, "brass", 0.085, h + o * 0.42 + Vector((0, -0.12, -0.3)), (1, 1, 1), 1)
    return h

def cuirass(c, z=2.85, w=1.0, m="bronze", stars=True):
    c.cyl("torso", "iron", 0.3 * w, 0.45, (0, 0, z - 0.55))
    for i in range(3):
        c.torus("torso", "bronze", 0.33 * w, 0.055, (0, 0, z - 0.72 + i * 0.14))
    c.box("torso", "clay", (1.55 * w, 1.0 * w, 1.1), (0, 0, z + 0.1), bev=0.22, taper=1.12)
    c.box("torso", "brass", (1.72 * w, 1.1 * w, 0.14), (0, 0, z + 0.66), bev=0.05)
    c.box("torso", "brass", (1.2 * w, 0.95 * w, 0.12), (0, 0, z - 0.42), bev=0.04)
    c.plate("torso", (0, -0.56 * w, z + 0.06), 0.82 * w, 0.95, m, ornament=stars)
    for s in (-1, 1):
        c.plate("torso", (s * 0.58 * w, -0.51 * w, z + 0.26), 0.46 * w, 0.66, m, (0, 0, s * 0.28), stars)
        c.tube("torso", "iron", [(s * 0.7 * w, -0.3, z - 0.02), (s * 0.82 * w, -0.55 * w, z - 0.36), (s * 0.3 * w, -0.45 * w, z - 0.55)], 0.075)
        c.rivets("torso", (s * 0.58 * w, -0.6 * w, z + 0.26), 0.26, 8, "y")

def turret_gun(c, node, at, r=0.17, length=0.9):
    c.cyl(node, "iron", r, length * 0.5, (at[0], at[1] - length * 0.25, at[2]), (PI / 2, 0, 0))
    c.cyl(node, "bronze", r * 0.55, length, (at[0], at[1] - length * 0.6, at[2]), (PI / 2, 0, 0))
    c.torus(node, "brass", r * 0.6, 0.035, (at[0], at[1] - length * 1.08, at[2]), (PI / 2, 0, 0), 20, 6)
    c.cyl(node, "iron", r * 0.34, 0.04, (at[0], at[1] - length * 1.11, at[2]), (PI / 2, 0, 0), bev=0)

def crawler_base(c, m="bronze", wide=1.0):
    for s, k in ((-1, "L"), (1, "R")):
        x = s * 0.98 * wide
        c.node("leg_" + k, (x, 0, 0.9), "hips")
        c.track("leg_" + k, x, -0.78, 0.72, 0.46, 0.58)
        c.box("leg_" + k, m, (0.72, 0.62, 0.2), (x, -0.55, 1.03), (0.22, 0, 0), 0.06)
        c.plate("leg_" + k, (x, -0.95, 0.86), 0.62, 0.36, m)
        c.piston("leg_" + k, (s * 0.55, 0, 1.55), (x, 0.3, 0.85), 0.13)
        c.piston("leg_" + k, (s * 0.45, -0.3, 1.5), (x * 0.9, -0.35, 0.95), 0.08)

# ——— ١) حارس الرمال: رأس قلعة ومدافع وجنازير (الصورة الأولى) ———
def turret():
    c = Char("turret")
    skeleton(c, 1.75, 2.6, 3.25, 1.12, 3.8)
    crawler_base(c)
    pelvis(c, 1.65, 1.15)
    cuirass(c, 2.6, 1.1)
    c.cyl("head", "clay", 0.52, 0.7, (0, 0, 3.72), seg=28)
    c.ball("head", "clay", 0.52, (0, 0, 4.07), (1, 1, 0.45), 3)
    c.torus("head", "brass", 0.55, 0.055, (0, 0, 3.45))
    c.torus("head", "brass", 0.54, 0.05, (0, 0, 4.05))
    c.box("head", "iron", (0.66, 0.12, 0.2), (0, -0.48, 3.8), bev=0.03)
    c.box("head", "amber", (0.52, 0.05, 0.085), (0, -0.55, 3.82), bev=0.01)
    c.box("head", "amber", (0.09, 0.05, 0.2), (0, -0.55, 3.7), bev=0.01)
    c.cyl("head", "clay", 0.4, 0.16, (0, 0, 4.3), seg=28)
    for i in range(10):
        a = i * 2 * PI / 10
        c.box("head", "clay", (0.13, 0.12, 0.17), (math.cos(a) * 0.37, math.sin(a) * 0.37, 4.45), (0, 0, a + PI / 2), 0.025)
    for i in range(7):
        a = PI * (1.1 + 0.8 * i / 6)
        c.prism("head", "iron", [(-0.055, -0.08), (-0.055, 0.04), (0, 0.09), (0.055, 0.04), (0.055, -0.08)], 0.05, (math.cos(a) * 0.515, math.sin(a) * 0.515, 3.55), (0, 0, a + PI / 2))
    for s, k in ((-1, "L"), (1, "R")):
        h = arm(c, k, s, 1.12, 3.25, "bronze", 1.15)
        turret_gun(c, "arm_" + k, (s * 1.32, -0.3, 3.55), 0.19, 0.75)
        turret_gun(c, "fore_" + k, (s * 1.62, -0.35, 2.15), 0.14, 0.6)
        c.cyl("arm_" + k, "iron", 0.3, 0.34, (s * 1.22, 0.12, 3.82))
        c.torus("arm_" + k, "brass", 0.3, 0.04, (s * 1.22, 0.12, 4.0))
    c.tube("torso", "iron", [(0.75, 0.4, 3.0), (0.78, 0.5, 3.8), (0.75, 0.45, 4.35), (0.68, 0.2, 4.45)], 0.13, 12)
    return c

# ——— ٢) الحصّاد: رأس أسطرلاب وسيفان وعجلات أربع ورايات (الصورة الثانية) ———
def astro():
    c = Char("astro")
    skeleton(c, 1.9, 2.55, 3.05, 0.82, 3.7)
    pelvis(c, 1.85, 0.78)
    for s, k in ((-1, "L"), (1, "R")):
        c.node("leg_" + k, (s * 0.35, 0, 1.75), "hips")
        c.node("shin_" + k, (s * 0.72, -0.35, 1.15), "leg_" + k)
        c.joint("leg_" + k, (s * 0.35, 0, 1.72), 0.19, 0.22)
        c.piston("leg_" + k, (s * 0.38, 0, 1.7), (s * 0.72, -0.35, 1.15), 0.14)
        c.box("leg_" + k, "teal", (0.26, 0.3, 0.55), (s * 0.55, -0.2, 1.45), (-0.5, -s * 0.55, 0), 0.07)
        c.joint("shin_" + k, (s * 0.72, -0.35, 1.15), 0.18, 0.24, "bronze")
        for j, (yy, nm) in enumerate(((-0.72, "F"), (0.62, "B"))):
            x = s * (1.02 if j == 0 else 0.82)
            c.piston("shin_" + k, (s * 0.72, -0.35, 1.15), (x - s * 0.18, yy, 0.46), 0.09)
            c.wheel("wheel_" + nm + k, (x, yy, 0.46), 0.46, 0.3, "shin_" + k)
        c.plate("shin_" + k, (s * 0.76, -0.62, 1.1), 0.3, 0.42, "teal", (-0.3, 0, 0))
    c.cyl("torso", "iron", 0.2, 0.6, (0, 0, 2.15))
    for i in range(4):
        c.torus("torso", "bronze", 0.23, 0.045, (0, 0, 1.95 + i * 0.13))
    c.box("torso", "iron", (1.0, 0.66, 0.85), (0, 0, 2.78), bev=0.2, taper=1.22)
    c.plate("torso", (0, -0.42, 2.72), 0.62, 0.8, "bronze")
    for s in (-1, 1):
        c.plate("torso", (s * 0.42, -0.38, 2.92), 0.36, 0.55, "teal", (0, 0, s * 0.35))
        c.tube("torso", "brass", [(s * 0.35, -0.3, 2.4), (s * 0.5, -0.2, 2.2), (s * 0.2, -0.15, 1.95)], 0.045)
    c.box("torso", "brass", (1.25, 0.6, 0.1), (0, 0.02, 3.2), bev=0.04)
    c.node("spin", (0, -0.05, 3.72), "head")
    c.lattice("head", (0, -0.05, 3.72), 0.5, "brass", 3, 4, 0.028)
    c.torus("spin", "bronze", 0.4, 0.035, (0, -0.05, 3.72), (0.5, 0.4, 0), 32, 6)
    c.torus("spin", "teal", 0.3, 0.035, (0, -0.05, 3.72), (1.2, -0.3, 0), 32, 6)
    c.ball("spin", "cyan", 0.14, (0, -0.05, 3.72), (1, 1, 1), 1)
    c.box("head", "brass", (0.17, 0.09, 0.5), (0, -0.54, 3.55), bev=0.06)
    c.box("head", "cyan", (0.07, 0.04, 0.36), (0, -0.59, 3.55), bev=0.02)
    for s, k in ((-1, "L"), (1, "R")):
        h = arm(c, k, s, 0.82, 3.05, "teal", 0.78)
        f = "fore_" + k
        curve = [(-0.1, -0.08), (0.35, -0.02), (0.75, -0.14), (1.15, -0.06), (1.55, 0.3), (1.2, 0.12), (0.8, 0.14), (0.35, 0.16), (-0.1, 0.1)]
        M = Euler((0, 0, -s * 0.5 - PI / 2 + (PI if s > 0 else 0) * 0)).to_matrix()
        ang = (0.12, 0, (-PI + 0.45) if s < 0 else -0.45)
        c.prism(f, "iron", curve, 0.05, h, ang)
        c.prism(f, "cyan", [(x * 0.92 + 0.05, z * 0.25 + 0.035) for x, z in curve[:5] + [(1.2, 0.3), (0.35, 0.2)]], 0.07, h, ang)
        c.box(f, "brass", (0.12, 0.14, 0.42), h, (0, 0, 0), 0.04)
    for i, (dx, col, ln) in enumerate(((0.3, "parch", 1.9), (0.45, "cloth", 2.3), (-0.35, "parch", 1.4))):
        n = c.node("cloth%d" % i, (dx, 0.35, 3.25), "torso")
        bm = bmesh.new()
        prev = None
        for j in range(12):
            t = j / 11
            cen = Vector((dx + t * ln * (0.75 if dx > 0 else -0.6), 0.4 + t * ln * 0.45, 3.25 + math.sin(t * 7 + i) * 0.16 + t * (0.45 - i * 0.3)))
            wd = 0.13 * (1 - t * 0.7)
            row = [bm.verts.new(cen + Vector((0, 0, wd))), bm.verts.new(cen - Vector((0, 0, wd)))]
            if prev:
                bm.faces.new((prev[0], prev[1], row[1], row[0]))
            prev = row
        c.add(n, col, bm)
    return c

# ——— ٣) المرسال الصانع: رأس فانوس وكور على الظهر (الصورة الثالثة) ———
def lantern():
    c = Char("lantern")
    skeleton(c, 1.75, 2.55, 3.05, 0.98, 3.6)
    pelvis(c, 1.7, 0.95)
    legs(c, 1.75, 0.55, "ochre", 1.05)
    cuirass(c, 2.55, 0.95, "ochre")
    z = 3.5
    c.cyl("head", "brass", 0.36, 0.1, (0, -0.1, z - 0.1), seg=8)
    c.cyl("head", "amber", 0.17, 0.42, (0, -0.1, z + 0.2), seg=8, bev=0)
    for i in range(8):
        a = i * PI / 4 + PI / 8
        p = (math.cos(a) * 0.3, -0.1 + math.sin(a) * 0.3, z + 0.21)
        c.cyl("head", "brass", 0.032, 0.54, p, seg=8)
        c.torus("head", "brass", 0.1, 0.016, (math.cos(a) * 0.29, -0.1 + math.sin(a) * 0.29, z + 0.36), (PI / 2, 0, a + PI / 2), 16, 4)
    c.torus("head", "brass", 0.31, 0.035, (0, -0.1, z + 0.02))
    c.cyl("head", "brass", 0.4, 0.09, (0, -0.1, z + 0.51), seg=8)
    c.cyl("head", "ochre", 0.34, 0.3, (0, -0.1, z + 0.7), seg=8, top=0.09)
    c.torus("head", "brass", 0.11, 0.025, (0, -0.1, z + 0.98), (PI / 2, 0, 0), 20, 6)
    for k, (rr, zz, th) in enumerate(((0.48, 3.22, 0.14), (0.4, 3.36, 0.11))):
        c.torus("torso", "cloth", rr, th, (0, -0.05, zz), (0.22, 0.05 * k, 0), 28, 8)
    c.prism("torso", "cloth", [(-0.2, 0.55), (0.25, 0.55), (0.18, -0.45), (0.04, -0.28), (-0.1, -0.5)], 0.05, (-0.22, -0.68, 2.55), (0, 0.12, 0))
    c.prism("hips", "parch", [(-0.26, 0.3), (0.26, 0.3), (0.2, -0.75), (0, -0.55), (-0.18, -0.8)], 0.05, (0, -0.52, 1.5))
    c.cyl("torso", "iron", 0.62, 0.55, (0.35, 0.82, 3.25), seg=24)
    c.torus("torso", "bronze", 0.63, 0.07, (0.35, 0.82, 3.52))
    c.cyl("torso", "amber", 0.5, 0.06, (0.35, 0.82, 3.54), bev=0)
    for i in range(14):
        a, r = i * 2.4, 0.07 * math.sqrt(i) + 0.03
        c.ball("torso", "iron", 0.09, (0.35 + math.cos(a) * r * 1.5, 0.82 + math.sin(a) * r * 1.5, 3.58), (1, 1, 0.7), 1)
    for x, h in ((0.02, 0.62), (0.3, 0.9), (0.66, 0.72)):
        c.chimney("torso", (x, 1.02, 3.45), 0.09, h, False)
    for i in range(3):
        c.piston("torso", (0.95, 0.75, 3.35 - i * 0.05), (1.05 + i * 0.07, 0.72, 2.7 - i * 0.1), 0.045)
    c.node("spin", (0.98, 0.55, 2.55), "torso")
    c.torus("spin", "bronze", 0.3, 0.07, (0.98, 0.55, 2.55), (0, PI / 2, 0), 24, 8)
    for i in range(10):
        a = i * PI / 5
        c.box("spin", "bronze", (0.13, 0.11, 0.11), (0.98, 0.55 + math.cos(a) * 0.4, 2.55 + math.sin(a) * 0.4), (a, 0, 0), 0.02)
    for s, k in ((-1, "L"), (1, "R")):
        arm(c, k, s, 0.98, 3.05, "ochre", 1.0, "claw" if s < 0 else "fist")
        c.torus("fore_" + k, "cloth", 0.3, 0.085, (s * 1.36, -0.02, 2.05), (-0.5, s * 0.2, 0), 20, 8)
    return c

# ——— ٤) مجمّع الطاقة السداسي: الهيئة الواقفة والمجنزرة (الصورة الرابعة) ———
def hexplates(c, node, centre, cols, rows, r, depth=0.14, curve=0.22, glow=True):
    for i in range(cols):
        for j in range(rows):
            x = (i - (cols - 1) / 2) * r * 1.66
            z = (j - (rows - 1) / 2) * r * 1.9 + (i % 2) * r * 0.95 - r * 0.45
            y = curve * (x * x + z * z * 0.6)
            p = Vector(centre) + Vector((x, y, z))
            pts = [(math.cos(k * PI / 3) * r, math.sin(k * PI / 3) * r) for k in range(6)]
            c.prism(node, "brass", pts, depth, p)
            c.prism(node, "iron", [(a * 0.74, b * 0.74) for a, b in pts], depth + 0.03, p)
            c.prism(node, "bronze", [(a * 0.5, b * 0.5) for a, b in pts], depth + 0.07, p)
            if glow and (i + j) % 3 == 0:
                c.tube(node, "red", [p + Vector((-r * 0.9, -depth * 0.75, r * 0.2)), p + Vector((-r * 0.2, -depth * 0.9, -r * 0.3)), p + Vector((r * 0.8, -depth * 0.75, r * 0.1))], 0.028, 6)

def cagehead(c, node, at, s=1.0):
    x, y, z = at
    for dx in (-1, 1):
        for dy in (-1, 1):
            c.box(node, "iron", (0.09 * s, 0.09 * s, 0.82 * s), (x + dx * 0.36 * s, y + dy * 0.3 * s, z), bev=0.02)
    for dz in (-0.4, 0.4):
        c.box(node, "bronze", (0.86 * s, 0.74 * s, 0.1 * s), (x, y, z + dz * s), bev=0.03)
    c.box(node, "iron", (0.56 * s, 0.4 * s, 0.56 * s), (x, y + 0.06, z), bev=0.08)
    for k in range(2):
        c.torus(node, "brass", (0.27 - k * 0.09) * s, 0.035, (x, y - 0.2 * s - k * 0.04, z), (PI / 2, 0, 0), 24, 6)
    c.ball(node, "red", 0.13 * s, (x, y - 0.22 * s, z), (1, 0.8, 1), 3)
    c.box(node, "iron", (1.15 * s, 0.9 * s, 0.07), (x, y, z + 0.66 * s), bev=0.02)
    for i in range(7):
        for yy in (-0.43, 0.43):
            c.cyl(node, "iron", 0.022, 0.22, (x + (i - 3) * 0.18 * s, y + yy * s, z + 0.8 * s), seg=6)
    for yy in (-0.43, 0.43):
        c.box(node, "bronze", (1.15 * s, 0.05, 0.05), (x, y + yy * s, z + 0.92 * s), bev=0.01)

def hexwalker():
    c = Char("hex")
    skeleton(c, 2.15, 3.0, 3.75, 1.4, 4.35)
    c.cyl("hips", "iron", 0.4, 0.55, (0, 0, 2.3))
    c.box("hips", "bronze", (1.25, 0.85, 0.42), (0, 0, 2.02), bev=0.1, taper=1.1)
    hexplates(c, "hips", (0, -0.52, 2.0), 3, 1, 0.24, glow=False)
    legs(c, 2.15, 0.82, "bronze", 1.15)
    for s, k in ((-1, "L"), (1, "R")):
        for zz in (1.55, 0.8):
            c.cyl("leg_%s" % k if zz > 1.2 else "shin_%s" % k, "red", 0.06, 0.5, (s * 0.82, 0.22, zz))
    c.box("torso", "iron", (1.9, 1.15, 1.45), (0, 0.1, 3.2), bev=0.3, taper=1.2)
    hexplates(c, "torso", (0, -0.62, 3.22), 5, 3, 0.25, 0.15, 0.2)
    c.node("head", (0, 0, 4.0), "torso")
    cagehead(c, "head", (0, -0.15, 4.45), 1.0)
    c.chimney("torso", (1.05, 0.45, 3.6), 0.46, 1.25)
    c.chimney("torso", (-1.0, 0.6, 3.4), 0.26, 0.8)
    for s, k in ((-1, "L"), (1, "R")):
        h = arm(c, k, s, 1.4, 3.75, "bronze", 1.2, "claw" if s > 0 else "none")
        hexplates(c, "arm_" + k, (s * 1.58, -0.45, 3.82), 2, 1, 0.24, glow=False)
        c.tube("arm_" + k, "red", [(s * 1.5, -0.2, 3.5), (s * 1.66, -0.22, 3.2), (s * 1.72, -0.1, 2.95)], 0.05)
        if s < 0:  # مطرقة الكتلة
            for i in range(6):
                pass
            c.cyl("fore_L", "iron", 0.5, 0.75, h + Vector((0, -0.15, -0.15)), (0, PI / 2, 0), 6, bev=0.06)
            for q in (-0.42, 0.42):
                c.cyl("fore_L", "bronze", 0.56, 0.12, h + Vector((q, -0.15, -0.15)), (0, PI / 2, 0), 6)
    return c

def hexcrawler():
    c = Char("hexcrawler")
    c.node("hips", (0, 0, 1.0))
    c.node("torso", (0, 0, 1.4), "hips")
    c.node("head", (0, -0.9, 2.5), "torso")
    for s, k in ((-1, "L"), (1, "R")):
        c.node("leg_" + k, (s * 1.45, 0, 0.6), "hips")
        x = s * 1.5
        c.track("leg_" + k, x, -1.3, 1.3, 0.42, 0.66, 0.46)
        for j, (y, zz) in enumerate(((-1.3, 0.46), (0, 1.55), (1.3, 0.46))):
            nx = ((0, 1.55), (1.3, 0.46), (-1.3, 0.46))[j]
            c.piston("leg_" + k, (x + s * 0.34, y, zz), (x + s * 0.34, nx[0], nx[1]), 0.1)
        for y in (-0.5, 0.5):
            c.cyl("leg_" + k, "bronze", 0.34, 0.2, (x + s * 0.34, y, 0.95), (0, PI / 2, 0))
            c.rivets("leg_" + k, (x + s * 0.46, y, 0.95), 0.2, 8, "x")
    c.box("hips", "iron", (2.3, 2.5, 0.65), (0, 0, 1.0), bev=0.18)
    c.ball("torso", "iron", 1.3, (0, 0.1, 1.35), (1.05, 1.0, 0.78), 3)
    hexplates(c, "torso", (0, -1.28, 1.75), 5, 2, 0.27, 0.16, 0.3)
    for s in (-1, 1):
        n = c.node("crane_%s" % ("L" if s < 0 else "R"), (s * 1.1, 0.3, 2.0), "torso")
        c.piston(n, (s * 1.1, 0.3, 2.0), (s * 1.85, -0.5, 2.85), 0.1)
        c.tube(n, "iron", [(s * 1.85, -0.5, 2.85), (s * 1.86, -0.52, 2.1)], 0.018, 6)
        c.tube(n, "bronze", [(s * 1.86, -0.52, 2.1), (s * 1.86, -0.52, 1.95), (s * 1.78, -0.6, 1.88), (s * 1.72, -0.55, 1.98)], 0.045, 8)
    cagehead(c, "head", (0, -0.85, 2.45), 0.75)
    c.chimney("torso", (0, 0.55, 2.0), 0.52, 1.25)
    c.box("hips", "bronze", (2.2, 0.35, 0.8), (0, -1.75, 0.62), (-0.35, 0, 0), 0.08)
    for i in range(7):
        c.box("hips", "iron", (0.17, 0.5, 0.2), ((i - 3) * 0.33, -2.0, 0.24), (0.35, 0, 0), 0.05)
    return c

# ——— ٥–١٠ وما بعدها: أنماط القائمة العشرة ———
def frame(name, base, m, hz=1.75, sw=1.1, w=1.05):
    c = Char(name)
    skeleton(c, hz, hz + 0.85, hz + 1.5, sw, hz + 2.0)
    if base == "tracks":
        crawler_base(c, m)
    else:
        legs(c, hz, 0.7, m, 1.15)
    pelvis(c, hz - 0.08, w)
    cuirass(c, hz + 0.85, w, m, False)
    return c

def visor(c, z, m="red", r=0.45, shell="iron"):
    c.cyl("head", shell, r, 0.55, (0, 0, z), seg=10, top=r * 0.75)
    c.torus("head", "brass", r * 0.98, 0.05, (0, 0, z - 0.22))
    c.box("head", m, (r * 1.1, 0.08, 0.1), (0, -r * 0.88, z + 0.02), bev=0.02)

def drill():
    c = frame("drill", "tracks", "clay")
    visor(c, 3.65, "amber", 0.42, "bronze")
    for s, k in ((-1, "L"), (1, "R")):
        arm(c, k, s, 1.1, 3.25, "bronze", 1.15, "none" if s > 0 else "claw")
    n = c.node("spin", (1.5, -0.7, 1.7), "fore_R")
    for i in range(7):
        r = 0.46 * (1 - i / 7.6)
        c.cyl(n, "iron" if i % 2 else "brass", r, 0.2, (1.5, -0.62 - i * 0.19, 1.62), (PI / 2, 0, 0), 9, r * 0.8)
    for i in range(3):  # أوتاد على الظهر
        x = (i - 1) * 0.5
        c.cyl("torso", "bronze", 0.14, 1.5, (x, 0.75, 3.5), (0.35, 0, 0))
        c.cyl("torso", "iron", 0.14, 0.4, (x, 1.08, 4.38), (-0.35 + PI * 0, 0, 0), top=0.01)
    return c

def exhaust():
    c = frame("exhaust", "legs", "iron", 1.8, 1.15, 1.2)
    visor(c, 3.7, "amber", 0.36, "bronze")
    for x, y, r, h in ((-0.75, 0.6, 0.3, 1.5), (0, 0.75, 0.4, 2.0), (0.75, 0.6, 0.3, 1.5)):
        c.chimney("torso", (x, y, 3.0), r, h)
    for i in range(6):
        c.box("torso", "iron", (0.9, 0.09, 0.07), (0, -0.72, 2.35 + i * 0.13), (0.4, 0, 0), 0.01)
    c.box("torso", "red", (0.75, 0.05, 0.62), (0, -0.66, 2.68), bev=0.01)
    for s, k in ((-1, "L"), (1, "R")):
        arm(c, k, s, 1.15, 3.3, "bronze", 1.2, "none")
        c.cyl("fore_" + k, "iron", 0.34, 0.8, (s * 1.6, -0.75, 1.75), (PI / 2 - 0.3, 0, 0), top=0.46)
        c.torus("fore_" + k, "brass", 0.45, 0.05, (s * 1.6, -1.12, 1.65), (PI / 2 - 0.3, 0, 0))
        c.tube("torso", "iron", [(s * 0.6, 0.6, 2.6), (s * 1.3, 0.8, 2.9), (s * 1.55, 0.2, 2.5), (s * 1.6, -0.3, 2.0)], 0.12, 10)
    return c

def crane():
    c = frame("crane", "tracks", "teal")
    visor(c, 3.65, "cyan", 0.4, "teal")
    n = c.node("crane", (0, 0.6, 3.3), "torso")
    c.piston(n, (0, 0.6, 3.2), (0, 0.9, 4.9), 0.2)
    c.piston(n, (0, 0.9, 4.9), (0, -0.8, 5.3), 0.15)
    c.tube(n, "iron", [(0, -0.8, 5.3), (0, -0.85, 4.65)], 0.03)
    c.cyl(n, "iron", 0.48, 0.24, (0, -0.85, 4.52), seg=28)
    c.torus(n, "brass", 0.46, 0.06, (0, -0.85, 4.52))
    c.cyl(n, "cyan", 0.3, 0.03, (0, -0.85, 4.39), bev=0)
    for s, k in ((-1, "L"), (1, "R")):
        arm(c, k, s, 1.1, 3.25, "bronze", 1.05, "none")
        h = Vector((s * 1.55, -0.55, 1.6))
        c.torus("fore_" + k, "iron", 0.3, 0.15, h, (0, PI / 2, 0), 24, 10)
        c.torus("fore_" + k, "cyan", 0.3, 0.04, h + Vector((s * 0.15, 0, 0)), (0, PI / 2, 0), 24, 6)
    return c

def cutter():
    c = frame("cutter", "legs", "teal", 1.9, 0.95, 0.85)
    visor(c, 3.85, "red", 0.34, "teal")
    c.prism("head", "brass", [(-0.04, 0), (0, 0.55), (0.04, 0)], 0.4, (0, 0, 4.1))
    for s, k in ((-1, "L"), (1, "R")):
        h = arm(c, k, s, 0.95, 3.4, "teal", 0.85, "none")
        n = c.node("spin_" + k, (h.x, h.y, h.z), "fore_" + k)
        c.cyl(n, "iron", 0.2, 0.3, h, (0, PI / 2, 0))
        for i in range(4):
            a = i * PI / 2
            M = Euler((a, 0, 0)).to_matrix()
            c.prism(n, "iron", [(-0.09, 0.1), (0.16, 0.45), (0.05, 1.05), (-0.04, 0.6)], 0.04, h, (0, a, PI / 2))
            c.ball(n, "brass", 0.05, h + M @ Vector((s * 0.18, 0, 0.14)), sub=1)
    return c

def battery():
    c = frame("battery", "tracks", "ochre", 1.75, 1.15, 1.15)
    visor(c, 3.65, "amber", 0.36, "ochre")
    for s, k in ((-1, "L"), (1, "R")):
        arm(c, k, s, 1.15, 3.25, "bronze", 1.0)
        n = c.node("pod_" + k, (s * 1.0, 0.35, 3.75), "torso")
        c.box(n, "iron", (0.95, 0.95, 0.75), (s * 1.02, 0.2, 4.05), (0.12, 0, 0), 0.1)
        c.plate(n, (s * 1.02, -0.3, 4.0), 0.9, 0.7, "ochre", (0.12, 0, 0), False)
        for i in range(3):
            for j in range(2):
                p = (s * 1.02 + (i - 1) * 0.27, -0.45, 3.9 + j * 0.27)
                c.cyl(n, "brass", 0.11, 0.2, p, (PI / 2, 0, 0))
                c.cyl(n, "red", 0.06, 0.03, (p[0], -0.56, p[2]), (PI / 2, 0, 0), bev=0)
    turret_gun(c, "torso", (0, -0.55, 3.45), 0.14, 0.9)
    return c

def pinner():
    c = frame("pinner", "legs", "iron", 1.9, 1.05, 0.95)
    c.lattice("head", (0, 0, 3.9), 0.42, "iron", 3, 4, 0.035)
    c.ball("head", "cyan", 0.2, (0, 0, 3.9), sub=2)
    for i in range(6):
        a = i * PI / 3 + PI / 6
        base = Vector((math.cos(a) * 0.55, 0.55, 3.0 + math.sin(a) * 0.55))
        tip = Vector((math.cos(a) * 2.0, 0.9, 3.0 + math.sin(a) * 1.7))
        c.piston("torso", base, tip, 0.07)
        c.cyl("torso", "brass", 0.11, 0.35, tip + (tip - base).normalized() * 0.15, (tip - base).to_track_quat("Z", "Y").to_euler(), top=0.01)
        c.ball("torso", "cyan", 0.07, tip, sub=1)
    for k in (1.0, 0.66, 0.33):
        pts = [(math.cos(i * PI / 3 + PI / 6) * 2.0 * k, 0.9 * k + 0.5 * (1 - k), 3.0 + math.sin(i * PI / 3 + PI / 6) * 1.7 * k) for i in range(7)]
        for a, b in zip(pts, pts[1:]):
            c.tube("torso", "iron", [a, b], 0.014, 4)
    for s, k in ((-1, "L"), (1, "R")):
        arm(c, k, s, 1.05, 3.4, "bronze", 1.0, "claw")
    return c

def resonator():
    c = frame("resonator", "legs", "teal", 1.8, 1.1, 1.0)
    for i in range(9):
        a, r = i * 2.4, 0.0 if i == 0 else 0.26
        h = 0.95 if i == 0 else 0.4 + (i % 3) * 0.12
        p = (math.cos(a) * r, math.sin(a) * r, 3.55 + h / 2)
        c.cyl("head", "cyan", 0.12, h, p, (math.sin(a) * r * 0.9, -math.cos(a) * r * 0.9, 0), 6, bev=0)
        c.cyl("head", "cyan", 0.12, 0.25, (p[0] * 1.4, p[1] * 1.4, p[2] + h / 2 + 0.1), (math.sin(a) * r * 0.9, -math.cos(a) * r * 0.9, 0), 6, 0.005, 0)
    c.torus("head", "brass", 0.45, 0.08, (0, 0, 3.5))
    for k in range(3):
        n = c.node("spin%d" % k, (0, 0.2, 3.1), "torso")
        c.torus(n, "brass" if k != 1 else "cyan", 1.35 + k * 0.22, 0.045, (0, 0.2, 3.1), (0.35 * (k - 1), 0.5 * (k - 1), 0), 56, 6)
        for i in range(6):
            a = i * PI / 3 + k
            c.ball(n, "bronze", 0.1, (math.cos(a) * (1.35 + k * 0.22), 0.2 + math.sin(a) * (1.35 + k * 0.22), 3.1), sub=1)
    for s, k in ((-1, "L"), (1, "R")):
        h = arm(c, k, s, 1.1, 3.3, "bronze", 1.0, "none")
        for q in (-0.14, 0.14):
            c.cyl("fore_" + k, "brass", 0.07, 0.9, h + Vector((q, -0.45, 0)), (PI / 2, 0, 0), 10)
    return c

def sweeper():
    c = frame("sweeper", "tracks", "clay", 1.75, 1.25, 1.25)
    visor(c, 3.65, "amber", 0.46, "clay")
    for s, k in ((-1, "L"), (1, "R")):
        arm(c, k, s, 1.25, 3.25, "bronze", 1.2)
    for i in range(4):  # جدار كاسح هرمي
        w = 3.4 - i * 0.62
        c.box("hips", "iron" if i % 2 else "bronze", (w, 0.34, 0.36), (0, -1.55 - 0.02 * i, 0.3 + i * 0.36), bev=0.08, taper=0.9)
        for j in range(int(w / 0.55)):
            c.star("hips", ((j - (int(w / 0.55) - 1) / 2) * 0.55, -1.75 - 0.02 * i, 0.3 + i * 0.36), 0.13, points=4)
    for s in (-1, 1):
        c.piston("hips", (s * 0.6, -0.4, 1.4), (s * 1.1, -1.45, 0.9), 0.13)
    return c

def core():
    c = frame("core", "legs", "iron", 2.0, 1.25, 1.15)
    cagehead(c, "head", (0, -0.1, 4.25), 0.85)
    c.node("spin", (0, -0.62, 2.85), "torso")
    c.ball("torso", "cyan", 0.3, (0, -0.6, 2.85), (1, 0.6, 1), 3)
    for k in range(2):
        c.torus("spin", "brass", 0.48 + k * 0.16, 0.05, (0, -0.68 - k * 0.04, 2.85), (PI / 2, 0, 0))
        for i in range(6):
            a = i * PI / 3 + k * PI / 6
            c.box("spin", "iron", (0.12, 0.08, 0.16), (math.cos(a) * (0.48 + k * 0.16), -0.72, 2.85 + math.sin(a) * (0.48 + k * 0.16)), (0, PI / 2 - a, 0), 0.02)
    for s, k in ((-1, "L"), (1, "R")):
        c.chimney("torso", (s * 0.85, 0.55, 3.2), 0.28, 1.1)
        arm(c, k, s, 1.25, 3.5, "bronze", 1.25, "claw" if s > 0 else "fist")
        for i in range(4):
            c.box("arm_" + k, "cyan", (0.09, 0.3, 0.06), (s * (1.45 + i * 0.03), 0, 3.95 - i * 0.14), bev=0.01)
    return c

ALL = [turret, astro, lantern, hexwalker, hexcrawler, drill, exhaust, crane, cutter, battery, pinner, resonator, sweeper, core]
built = []
for fn in ALL:
    c = fn().build()
    bpy.ops.object.select_all(action="DESELECT")
    for o in c.objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT + c.name + ".glb", use_selection=True, export_format="GLB", export_image_format="JPEG", export_image_quality=80, export_yup=True)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in c.objs if o.type == "MESH")
    print("CHAR", c.name, tris)
    built.append(c)

if len(sys.argv) > 1:  # ورقة معاينة
    sc = bpy.context.scene
    for o in list(sc.collection.objects):
        if o.name == "Cube":
            bpy.data.objects.remove(o)
    cols = 5
    for i, c in enumerate(built):
        c.root.location = ((i % cols - 2) * 5.0, 0, (2 - i // cols) * 6.2)
        c.root.rotation_euler = (0, 0, 0.42)
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = 25.5
    co = bpy.data.objects.new("c", cam)
    co.location = (0, -60, 14.0)
    co.rotation_euler = (math.radians(84), 0, 0)
    sc.collection.objects.link(co)
    sc.camera = co
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.45, 0.34, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.world = w
    for e, rot, col in ((4.0, (0.85, 0.2, 0.7), (1.0, 0.82, 0.55)), (1.6, (1.0, 0, -1.2), (0.6, 0.72, 1.0))):
        l = bpy.data.lights.new("l", "SUN")
        l.energy, l.color = e, col
        lo = bpy.data.objects.new("l", l)
        lo.rotation_euler = rot
        sc.collection.objects.link(lo)
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = 1600, 1180
    sc.render.filepath = sys.argv[1]
    bpy.ops.render.render(write_still=True)
