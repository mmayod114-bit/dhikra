class_name MechRig
extends Node3D
## الآلة الرئيسة: زاحفة بحجم شخص لا تشبه الإنسان. عجلتان خلفيتان وعجلتان على ذراعي رافعة أماميتين.
## المقدمة +Z، وأسفل العجلتين عند y = 0.

var _body: Node3D
var _booms: Array[Node3D] = []
var _fores: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _springs: Array[Node3D] = []
var _scan: Node3D
var _drill: Node3D
var _t := 0.0
var _mats := {}

func _init() -> void:
	_body = _pivot(self, Vector3(0, 0.46, -0.22)) # يدور حول المحور الخلفي عند التسلق
	_chassis()
	for side: float in [-1.0, 1.0]:
		_rear(side)
		_boom(side)

func _chassis() -> void:
	var c := _pivot(_body, Vector3(0, 0, 0.22))
	_box(c, Vector3(0.56, 0.16, 0.92), Vector3(0, 0, 0), "dark")          # القاعدة
	_box(c, Vector3(0.50, 0.16, 0.58), Vector3(0, 0.15, -0.10), "paint")  # صندوق المحرك
	_box(c, Vector3(0.48, 0.05, 0.36), Vector3(0, 0.15, 0.33), "paint").rotation.x = 0.42 # مقدمة مائلة
	_box(c, Vector3(0.40, 0.035, 0.02), Vector3(0, 0.03, 0.47), "lamp")   # شريط إضاءة
	for x: float in [-0.29, 0.29]:
		_box(c, Vector3(0.03, 0.10, 0.80), Vector3(x, 0.02, 0), "steel")
		for i in 6:
			_cyl(c, 0.013, 0.025, Vector3(x * 1.05, 0.02, -0.34 + i * 0.136), "copper", Vector3.RIGHT)
		_cyl(c, 0.018, 0.60, Vector3(x * 0.86, 0.27, -0.08), "steel", Vector3.BACK) # قضيب حماية
		for z: float in [-0.37, 0.21]:
			_cyl(c, 0.014, 0.08, Vector3(x * 0.86, 0.235, z), "steel")
	for i in 6:
		_box(c, Vector3(0.30, 0.008, 0.028), Vector3(0, 0.235, -0.34 + i * 0.055), "dark") # فتحات تبريد
	for x: float in [-0.12, 0.12]:
		_cyl(c, 0.07, 0.34, Vector3(x, 0.06, -0.50), "copper", Vector3.RIGHT)  # خلايا الطاقة
	_cyl(c, 0.085, 0.06, Vector3(0, 0.26, 0.06), "steel")                  # قاعدة المكشاف
	_cyl(c, 0.028, 0.32, Vector3(0, 0.44, 0.06), "dark")
	_scan = _pivot(c, Vector3(0, 0.62, 0.06))
	_box(_scan, Vector3(0.28, 0.035, 0.06), Vector3.ZERO, "steel")          # هوائي دوار مسطح
	_cyl(_scan, 0.022, 0.03, Vector3(0.13, 0.03, 0), "led")
	_cyl(c, 0.006, 0.30, Vector3(-0.20, 0.38, -0.34), "dark")
	_drill = _pivot(c, Vector3(0, -0.07, 0.50))
	_cyl(_drill, 0.05, 0.10, Vector3(0, 0, -0.02), "steel", Vector3.BACK)
	_cone(_drill, 0.045, 0.18, Vector3(0, 0, 0.11), "copper").rotation.x = -PI * 0.5
	for i in 3:
		_box(_drill, Vector3(0.09 - i * 0.022, 0.014, 0.014), Vector3(0, 0, 0.07 + i * 0.045), "steel").rotation.z = i * 1.1

func _rear(side: float) -> void:
	var p := _pivot(_body, Vector3(side * 0.33, 0, 0))
	_cyl(p, 0.075, 0.12, Vector3.ZERO, "steel", Vector3.RIGHT)
	var arm := _pivot(p, Vector3(side * 0.05, 0, 0))
	arm.rotation.x = 0.9
	_box(arm, Vector3(0.06, 0.32, 0.10), Vector3(0, -0.16, 0), "paint")
	var spring := _pivot(arm, Vector3(side * 0.02, -0.14, 0.085))
	_cyl(spring, 0.018, 0.22, Vector3.ZERO, "steel")
	for i in 6:
		_cyl(spring, 0.034, 0.012, Vector3(0, -0.07 + i * 0.028, 0), "copper")
	_springs.append(spring)
	var axle := _pivot(arm, Vector3(side * 0.10, -0.33, 0))
	_wheels.append(_wheel(axle, 0.235, 0.15, 18))

func _boom(side: float) -> void:
	var sh := _pivot(_body, Vector3(side * 0.34, 0.02, 0.55))
	_cyl(sh, 0.07, 0.11, Vector3.ZERO, "steel", Vector3.RIGHT)
	_box(sh, Vector3(0.055, 0.31, 0.085), Vector3(side * 0.05, -0.15, 0), "paint")
	_cyl(sh, 0.017, 0.24, Vector3(side * 0.05, -0.13, 0.065), "steel")   # مكبس
	var el := _pivot(sh, Vector3(side * 0.05, -0.30, 0))
	_cyl(el, 0.052, 0.09, Vector3.ZERO, "dark", Vector3.RIGHT)
	_box(el, Vector3(0.05, 0.30, 0.07), Vector3(0, -0.15, 0), "dark")
	_box(el, Vector3(0.056, 0.13, 0.076), Vector3(0, -0.13, 0), "paint")
	var wrist := _pivot(el, Vector3(side * 0.08, -0.30, 0))
	_hands.append(_wheel(wrist, 0.17, 0.11, 14))
	for a: float in [-1.0, 0.0, 1.0]: # مخالب تثبيت فوق العجلة
		_box(el, Vector3(0.014, 0.11, 0.018), Vector3(a * 0.03, -0.37, -0.20), "steel").rotation.x = 0.5
	_booms.append(sh)
	_fores.append(el)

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
	var k := minf(1.0, dt * 8.0)
	var run := clampf(speed / 6.0, 0.0, 1.0)
	var pitch := -0.55 if climbing else (-run * 0.04)
	_body.rotation.x = lerp_angle(_body.rotation.x, pitch, k)
	_body.position.y = lerpf(_body.position.y, 0.46 + sin(_t * 11.0) * 0.006 * run, k)
	for i in 2:
		var ph := _t * 7.0 + PI * i
		var sh := -1.35
		var el := 0.65
		if climbing:
			sh = -2.45 + sin(ph) * 0.45
			el = 0.25 + maxf(0.0, -sin(ph)) * 0.8
		elif not grounded:
			sh = -1.7
			el = 0.3
		_booms[i].rotation.x = lerp_angle(_booms[i].rotation.x, sh, k)
		_fores[i].rotation.x = lerp_angle(_fores[i].rotation.x, el, k)
		_springs[i].scale.y = 1.0 + sin(_t * 9.0 + i * 2.0) * 0.08 * run
	var roll := (3.0 if climbing else speed / 0.22) * dt
	for wh in _wheels + _hands:
		wh.rotate_x(roll)
	_scan.rotate_y(1.4 * dt)
	_drill.rotate_z((18.0 if climbing else 0.0) * dt)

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
	c.top_radius = 0.002
	return mi
