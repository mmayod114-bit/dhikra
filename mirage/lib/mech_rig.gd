class_name MechRig
extends Node3D
## الآلة الرئيسة: هيكل قائم بطول إنسان، بلا رأس ولا وجه. عجلتان في الأسفل وعجلتان عند طرفي الذراعين.
## المقدمة +Z، وأسفل العجلتين عند y = 0.

var _body: Node3D
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _drill: Node3D
var _t := 0.0
var _mats := {}

func _init() -> void:
	_body = _pivot(self, Vector3(0, 0.86, 0))
	_torso()
	for side: float in [-1.0, 1.0]:
		_leg(side)
		_arm(side)

func _torso() -> void:
	var b := _body
	_box(b, Vector3(0.30, 0.14, 0.24), Vector3(0, 0.02, 0), "dark")     # الحوض
	_cyl(b, 0.055, 0.56, Vector3(0, 0.02, 0), "steel", Vector3.RIGHT)   # محور الوركين
	_cyl(b, 0.09, 0.16, Vector3(0, 0.16, 0), "steel")                   # وصلة الخصر
	for i in 3:
		_cyl(b, 0.105, 0.018, Vector3(0, 0.11 + i * 0.045, 0), "rubber")
	_box(b, Vector3(0.40, 0.42, 0.26), Vector3(0, 0.45, 0), "paint")    # الصدر
	_box(b, Vector3(0.34, 0.10, 0.28), Vector3(0, 0.29, 0), "dark")
	_box(b, Vector3(0.26, 0.22, 0.02), Vector3(0, 0.49, 0.14), "dark")  # لوحة أمامية
	for i in 5:
		_box(b, Vector3(0.22, 0.012, 0.012), Vector3(0, 0.41 + i * 0.038, 0.153), "steel")
	_box(b, Vector3(0.34, 0.025, 0.02), Vector3(0, 0.64, 0.135), "lamp") # شريط الإضاءة
	for x: float in [-0.17, 0.17]:
		for y: float in [0.33, 0.60]:
			_cyl(b, 0.014, 0.02, Vector3(x, y, 0.135), "steel", Vector3.BACK)
	_box(b, Vector3(0.30, 0.34, 0.14), Vector3(0, 0.46, -0.19), "dark") # حقيبة الطاقة
	for x: float in [-0.08, 0.08]:
		_cyl(b, 0.052, 0.34, Vector3(x, 0.46, -0.27), "copper")
		_cyl(b, 0.058, 0.03, Vector3(x, 0.63, -0.27), "steel")
		_cyl(b, 0.058, 0.03, Vector3(x, 0.29, -0.27), "steel")
	# سطح الأكتاف: عتاد غير متناظر بدل الرأس
	_box(b, Vector3(0.44, 0.04, 0.28), Vector3(0, 0.68, -0.01), "steel")
	_box(b, Vector3(0.13, 0.05, 0.10), Vector3(-0.09, 0.725, -0.05), "dark")
	_cyl(b, 0.007, 0.34, Vector3(-0.17, 0.87, -0.08), "dark")
	_cyl(b, 0.016, 0.02, Vector3(-0.17, 1.04, -0.08), "led")
	_cyl(b, 0.045, 0.06, Vector3(0.12, 0.73, -0.04), "copper")          # مكشاف دوار
	for x: float in [-0.19, 0.19]:
		_cyl(b, 0.012, 0.40, Vector3(x, 0.44, -0.13), "rubber")

