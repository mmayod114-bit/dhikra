class_name Arena
extends Node3D
## ساحة الزعيم: جدار طاقة يُغلق حولك، شريط حياة كبير، وضربة أرضية يسبقها إنذار.

const R := 22.0

var active := {} # وحدة الزعيم
var centre := Vector3.ZERO
var _wall: Node3D
var _bar: ProgressBar
var _title: Label
var _slam := 5.0

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.position = Vector2(-220, 24)
	box.custom_minimum_size = Vector2(440, 0)
	layer.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	box.add_child(_title)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(440, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.12, 0.08)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.6)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
	box.add_child(_bar)
	layer.visible = false
	set_meta("layer", layer)

func begin(boss: Dictionary) -> void:
	active = boss
	_slam = 4.0
	centre = boss["home"]
	_wall = Node3D.new()
	add_child(_wall)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.3, 0.12, 0.22)
	for i in 24:
		var a := i * TAU / 24.0
		var at := centre + Vector3(cos(a), 0, sin(a)) * R
		at.y = BiomeWorld.h_at(at.x, at.z) + 3.0
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(TAU * R / 24.0 + 0.2, 9.0, 0.4)
		cs.shape = sh
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(TAU * R / 24.0 - 0.3, 7.0)
		mi.mesh = q
		mi.material_override = m
		body.add_child(mi)
		_wall.add_child(body)
		body.global_position = at
		body.rotation.y = -a + PI * 0.5
	_title.text = str(boss["base"]["boss"])
	_bar.max_value = boss["max"]
	(get_meta("layer") as CanvasLayer).visible = true

func end() -> void:
	active = {}
	if _wall != null:
		_wall.queue_free()
		_wall = null
	(get_meta("layer") as CanvasLayer).visible = false

## يعيد ضرر الضربة الأرضية على اللاعب إن أصابته
func tick(dt: float, me: Vector3) -> float:
	if active.is_empty():
		return 0.0
	_bar.value = active["hp"]
	_slam -= dt
	if _slam > 0.0:
		return 0.0
	var boss := active["n"] as Node3D
	var rage: bool = active["hp"] < active["max"] * 0.5
	_slam = 4.0 if rage else 6.0
	var at := boss.position
	React.ring(self, at, 10.0, Color(1.0, 0.1, 0.05, 0.9), 1.1)
	get_tree().create_timer(1.1).timeout.connect(func():
		if not active.is_empty():
			React.ring(self, at, 10.5, Color(1.0, 0.75, 0.4, 1.0), 0.3)
			React.hit(self, at + Vector3.UP * 0.5, Color(1.0, 0.6, 0.25), true)
			set_meta("slam_at", at))
	return 0.0

func slam_damage(me: Vector3) -> float:
	if not has_meta("slam_at"):
		return 0.0
	var at: Vector3 = get_meta("slam_at")
	remove_meta("slam_at")
	return 22.0 if Vector2(me.x - at.x, me.z - at.z).length() < 10.5 and me.y - at.y < 2.0 else 0.0
