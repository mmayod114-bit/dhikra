# آلة/مركبة قابلة للتحول: بلا رأس ولا وجه. الإحداثيات هنا بنظام المحرك (Y لأعلى، المقدمة +Z).
import bpy, bmesh, math, sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)

def B(p):
    return Vector((p[0], -p[2], p[1]))

def mat(n, c, metal, rough, emit=0.0):
    m = bpy.data.materials.new(n)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*c, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit:
        k = "Emission Color" if "Emission Color" in b.inputs else "Emission"
        b.inputs[k].default_value = (*c, 1)
        b.inputs["Emission Strength"].default_value = emit
    return m

PAINT = mat("paint", (0.025, 0.20, 0.27), 0.4, 0.28)
GOLD = mat("gold", (0.80, 0.52, 0.14), 1.0, 0.24)
GLASS = mat("solar", (0.006, 0.012, 0.05), 0.6, 0.08)
DARK = mat("gunmetal", (0.025, 0.028, 0.034), 0.8, 0.38)
STEEL = mat("steel", (0.33, 0.35, 0.38), 0.95, 0.26)
COPPER = mat("copper", (0.48, 0.19, 0.07), 0.95, 0.3)
RUBBER = mat("rubber", (0.008, 0.008, 0.009), 0.0, 0.85)
HAZ = mat("hazard", (0.75, 0.09, 0.01), 0.2, 0.45)
LAMP = mat("lamp", (0.85, 0.92, 1.0), 0, 0.2, 4.0)
LED = mat("led", (0.02, 0.8, 0.4), 0, 0.2, 3.0)

DRL = mat("drl", (0.75, 0.9, 1.0), 0, 0.2, 7.0)
GLOVE = mat("glove", (0.012, 0.014, 0.010), 0.0, 0.75)
STRAP = mat("strap", (0.030, 0.036, 0.022), 0.1, 0.6)

def node(name, parent, pos):
    o = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(o)
    o.parent = parent
    o.location = B(pos)
    return o

def obj(parent, pos, bm, m, bevel=0.008):
    me = bpy.data.meshes.new("m")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    o = bpy.data.objects.new("g", me)
    bpy.context.collection.objects.link(o)
    o.parent = parent
    o.location = B(pos)
    if bevel:
        md = o.modifiers.new("bv", "BEVEL")
        md.width = bevel
        md.segments = 2
        md.limit_method = "ANGLE"
        for p in me.polygons:
            p.use_smooth = True
        if hasattr(me, "use_auto_smooth"):
            me.use_auto_smooth = True
            me.auto_smooth_angle = 0.6
        elif hasattr(me, "set_sharp_from_angle"):
            me.set_sharp_from_angle(angle=0.6)
    return o

def box(p, size, pos, m=PAINT, bevel=0.012, rx=0.0, taper=1.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[2]
        v.co.z *= size[1]
        if v.co.y < 0:  # الطرف الأمامي أنحف
            v.co.x *= taper
            v.co.z *= taper
    o = obj(p, pos, bm, m, min(bevel, min(size) * 0.3))
    o.rotation_euler = (rx, 0, 0)
    return o

def cyl(p, r, h, pos, m=STEEL, axis="y", seg=28, bevel=0.006):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=h)
    o = obj(p, pos, bm, m, min(bevel, r * 0.25, h * 0.25))
    o.rotation_euler = {"y": (0, 0, 0), "x": (0, math.pi / 2, 0), "z": (math.pi / 2, 0, 0)}[axis]
    return o

def rod(p, a, b, r, m=STEEL):
    va, vb = B(a), B(b)
    d = vb - va
    o = cyl(p, r, d.length, (0, 0, 0), m, "y", 14)
    o.location = (va + vb) / 2
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("Z", "Y")
    return o