func _leg(side: float) -> void:
	var hip := _pivot(_body, Vector3(side * 0.27, 0.02, 0))
	_cyl(hip, 0.075, 0.09, Vector3.ZERO, "steel", Vector3.RIGHT)
	_box(hip, Vector3(0.09, 0.36, 0.12), Vector3(0, -0.18, 0), "paint")
	_box(hip, Vector3(0.095, 0.20, 0.03), Vector3(0, -0.18, 0.07), "dark")
	var knee := _pivot(hip, Vector3(0, -0.36, 0))
	_cyl(knee, 0.062, 0.12, Vector3.ZERO, "steel", Vector3.RIGHT)
	_box(knee, Vector3(0.07, 0.30, 0.09), Vector3(0, -0.15, 0), "dark")
	_cyl(knee, 0.022, 0.26, Vector3(0, -0.13, -0.075), "steel")         # مخمد
	_cyl(knee, 0.034, 0.13, Vector3(0, -0.07, -0.075), "copper")
	var axle := _pivot(knee, Vector3(side * 0.06, -0.30, 0))
	_cyl(knee, 0.026, 0.10, Vector3(side * 0.03, -0.30, 0), "steel", Vector3.RIGHT)
	_wheels.append(_wheel(axle, 0.215, 0.13, 16))
	_legs.append(hip)
	_knees.append(knee)

func _arm(side: float) -> void:
	var sh := _pivot(_body, Vector3(side * 0.27, 0.58, 0))
	_cyl(sh, 0.085, 0.14, Vector3.ZERO, "steel", Vector3.RIGHT)
	_box(sh, Vector3(0.11, 0.10, 0.17), Vector3(side * 0.03, 0.05, 0), "paint")
	_box(sh, Vector3(0.065, 0.30, 0.075), Vector3(side * 0.04, -0.17, 0), "paint")
	_cyl(sh, 0.018, 0.26, Vector3(side * 0.04, -0.16, -0.06), "steel")
	var el := _pivot(sh, Vector3(side * 0.04, -0.33, 0))
	_cyl(el, 0.05, 0.10, Vector3.ZERO, "dark", Vector3.RIGHT)
	_box(el, Vector3(0.085, 0.26, 0.09), Vector3(0, -0.13, 0), "dark")
	_box(el, Vector3(0.09, 0.14, 0.095), Vector3(0, -0.12, 0), "paint")
	var wrist := _pivot(el, Vector3(side * 0.035, -0.29, 0))
	_hands.append(_wheel(wrist, 0.11, 0.075, 12))
	if side > 0.0: # أداة الحفر في الجهة اليمنى
		_drill = _pivot(el, Vector3(-0.07, -0.24, 0.02))
		_cyl(_drill, 0.035, 0.08, Vector3(0, -0.04, 0), "steel")
		_cone(_drill, 0.03, 0.16, Vector3(0, -0.16, 0), "copper")
		for i in 3:
			_box(_drill, Vector3(0.062 - i * 0.015, 0.012, 0.012), Vector3(0, -0.11 - i * 0.04, 0), "steel").rotation.y = i * 1.1
	else: # كلّاب تسلق في الجهة اليسرى
		for a: float in [-0.5, 0.0, 0.5]:
			var f := _box(el, Vector3(0.016, 0.12, 0.022), Vector3(0.065 + a * 0.02, -0.26, a * 0.09), "steel")
			f.rotation.x = -a * 0.6
			_box(el, Vector3(0.016, 0.03, 0.06), Vector3(0.065 + a * 0.02, -0.325, a * 0.12 + 0.02), "steel")
	_shoulders.append(sh)
	_elbows.append(el)

func _wheel(at: Node3D, r: float, w: float, treads: int) -> Node3D:
	var spin := _pivot(at, Vector3.ZERO)
	_cyl(spin, r * 0.90, w, Vector3.ZERO, "rubber", Vector3.RIGHT)
	for i in treads:
		var a := TAU * i / treads
		var t := _box(spin, Vector3(w * 1.04, r * 0.13, r * 0.24), Vector3(0, cos(a), sin(a)) * r * 0.90, "rubber")
		t.rotation.x = a
	_cyl(spin, r * 0.60, w * 1.06, Vector3.ZERO, "steel", Vector3.RIGHT)
	_cyl(spin, r * 0.45, w * 1.10, Vector3.ZERO, "dark", Vector3.RIGHT)
	for i in 5:
		var a := TAU * i / 5.0
		var s := _box(spin, Vector3(w * 1.14, r * 0.80, r * 0.09), Vector3(0, cos(a), sin(a)) * r * 0.22, "steel")
		s.rotation.x = a
	_cyl(spin, r * 0.16, w * 1.24, Vector3.ZERO, "copper", Vector3.RIGHT)
	return spin

