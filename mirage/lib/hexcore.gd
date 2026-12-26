class_name Hexcore
extends Node3D
## الزعيم الأخير «مُجَمِّع الطاقة السداسي»: يتشكل على خمس مراحل خلال 3.5 ثانية.

var _iron: StandardMaterial3D
var _gold: StandardMaterial3D
var _core: StandardMaterial3D
var _spin: Node3D
var ready_to_fight := false

func _ready() -> void:
	_iron = Combat._mat(Color(0.16, 0.16, 0.18), 0.85, 0.4)
	_gold = Combat._mat(Color(0.75, 0.55, 0.2), 0.95, 0.3)
	_core = Combat._mat(Color(1.0, 0.3, 0.08), 0.0, 0.4, 3.0)
	# 1: قاعدة تنغرز  2: أذرع تنفتح  3: أبراج ترتفع  4: قلب يصعد  5: حلقة تدور
	var base := _hex(self, 2.6, 0.7, Vector3(0, -2.0, 0), _iron)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(base, "position:y", 0.4, 0.6)
	var arms: Array[Node3D] = []
	for i in 6:
		var pivot := Node3D.new()
		pivot.rotation.y = i * TAU / 6.0
		pivot.position.y = 0.6
		add_child(pivot)
		var arm := Node3D.new()
		pivot.add_child(arm)
		_box(arm, Vector3(0.55, 0.45, 2.4), Vector3(0, 0, 1.2), _iron)
		_box(arm, Vector3(0.75, 0.2, 0.7), Vector3(0, 0.32, 2.0), _gold)
		_hex(arm, 0.5, 0.35, Vector3(0, -0.2, 2.5), _gold)
		arm.rotation.x = -1.45
		arms.append(arm)
	for i in 6:
		(tw if i == 0 else tw.parallel()).tween_property(arms[i], "rotation:x", 0.12, 0.8)
	for i in 3:
		var t := _hex(self, 0.55, 2.2, Vector3.ZERO, _iron)
		t.position = Vector3(cos(i * TAU / 3.0) * 1.7, -0.5, sin(i * TAU / 3.0) * 1.7)
		_hex(t, 0.62, 0.2, Vector3(0, 1.15, 0), _core)
		(tw if i == 0 else tw.parallel()).tween_property(t, "position:y", 2.2, 0.7)
	var heart := _hex(self, 0.9, 1.1, Vector3(0, 0.5, 0), _core)
	_hex(heart, 1.05, 0.18, Vector3(0, 0.62, 0), _gold)
	_hex(heart, 1.05, 0.18, Vector3(0, -0.62, 0), _gold)
	tw.tween_property(heart, "position:y", 3.4, 0.8)
	_spin = Node3D.new()
	_spin.position.y = 3.4
	add_child(_spin)
	for i in 12:
		var a := i * TAU / 12.0
		var seg := _box(_spin, Vector3(0.9, 0.22, 0.22), Vector3(cos(a), 0, sin(a)) * 2.1, _gold)
		seg.rotation.y = -a + PI * 0.5
	_spin.scale = Vector3.ONE * 0.01
	tw.tween_property(_spin, "scale", Vector3.ONE, 0.6)
	tw.tween_callback(func(): ready_to_fight = true)

func _process(dt: float) -> void:
	_spin.rotation.y += dt * 1.6

func _box(to: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _put(to, b, at, m)

func _hex(to: Node3D, r: float, h: float, at: Vector3, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r * 0.85
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 6
	c.rings = 1
	return _put(to, c, at, m)

func _put(to: Node3D, mesh: Mesh, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	to.add_child(mi)
	return mi