def ring(p, R, r, pos, m):  # حلقة محورها X
    vs, fs, A, C = [], [], 40, 8
    for i in range(A):
        a = math.tau * i / A
        for j in range(C):
            c = math.tau * j / C
            rr = R + r * math.cos(c)
            vs.append(B((r * math.sin(c), rr * math.cos(a), rr * math.sin(a))))
    for i in range(A):
        for j in range(C):
            a, b = i * C + j, ((i + 1) % A) * C + j
            fs.append((a, b, ((i + 1) % A) * C + (j + 1) % C, i * C + (j + 1) % C))
    bm = bmesh.new()
    V = [bm.verts.new(v) for v in vs]
    for f in fs:
        bm.faces.new([V[k] for k in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = obj(p, pos, bm, m, 0)
    for q in o.data.polygons:
        q.use_smooth = True
    return o

def wheel(parent, name, r, w, side):
    s = node(name, parent, (0, 0, 0))
    cyl(s, r * 0.91, w * 0.94, (0, 0, 0), RUBBER, "x", 44, 0.02)
    for x in (-w * 0.43, w * 0.43):
        ring(s, r * 0.80, r * 0.12, (x, 0, 0), RUBBER)
        ring(s, r * 0.60, r * 0.045, (x * 1.06, 0, 0), STEEL)
    for i in range(26):  # مداس متعرج
        for half, off in ((-1, 0.0), (1, 0.5)):
            a = math.tau * (i + off) / 26
            box(s, (w * 0.54, r * 0.10, r * 0.13), (half * w * 0.25, math.cos(a) * r * 0.94, math.sin(a) * r * 0.94), RUBBER, 0.006, rx=a)
    cyl(s, r * 0.58, w * 0.98, (0, 0, 0), DARK, "x", 40)
    f = side * w * 0.52
    for i in range(6):
        a = math.tau * i / 6
        box(s, (0.022, r * 0.42, r * 0.11), (f, math.cos(a) * r * 0.34, math.sin(a) * r * 0.34), PAINT, 0.006, rx=a)
        cyl(s, r * 0.05, 0.03, (f * 1.03, math.cos(a + 0.52) * r * 0.44, math.sin(a + 0.52) * r * 0.44), STEEL, "x", 8)
    cyl(s, r * 0.20, w * 1.16, (0, 0, 0), STEEL, "x", 24)
    cyl(s, r * 0.09, w * 1.28, (0, 0, 0), COPPER, "x", 6)

root = node("Rig", None, (0, 0, 0))
body = node("Body", root, (0, 0.30, -0.45))  # محور العجلتين الخلفيتين
# الهيكل
box(body, (0.46, 0.16, 1.02), (0, 0.05, 0.45), DARK, 0.03)
box(body, (0.52, 0.17, 0.52), (0, 0.20, 0.34), PAINT, 0.045)
box(body, (0.50, 0.11, 0.34), (0, 0.17, 0.78), PAINT, 0.035, rx=-0.28, taper=0.82)
box(body, (0.40, 0.05, 0.86), (0, -0.05, 0.48), PAINT, 0.02)  # درع سفلي يصير الواجهة عند الوقوف
box(body, (0.24, 0.035, 0.36), (0, -0.085, 0.42), DARK)
for i in range(7):
    box(body, (0.18, 0.018, 0.022), (0, -0.108, 0.28 + i * 0.047), STEEL, 0.004)
box(body, (0.30, 0.03, 0.10), (0, -0.08, 0.80), HAZ, 0.008)
for x in (-0.245, 0.245):
    box(body, (0.035, 0.10, 0.90), (x, 0.06, 0.45), STEEL, 0.008)
    for i in range(7):
        cyl(body, 0.014, 0.016, (x * 1.09, 0.06, 0.06 + i * 0.13), STEEL, "x", 8)
    rod(body, (x * 0.92, 0.36, 0.05), (x * 0.92, 0.36, 0.55), 0.017)
    rod(body, (x * 0.92, 0.36, 0.55), (x * 0.92, 0.25, 0.68), 0.017)
    rod(body, (x * 0.92, 0.27, 0.06), (x * 0.92, 0.36, 0.05), 0.017)
    rod(body, (x * 0.8, 0.02, 0.0), (x * 0.8, 0.12, 0.34), 0.012, COPPER)
for i in range(8):
    box(body, (0.30, 0.014, 0.022), (0, 0.292, 0.14 + i * 0.038), DARK, 0.004)
for x in (-0.11, 0.11):
    cyl(body, 0.082, 0.30, (x, 0.19, -0.02), COPPER, "z")
    for z in (-0.14, -0.02, 0.10):
        cyl(body, 0.089, 0.022, (x, 0.19, z), DARK, "z")
cyl(body, 0.055, 0.80, (0, 0, 0), STEEL, "x")  # المحور
# المقدمة: ونش وشريط إضاءة غير متناظر
cyl(body, 0.062, 0.24, (-0.06, 0.04, 1.00), DARK, "x")
for i in range(9):
    cyl(body, 0.070, 0.012, (-0.15 + i * 0.022, 0.04, 1.00), STEEL, "x")
box(body, (0.42, 0.05, 0.06), (0, 0.13, 0.98), DARK)
box(body, (0.19, 0.028, 0.012), (-0.08, 0.13, 1.012), LAMP, 0.004)
for x in (0.09, 0.135, 0.18):
    box(body, (0.026, 0.026, 0.012), (x, 0.13, 1.012), LAMP, 0.004)
rod(body, (-0.06, 0.04, 1.06), (-0.06, -0.04, 1.08), 0.012)
top = node("Top", body, (0, 0, 0))
# صاري الاستشعار
mast = node("Mast", top, (-0.13, 0.29, 0.52))
cyl(mast, 0.05, 0.05, (0, 0.02, 0), DARK)
cyl(mast, 0.02, 0.17, (0, 0.12, 0))
dish = node("Scan", mast, (0, 0.22, 0))
box(dish, (0.20, 0.035, 0.07), (0, 0, 0), DARK)
box(dish, (0.21, 0.008, 0.04), (0, 0.022, 0), STEEL, 0.002)
box(dish, (0.03, 0.02, 0.01), (0.07, 0, 0.038), LED, 0.003)
rod(body, (0.17, 0.28, 0.08), (0.17, 0.60, 0.04), 0.006, DARK)
for s, side in (("L", -1), ("R", 1)):
    hub = node("RHub_" + s, body, (side * 0.43, 0, 0))  # عجلة خلفية على نابض
    box(hub, (0.04, 0.09, 0.17), (-side * 0.10, 0.01, 0.04), DARK)
    for i in range(9):
        cyl(hub, 0.042, 0.012, (-side * 0.11, 0.06 + i * 0.022, 0.12), COPPER)
    cyl(hub, 0.02, 0.24, (-side * 0.11, 0.15, 0.12))
    wheel(hub, "RWheel_" + s, 0.30, 0.17, side)
    fa = node("FArm_" + s, top, (side * 0.30, 0.07, 0.66))  # ذراع العجلة الأمامية
    cyl(fa, 0.075, 0.09, (0, 0, 0), STEEL, "x")
    cyl(fa, 0.035, 0.11, (0, 0, 0), COPPER, "x", 8)
    box(fa, (0.06, 0.09, 0.34), (side * 0.05, -0.035, 0.14), PAINT, rx=0.22)
    rod(fa, (side * 0.02, 0.07, 0.03), (side * 0.05, -0.02, 0.24), 0.022, DARK)
    ax = node("FAxle_" + s, fa, (side * 0.15, -0.07, 0.30))
    rod(ax, (-side * 0.11, 0, 0), (0, 0, 0), 0.032)
    wheel(ax, "FWheel_" + s, 0.29, 0.15, side)
    base = node("Tool_" + s, top, (side * 0.33, 0.30, 0.50))  # ذراع أدوات مطوية على الظهر
    cyl(base, 0.05, 0.07, (0, 0, 0), STEEL, "x")
    rod(base, (-side * 0.32, -0.03, 0), (0, 0, 0), 0.024, DARK)
    box(base, (0.05, 0.065, 0.36), (0, 0, -0.18), DARK)
    box(base, (0.058, 0.074, 0.16), (0, 0, -0.17), PAINT)
    rod(base, (0, 0.055, -0.04), (0, 0.055, -0.30), 0.012)
    fore = node("Fore_" + s, base, (side * 0.055, 0, -0.36))
    cyl(fore, 0.042, 0.06, (0, 0, 0), COPPER, "x")
    box(fore, (0.042, 0.052, 0.30), (0, 0, 0.16), PAINT)
    rod(fore, (0, -0.04, 0.03), (0, -0.04, 0.27), 0.009)
    tip = node("Tip_" + s, fore, (0, 0, 0.33))
    if side > 0:  # مثقاب ومنشار قرصي
        cyl(tip, 0.048, 0.09, (0, 0, 0), DARK, "z")
        dr = node("Drill", tip, (0, 0, 0.05))
        cyl(dr, 0.036, 0.04, (0, 0, 0.02), STEEL, "z")
        cyl(dr, 0.022, 0.16, (0, 0, 0.12), COPPER, "z", 20, 0.002)
        for i in range(14):
            a = i * 1.35
            rr = 0.030 * (1 - i / 16)
            box(dr, (0.016, 0.008, 0.012), (math.cos(a) * rr, math.sin(a) * rr, 0.05 + i * 0.01), STEEL, 0.002)
        sw = node("Saw", fore, (0.045, 0, 0.20))
        cyl(sw, 0.085, 0.008, (0, 0, 0), STEEL, "x", 40, 0.001)
        for i in range(24):
            a = math.tau * i / 24
            box(sw, (0.008, 0.018, 0.012), (0, math.cos(a) * 0.09, math.sin(a) * 0.09), STEEL, 0.001, rx=a + 0.4)
        cyl(sw, 0.022, 0.026, (0, 0, 0), HAZ, "x")
    else:  # كماشة ثلاثية ومشعل لحام
        cyl(tip, 0.05, 0.05, (0, 0, 0), STEEL, "z")
        for i in range(3):
            a = math.tau * i / 3 + 0.3
            c, sn = math.cos(a), math.sin(a)
            rod(tip, (c * 0.03, sn * 0.03, 0.02), (c * 0.078, sn * 0.078, 0.10), 0.012, DARK)
            rod(tip, (c * 0.078, sn * 0.078, 0.10), (c * 0.030, sn * 0.030, 0.17), 0.009)
        rod(fore, (-0.045, 0, 0.10), (-0.045, 0, 0.34), 0.013, COPPER)
        cyl(fore, 0.008, 0.02, (-0.045, 0, 0.35), LED, "z")

# حواف ذهبية وفواصل ألواح
for x in (-0.262, 0.262):
    box(body, (0.012, 0.016, 0.50), (x, 0.285, 0.34), GOLD, 0.003)
    box(body, (0.012, 0.014, 0.34), (x * 0.96, 0.21, 0.78), GOLD, 0.003, rx=-0.28)
    for i in range(3):  # عادم
        cyl(body, 0.026, 0.26 - i * 0.03, (x * 0.62, 0.40 - i * 0.015, 0.10 + i * 0.062), STEEL, "y")
        cyl(body, 0.030, 0.03, (x * 0.62, 0.53 - i * 0.03, 0.10 + i * 0.062), GOLD, "y")
box(body, (0.30, 0.008, 0.012), (0, 0.29, 0.56), GOLD, 0.002)
# دروع جانبية تنفتح (بألواح شمسية وكشافات)
for s, side in (("L", -1), ("R", 1)):
    wg = node("Wing_" + s, top, (side * 0.27, 0.27, 0.34))
    box(wg, (0.20, 0.035, 0.46), (side * 0.10, 0, 0), PAINT, 0.014)
    box(wg, (0.022, 0.045, 0.48), (side * 0.205, 0, 0), GOLD, 0.006)
    for i in range(2):
        for j in range(4):
            box(wg, (0.075, 0.006, 0.095), (side * (0.055 + i * 0.085), 0.021, -0.16 + j * 0.108), GLASS, 0.002)
    cyl(wg, 0.036, 0.04, (side * 0.14, 0, 0.255), DARK, "z")
    cyl(wg, 0.027, 0.012, (side * 0.14, 0, 0.28), LAMP, "z")
# رافعة ظهرية بخطاف
cr = node("Crane", top, (0.0, 0.56, 0.02))
cyl(cr, 0.07, 0.05, (0, 0, 0), GOLD, "y")
box(cr, (0.07, 0.07, 0.52), (0, 0.055, 0.24), PAINT)
box(cr, (0.045, 0.045, 0.34), (0, 0.055, 0.62), STEEL)
rod(cr, (0, 0.0, 0.05), (0, 0.03, 0.30), 0.016, COPPER)
cyl(cr, 0.035, 0.08, (0, 0.055, 0.79), DARK, "x")
rod(cr, (0, 0.03, 0.80), (0, -0.09, 0.80), 0.005, STEEL)
rod(cr, (0, -0.09, 0.80), (0.035, -0.13, 0.80), 0.011, GOLD)
rod(cr, (0.035, -0.13, 0.80), (0, -0.155, 0.83), 0.011, GOLD)
# شفرة جرف أمامية ومطرقة هوائية
bl = node("Blade", body, (0, -0.04, 1.04))
for x in (-0.14, 0.14):
    rod(bl, (x, 0.02, -0.06), (x, -0.03, 0.08), 0.018, STEEL)
box(bl, (0.62, 0.13, 0.03), (0, -0.05, 0.10), DARK, 0.01)
box(bl, (0.63, 0.022, 0.045), (0, -0.115, 0.11), GOLD, 0.004)
for i in range(9):
    box(bl, (0.03, 0.05, 0.02), (-0.28 + i * 0.07, -0.14, 0.115), STEEL, 0.003)
hm = node("Hammer", body, (0, -0.09, 0.14))
cyl(hm, 0.045, 0.20, (0, 0, 0.06), GOLD, "z")
cyl(hm, 0.028, 0.14, (0, 0, -0.08), STEEL, "z")
cyl(hm, 0.012, 0.09, (0, 0, -0.18), DARK, "z")

# عمود تلسكوبي: يختبئ داخل الهيكل في وضع المركبة
mid = node("Mid", body, (0, 0, 0))
box(mid, (0.30, 0.10, 0.62), (0, 0.11, 0.52), STEEL, 0.015)
for x in (-0.19, 0.19):
    rod(mid, (x, 0.11, 0.12), (x, 0.11, 0.88), 0.028, COPPER)
for i in range(5):
    box(mid, (0.32, 0.112, 0.018), (0, 0.11, 0.30 + i * 0.11), GOLD, 0.003)
box(top, (0.38, 0.13, 0.46), (0, 0.13, 0.62), PAINT, 0.03)
box(top, (0.44, 0.05, 0.14), (0, 0.13, 0.86), DARK, 0.012)
box(top, (0.30, 0.012, 0.30), (0, 0.062, 0.62), GOLD, 0.003)
for i in range(6):
    box(top, (0.22, 0.02, 0.018), (0, 0.052, 0.54 + i * 0.034), DARK, 0.003)
# ذراع حفر بدلو، تنفتح من الظهر
dg = node("Digger", top, (0, 0.21, 0.55))
cyl(dg, 0.06, 0.12, (0, 0, 0), GOLD, "x")
box(dg, (0.06, 0.06, 0.44), (0, 0.02, -0.22), PAINT)
rod(dg, (0, 0.08, -0.02), (0, 0.06, -0.30), 0.016, STEEL)
elbow = node("Elbow", dg, (0, 0.02, -0.44))
cyl(elbow, 0.045, 0.09, (0, 0, 0), COPPER, "x")
box(elbow, (0.05, 0.05, 0.38), (0, 0, 0.20), PAINT)
box(elbow, (0.26, 0.10, 0.09), (0, -0.01, 0.43), DARK, 0.012)
box(elbow, (0.27, 0.02, 0.02), (0, -0.065, 0.47), GOLD, 0.003)
for i in range(5):
    box(elbow, (0.025, 0.02, 0.07), (-0.1 + i * 0.05, -0.055, 0.50), STEEL, 0.003)

def star(p, pos, r, axis):  # زخرفة هندسية ثمانية
    d = {"x": (1, 0, 0), "y": (0, 1, 0)}[axis]
    for k, (a, m, t) in enumerate(((0.0, GOLD, 0.008), (math.pi / 4, GOLD, 0.010), (0.0, PAINT, 0.014), (math.pi / 4, GOLD, 0.018))):
        s = r * (1.4 if k < 2 else (0.8 if k == 2 else 0.45))
        o = box(p, (t, s, s) if axis == "x" else (s, t, s), pos, m, 0.002)
        o.rotation_euler = (a, 0, 0) if axis == "x" else (0, 0, a)
    cyl(p, r * 0.14, 0.03, pos, COPPER, axis)

# محرك ظاهر بمروحة وعوادم ملتوية
en = node("Engine", top, (0, 0.34, 0.34))
box(en, (0.24, 0.11, 0.34), (0, 0.04, 0), DARK, 0.02)
for x in (-0.085, 0.085):
    for i in range(4):
        z = -0.12 + i * 0.08
        cyl(en, 0.032, 0.07, (x, 0.12, z), STEEL, "y")
        cyl(en, 0.037, 0.012, (x, 0.135, z), GOLD, "y")
        rod(en, (x, 0.12, z), (x * 2.0, 0.08, z - 0.02), 0.017, STEEL)
        rod(en, (x * 2.0, 0.08, z - 0.02), (x * 2.0, -0.02, z - 0.07), 0.017, STEEL)
for i in range(4):
    rod(en, (-0.085, 0.16, -0.12 + i * 0.08), (0.085, 0.16, -0.10 + i * 0.08), 0.006, COPPER)
box(en, (0.30, 0.27, 0.05), (0, 0.09, 0.20), DARK, 0.02)
fan = node("Fan", en, (0, 0.09, 0.235))
for i in range(7):
    a = math.tau * i / 7
    o = box(fan, (0.038, 0.10, 0.006), (-math.sin(a) * 0.06, math.cos(a) * 0.06, 0), STEEL, 0.002)
    o.rotation_euler = (0, -a, 0)
cyl(fan, 0.028, 0.03, (0, 0, 0.008), GOLD, "z")
for r in (0.12, 0.075):
    for i in range(24):
        a, b = math.tau * i / 24, math.tau * (i + 1) / 24
        rod(en, (math.cos(a) * r, 0.09 + math.sin(a) * r, 0.255), (math.cos(b) * r, 0.09 + math.sin(b) * r, 0.255), 0.005, GOLD)
# ترس دائري مزخرف
sh = node("Shield", top, (-0.36, 0.24, 0.30))
cyl(sh, 0.23, 0.035, (0, 0, 0), GOLD, "x", 48, 0.008)
cyl(sh, 0.20, 0.046, (0, 0, 0), PAINT, "x", 48)
cyl(sh, 0.15, 0.054, (0, 0, 0), GOLD, "x", 48)
cyl(sh, 0.135, 0.060, (0, 0, 0), DARK, "x", 48)
star(sh, (-0.036, 0, 0), 0.115, "x")
for i in range(16):
    a = math.tau * i / 16
    cyl(sh, 0.011, 0.062, (0, math.cos(a) * 0.175, math.sin(a) * 0.175), GOLD, "x", 10)
# نصل معقوف
sw = node("Blade2", top, (0.36, 0.22, 0.10))
def plate(p, pts, th, m):  # مقطع في مستوى (z, y) بسماكة على x
    bm = bmesh.new()
    V = [bm.verts.new(B((-th / 2, y, z))) for z, y in pts]
    f = bm.faces.new(V)
    ex = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(th, 0, 0), verts=[v for v in ex["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj(p, (0, 0, 0), bm, m, 0.002)
plate(sw, [(0.10, -0.045), (0.34, -0.06), (0.56, -0.09), (0.72, -0.05), (0.84, 0.07), (0.66, 0.02), (0.50, 0.035), (0.30, 0.045), (0.10, 0.04)], 0.016, STEEL)
plate(sw, [(0.12, -0.012), (0.45, -0.03), (0.66, -0.02), (0.45, 0.004), (0.12, 0.016)], 0.022, GOLD)
box(sw, (0.05, 0.17, 0.035), (0, 0, 0.09), GOLD, 0.008)
cyl(sw, 0.024, 0.15, (0, 0, 0.0), DARK, "z")
cyl(sw, 0.036, 0.04, (0, 0, -0.09), GOLD, "z")
# شبك أمامي وزخارف الجوانب
box(body, (0.30, 0.17, 0.03), (0, 0.11, 0.965), DARK)
for i in range(9):
    box(body, (0.012, 0.15, 0.012), (-0.12 + i * 0.03, 0.11, 0.99), STEEL, 0.003)
for x in (-0.268, 0.268):
    star(body, (x, 0.19, 0.20), 0.055, "x")
    star(body, (x, 0.19, 0.46), 0.055, "x")
star(top, (0, 0.050, 0.72), 0.10, "y")

# ===== هيئة الوقوف: آلة مصفّحة على هيئة المرجع، برأس برجي آلي بلا وجه =====
bot = node("Bot", body.parent, (0, 0, 0))
def plate_xy(p, pts, z, th, m, bv=0.012):  # صفيحة أمامية: مقطع (x,y) بسماكة على z
    bm = bmesh.new()
    V = [bm.verts.new(B((x, y, z - th / 2))) for x, y in pts]
    f = bm.faces.new(V)
    ex = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=B((0, 0, th)), verts=[v for v in ex["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj(p, (0, 0, 0), bm, m, bv)
def trimmed(p, pts, z, th):  # صفيحة فيروزية بإطار ذهبي ونتوءات
    cx, cy = sum(a for a, _ in pts) / len(pts), sum(b for _, b in pts) / len(pts)
    plate_xy(p, pts, z, th, GOLD)
    plate_xy(p, [(cx + (x - cx) * 0.84, cy + (y - cy) * 0.84) for x, y in pts], z + th * 0.35, th, PAINT)
    for x, y in pts:
        cyl(p, 0.012, 0.012, (cx + (x - cx) * 0.92, cy + (y - cy) * 0.92, z + th * 0.62), GOLD, "z", 10)
def gem(p, pos, r):  # نجمة هندسية ثمانية أمامية
    for a, s, m, d in ((0.0, 1.4, GOLD, 0.008), (math.pi / 4, 1.4, GOLD, 0.012), (0.0, 0.8, PAINT, 0.018), (math.pi / 4, 0.45, COPPER, 0.024)):
        o = box(p, (r * s, r * s, d), pos, m, 0.002)
        o.rotation_euler = (0, a, 0)
def filigree(p, pos, r):
    for i in range(16):
        a, b = math.tau * i / 16, math.tau * (i + 1) / 16
        rr = r * (1.0 if i % 2 else 0.78); rn = r * (0.78 if i % 2 else 1.0)
        rod(p, (pos[0] + math.cos(a) * rr, pos[1] + math.sin(a) * rr, pos[2]), (pos[0] + math.cos(b) * rn, pos[1] + math.sin(b) * rn, pos[2]), 0.006, GOLD)
    gem(p, pos, r * 0.42)

for s, sd in (("L", -1), ("R", 1)):
    # ساق: فخذ وركبة وقصبة مصفّحة وقدم بعجلة
    th = node("P_thigh_" + s, bot, (sd * 0.20, 0.74, 0))
    box(th, (0.14, 0.34, 0.16), (0, 0, 0), DARK, 0.03)
    trimmed(th, [(-0.09, 0.14), (0.09, 0.14), (0.07, -0.13), (-0.07, -0.13)], 0.10, 0.03)
    for x in (-0.085, 0.085):
        rod(th, (x, 0.16, -0.04), (x, -0.18, -0.04), 0.018, STEEL)
    shn = node("P_shin_" + s, bot, (sd * 0.25, 0.33, 0.02))
    cyl(shn, 0.085, 0.20, (0, 0.19, 0), COPPER, "x")
    box(shn, (0.19, 0.32, 0.20), (0, -0.02, 0), PAINT, 0.04)
    trimmed(shn, [(-0.11, 0.17), (0.0, 0.25), (0.11, 0.17), (0.085, -0.17), (-0.085, -0.17)], 0.115, 0.035)
    gem(shn, (0, 0.06, 0.16), 0.045)
    for i in range(3):
        box(shn, (0.12, 0.018, 0.02), (0, -0.08 - i * 0.035, 0.15), DARK, 0.003)
    for x in (-0.11, 0.11):
        rod(shn, (x, 0.14, -0.07), (x, -0.16, -0.09), 0.022, STEEL)
    ft = node("P_foot_" + s, bot, (sd * 0.28, 0.09, 0.04))
    box(ft, (0.20, 0.13, 0.34), (0, -0.02, 0.05), DARK, 0.035)
    box(ft, (0.17, 0.06, 0.20), (0, 0.06, 0.09), PAINT, 0.02)
    box(ft, (0.21, 0.03, 0.05), (0, -0.01, 0.23), GOLD, 0.008)
    wheel(ft, "BWheel_" + s, 0.18, 0.11, sd); bpy.data.objects["BWheel_" + s].location = B((sd * 0.155, 0.08, -0.05))
    # كتف: درع مزخرف وعجلة كبيرة
    sh_ = node("P_shoulder_" + s, bot, (sd * 0.46, 1.52, 0))
    cyl(sh_, 0.10, 0.20, (-sd * 0.06, 0, 0), STEEL, "x")
    box(sh_, (0.26, 0.10, 0.30), (sd * 0.04, 0.12, 0), PAINT, 0.04)
    box(sh_, (0.28, 0.025, 0.32), (sd * 0.04, 0.175, 0), GOLD, 0.008)
    trimmed(sh_, [(-0.13, 0.13), (0.15, 0.13), (0.12, -0.07), (0.0, -0.13), (-0.11, -0.05)], 0.16, 0.035)
    gem(sh_, (0, 0.02, 0.21), 0.055)
    wheel(sh_, "SWheel_" + s, 0.26, 0.15, sd); bpy.data.objects["SWheel_" + s].location = B((sd * 0.24, 0.14, -0.10))
    # إضاءة نهارية على الكتف: خط منكسر وشرطات متدرّجة
    for a, b in (((-0.12, 0.105), (0.125, 0.105)), ((0.125, 0.105), (0.14, -0.01)), ((0.14, -0.01), (0.09, -0.075))):
        rod(sh_, (sd * a[0], a[1], 0.215), (sd * b[0], b[1], 0.215), 0.011, DRL)
    for i in range(4):
        box(sh_, (0.022 - i * 0.003, 0.012, 0.01), (-sd * (0.02 + i * 0.035), 0.072, 0.212), DRL, 0.002)
    # ذراع وساعد مصفّح وقبضة
    ar = node("P_arm_" + s, bot, (sd * 0.54, 1.22, 0.02))
    box(ar, (0.12, 0.28, 0.13), (0, 0.06, 0), DARK, 0.03)
    for x in (-0.07, 0.07):
        rod(ar, (x, 0.2, 0.02), (x, -0.08, 0.04), 0.016, COPPER)
    cyl(ar, 0.075, 0.17, (0, -0.11, 0.02), GOLD, "x")
    fa_ = node("P_forearm_" + s, bot, (sd * 0.59, 0.96, 0.09))
    box(fa_, (0.18, 0.27, 0.19), (0, 0, 0), PAINT, 0.045)
    trimmed(fa_, [(-0.10, 0.13), (0.10, 0.13), (0.075, -0.13), (-0.075, -0.13)], 0.11, 0.028)
    filigree(fa_, (0, 0, 0.15), 0.06)
    box(fa_, (0.20, 0.035, 0.21), (0, -0.15, 0), GOLD, 0.01)
    # قفاز تكتيكي أسود: سوار وحزام وواقي مفاصل وأصابع بعقل وإبهام
    cyl(fa_, 0.075, 0.05, (0, -0.19, 0.02), GLOVE, "y", 18, 0.012)
    cyl(fa_, 0.079, 0.016, (0, -0.19, 0.02), STRAP, "y", 18)
    box(fa_, (0.14, 0.095, 0.11), (0, -0.255, 0.025), GLOVE, 0.035)
    box(fa_, (0.13, 0.035, 0.028), (0, -0.275, 0.09), STRAP, 0.012)
    for i in range(4):
        x = -0.048 + i * 0.032
        box(fa_, (0.028, 0.03, 0.03), (x, -0.276, 0.105), GLOVE, 0.012)
        box(fa_, (0.028, 0.055, 0.038), (x, -0.315, 0.075), GLOVE, 0.012)
        box(fa_, (0.026, 0.028, 0.05), (x, -0.34, 0.045), GLOVE, 0.01)
    box(fa_, (0.035, 0.07, 0.04), (-sd * 0.085, -0.27, 0.055), GLOVE, 0.014)
    # عوادم ظهرية
    ex_ = node("P_exhaust_" + s, bot, (sd * 0.27, 1.62, -0.24))
    rod(ex_, (0, -0.25, 0), (sd * 0.04, 0.18, -0.02), 0.045, STEEL)
    cyl(ex_, 0.058, 0.09, (sd * 0.045, 0.22, -0.022), GOLD, "y")

# خصر
w = node("P_waist", bot, (0, 0.99, 0))
box(w, (0.34, 0.14, 0.22), (0, 0, 0), DARK, 0.04)
trimmed(w, [(-0.16, 0.06), (0.16, 0.06), (0.06, -0.14), (-0.06, -0.14)], 0.13, 0.03)
gem(w, (0, -0.02, 0.18), 0.045)
for x in (-0.19, 0.19):
    cyl(w, 0.085, 0.07, (x, -0.02, 0), GOLD, "x")
ab = node("P_abdomen", bot, (0, 1.14, 0))
box(ab, (0.22, 0.20, 0.17), (0, 0, 0), STEEL, 0.03)
for i in range(4):
    box(ab, (0.27 + i * 0.015, 0.028, 0.21), (0, -0.07 + i * 0.048, 0), DARK if i % 2 else GOLD, 0.008)
# صدر مصفّح بلوحين مزخرفين
ch = node("P_chest", bot, (0, 1.42, 0))
box(ch, (0.54, 0.36, 0.30), (0, 0, -0.02), PAINT, 0.07)
for sd in (-1, 1):
    trimmed(ch, [(sd * 0.012, 0.19), (sd * 0.33, 0.16), (sd * 0.29, -0.06), (sd * 0.012, -0.11)][::sd], 0.15, 0.045)
    filigree(ch, (sd * 0.15, 0.045, 0.21), 0.085)
    for i in range(3):
        box(ch, (0.08, 0.022, 0.03), (sd * 0.17, -0.10 - i * 0.034, 0.135), DARK, 0.004)
trimmed(ch, [(-0.09, -0.11), (0.09, -0.11), (0.0, -0.22)], 0.16, 0.035)
gem(ch, (0, -0.015, 0.20), 0.06)
# محرك ومروحة على الظهر
bk = node("P_engine", bot, (0, 1.44, -0.24))
box(bk, (0.32, 0.30, 0.12), (0, 0, 0), DARK, 0.03)
for i in range(4):
    for x in (-0.09, 0.09):
        cyl(bk, 0.035, 0.08, (x, -0.10 + i * 0.068, -0.08), STEEL, "z")
        cyl(bk, 0.04, 0.014, (x, -0.10 + i * 0.068, -0.11), GOLD, "z")
# الرأس: برج رصد آلي (بلا وجه ولا عيون) قبة مضلّعة وفتحات تهوية من كل الجهات
hd = node("P_turret", bot, (0, 1.73, 0))
cyl(hd, 0.13, 0.05, (0, -0.10, 0), STEEL, "y", 12)
cyl(hd, 0.105, 0.13, (0, -0.02, 0), DARK, "y", 8)
for k in range(8):
    a = math.tau * k / 8
    rod(hd, (math.sin(a) * 0.12, -0.085, math.cos(a) * 0.12), (math.sin(a) * 0.12, 0.05, math.cos(a) * 0.12), 0.013, GOLD)
for j in range(3):
    cyl(hd, 0.116, 0.012, (0, -0.055 + j * 0.036, 0), STEEL, "y", 8)
cyl(hd, 0.145, 0.03, (0, 0.065, 0), GOLD, "y", 24)
for j, (r, y) in enumerate(((0.125, 0.095), (0.11, 0.122), (0.088, 0.146), (0.06, 0.167), (0.03, 0.183))):
    cyl(hd, r, 0.03, (0, y, 0), STEEL if j % 2 == 0 else GOLD, "y", 16)
# حزام العدّة: جيوب ومفتاح ربط ومصباحا ساق
for x in (-0.22, 0.22):
    box(w, (0.09, 0.11, 0.07), (x, -0.08, 0.12), STRAP, 0.02)
    box(w, (0.095, 0.025, 0.075), (x, -0.03, 0.125), GLOVE, 0.008)
    cyl(w, 0.012, 0.012, (x, -0.035, 0.168), GOLD, "z", 10)
rod(w, (0.14, -0.04, 0.17), (0.17, -0.19, 0.17), 0.012, STEEL)
ring(w, 0.022, 0.008, (0.172, -0.205, 0.17), STEEL)
for o in bot.children:
    if o.name.startswith("P_shin_"):
        sx = -1 if o.name.endswith("L") else 1
        cyl(o, 0.035, 0.05, (sx * 0.11, 0.07, 0.11), DARK, "z")
        cyl(o, 0.026, 0.012, (sx * 0.11, 0.07, 0.14), LAMP, "z")
        for k in range(3):
            rod(o, (-sx * 0.09, 0.16 - k * 0.02, -0.10), (-sx * 0.10, -0.15, -0.11 - k * 0.02), 0.008, COPPER if k == 1 else RUBBER)

# السيف: في القبضة اليمنى مائلًا أمام الآلة
sb = node("P_sword", bot, (0.56, 0.72, 0.22))
pts = [(0.08, 0.05), (0.30, 0.07), (0.52, 0.11), (0.74, 0.09), (0.98, -0.07), (0.72, -0.02), (0.50, -0.02), (0.28, -0.045), (0.08, -0.05)]
plate_xy(sb, [(-x, y) for x, y in pts], 0, 0.02, STEEL, 0.004)
plate_xy(sb, [(-0.10, 0.015), (-0.45, 0.04), (-0.68, 0.04), (-0.45, 0.012), (-0.10, -0.012)], 0.004, 0.022, GOLD, 0.002)
box(sb, (0.04, 0.22, 0.06), (-0.06, 0, 0), GOLD, 0.012)
cyl(sb, 0.028, 0.17, (0.04, 0, 0), DARK, "x")
cyl(sb, 0.042, 0.045, (0.14, 0, 0), GOLD, "x")
for c in sb.children:
    pass
# الترس على الساعد الأيسر
sd_ = node("P_shield", bot, (-0.70, 0.98, 0.24))
cyl(sd_, 0.30, 0.04, (0, 0, 0), GOLD, "z", 48, 0.01)
cyl(sd_, 0.265, 0.052, (0, 0, 0), STEEL, "z", 48)
cyl(sd_, 0.20, 0.062, (0, 0, 0), GOLD, "z", 48)
cyl(sd_, 0.182, 0.070, (0, 0, 0), PAINT, "z", 48)
filigree(sd_, (0, 0, 0.045), 0.155)
cyl(sd_, 0.055, 0.11, (0, 0, 0), GOLD, "z", 24, 0.03)
for i in range(18):
    a = math.tau * i / 18
    cyl(sd_, 0.013, 0.07, (math.cos(a) * 0.233, math.sin(a) * 0.233, 0), GOLD, "z", 10)

out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.export_scene.gltf(filepath=out + "/rig.glb", export_format="GLB", export_apply=True, export_yup=True)

# معاينة بالوضعين
def pose(n, x, z=0.0):
    o = bpy.data.objects[n]
    o.rotation_mode = "XYZ"
    o.rotation_euler = (x, -z, 0)

sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 40
sc.cycles.use_denoising = False
sc.render.resolution_x, sc.render.resolution_y = 900, 700
w = bpy.data.worlds.new("w")
sc.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.35, 0.42, 0.52, 1)
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=8)
obj(None, (0, -0.015, 0), bm, mat("floor", (0.19, 0.15, 0.10), 0, 0.9), 0)
sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
sc.collection.objects.link(sun)
sun.data.energy = 3.5
sun.rotation_euler = (0.8, 0.5, 0.3)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.lens = 55

def shot(name, eye, at):
    cam.location = B(eye)
    cam.rotation_euler = (B(at) - B(eye)).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = out + "/" + name
    bpy.ops.render.render(write_still=True)

def show(o, v):
    o.hide_render = not v
    for c in o.children:
        show(c, v)
show(bot, False)
shot("vehicle.png", (2.3, 1.5, 2.3), (0, 0.35, 0.05))
# وضع الآلة الواقفة (نفس قيم mech_rig.gd)
pose("Body", -1.45)
pose("Mast", 1.45)
pose("Crane", 0.55)
pose("Digger", -0.9)
pose("Shield", 0, 1.5708)
bpy.data.objects["Shield"].location = B((-0.66, -0.02, 0.20))
pose("Blade2", 0, 0)
bpy.data.objects["Blade2"].location = B((0.66, -0.06, 0.16))
pose("Elbow", 1.3)
bpy.data.objects["Top"].location.y = -0.0 + 0.0
bpy.data.objects["Top"].location = B((0, 0, 0.72))
bpy.data.objects["Mid"].location = B((0, 0, 0.36))
pose("Wing_L", 0, 0.55)
pose("Wing_R", 0, -0.55)
for s, side in (("L", -1), ("R", 1)):
    bpy.data.objects["Wing_" + s].location.x = side * 0.62
for s, side in (("L", -1), ("R", 1)):
    pose("FArm_" + s, 1.15, side * 0.12)
    pose("Tool_" + s, -1.2)
    pose("Fore_" + s, 2.2)
    bpy.data.objects["Tool_" + s].location.x = side * 0.62
for c in bot.parent.children:
    show(c, c == bot)
shot("robot.png", (1.5, 1.45, 3.9), (0, 1.0, 0))
shot("robot_side.png", (4.3, 1.3, 0.4), (0, 1.0, 0))