## تُستدعى كل إطار فيزيائي: السرعة الأفقية م/ث، والتسلق، والملامسة للأرض.
func animate(speed: float, climbing: bool, grounded: bool, dt: float) -> void:
	_t += dt
	var k := minf(1.0, dt * 9.0)
	var run := clampf(speed / 6.0, 0.0, 1.0)
	_body.position.y = lerpf(_body.position.y, 0.86 - run * 0.05 + sin(_t * 2.2) * 0.004, k)
	_body.rotation.x = lerp_angle(_body.rotation.x, 0.12 if climbing else run * 0.22, k)
	for i in 2:
		var ph := _t * 7.0 + PI * i
		var hip := -0.12 - run * 0.12
		var knee := 0.24 + run * 0.20
		var sh := 0.08 + run * 0.35
		var el := -0.25 - run * 0.30
		if climbing:
			hip = -0.55 - sin(ph) * 0.35
			knee = 0.95 + sin(ph) * 0.45
			sh = -2.55 + sin(ph) * 0.45
			el = -0.35 - maxf(0.0, -sin(ph)) * 0.6
		elif not grounded:
			hip = -0.55
			knee = 1.05
			sh = -0.7
			el = -0.9
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, hip, k)
		_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, knee, k)
		_shoulders[i].rotation.x = lerp_angle(_shoulders[i].rotation.x, sh, k)
		_elbows[i].rotation.x = lerp_angle(_elbows[i].rotation.x, el, k)
	var roll := (3.0 if climbing else speed / 0.215) * dt
	for wh in _wheels:
		wh.rotate_x(roll)
	for h in _hands:
		h.rotate_x(roll * (1.6 if climbing else 0.0))
	_drill.rotate_y((18.0 if climbing else 0.0) * dt)

func _pivot(p: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	return n

func _mat(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var d: Array = {"paint": [Color(0.80, 0.55, 0.16), 0.35, 0.45], "dark": [Color(0.11, 0.12, 0.14), 0.7, 0.42],
		"steel": [Color(0.55, 0.57, 0.60), 0.9, 0.32], "copper": [Color(0.72, 0.42, 0.22), 0.95, 0.30],
		"rubber": [Color(0.05, 0.05, 0.055), 0.0, 0.92], "lamp": [Color(0.92, 0.96, 1.0), 0.0, 0.2],
		"led": [Color(0.1, 0.9, 0.55), 0.0, 0.2]}[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = d[0]
	m.metallic = d[1]
	m.roughness = d[2]
	if key == "lamp" or key == "led":
		m.emission_enabled = true
		m.emission = d[0]
	if key == "paint" or key == "dark": # خدوش وتآكل خفيف
		var nz := NoiseTexture2D.new()
		var fn := FastNoiseLite.new()
		fn.frequency = 0.03
		nz.noise = fn
		var g := Gradient.new()
		g.set_color(0, Color(0.62, 0.60, 0.57))
		g.set_color(1, Color.WHITE)
		nz.color_ramp = g
		m.albedo_texture = nz
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 2.0
	_mats[key] = m
	return m

func _put(p: Node3D, mesh: Mesh, pos: Vector3, key: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(key)
	mi.position = pos
	p.add_child(mi)
	return mi

func _box(p: Node3D, size: Vector3, pos: Vector3, key: String) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _put(p, b, pos, key)

func _cyl(p: Node3D, r: float, h: float, pos: Vector3, key: String, axis := Vector3.UP) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	c.rings = 1
	var mi := _put(p, c, pos, key)
	if axis == Vector3.RIGHT:
		mi.rotation.z = PI * 0.5
	elif axis == Vector3.BACK:
		mi.rotation.x = PI * 0.5
	return mi

func _cone(p: Node3D, r: float, h: float, pos: Vector3, key: String) -> MeshInstance3D:
	var mi := _cyl(p, r, h, pos, key)
	var c := mi.mesh as CylinderMesh
	c.bottom_radius = 0.002
	return mi
