class_name Alert
extends CanvasLayer
## الترصّد: قوس شك يتحرك نحو مصدره، ثم اكتشاف، وثلاث درجات خطر تغيّر سلوك العدو. «دخان» يعيد الخفاء.

var sus := 0.0 # 0..1
var gain := 1.0 # ميزة الظل تخفضه
var extra := 0.0 # مدى كتيبة القطاع
var last := Vector3.INF # آخر موضع رُصد
var cover := false
var found := false
var level := 0 # 0..3
var blind_t := 0.0
var cool := 0.0
var _quiet := 0.0
var _dir := 0.0 # اتجاه المصدر على الشاشة
var _arc: Control

func _ready() -> void:
	layer = 2
	_arc = Control.new()
	_arc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arc.draw.connect(_paint)
	add_child(_arc)

## يعيد true عند ترقّي درجة الخطر
func tick(dt: float, me: Vector3, speed: float, units: Array, view_yaw: float) -> bool:
	blind_t -= dt
	cool -= dt
	var seen := false
	var near := 1e9
	if blind_t <= 0.0:
		for u in units:
			var n := u["n"] as Node3D
			var to := me - n.position
			var d := to.length()
			var reach := 26.0 + level * 5.0 + extra
			if d > reach or d > near:
				continue
			var face := Vector2(sin(n.rotation.y), cos(n.rotation.y))
			if d < 9.0 or face.dot(Vector2(to.x, to.z).normalized()) > 0.35 or u["kind"] == "drone":
				near = d
				seen = true
				_dir = atan2(-to.x, -to.z) - view_yaw
	var up := false
	if seen:
		_quiet = 0.0
		last = me
		sus = minf(1.0, sus + dt * gain * (0.45 if cover else 1.0) * clampf(1.3 - near / 30.0, 0.25, 1.2) * (0.5 if speed < 3.0 else 1.0))
		if sus >= 1.0 and not found:
			found = true
			level = mini(3, level + 1)
			up = true
	else:
		_quiet += dt
		sus = maxf(0.0, sus - dt * 0.3)
		if sus <= 0.0:
			found = false
		if _quiet > 45.0 and level > 0:
			level -= 1
			_quiet = 25.0
	_arc.queue_redraw()
	return up

## ضربة تلقيتها أو أوقعتها تكشفك فورًا
func expose() -> void:
	if blind_t > 0.0:
		return
	sus = 1.0
	found = true
	level = maxi(level, 1)
	_quiet = 0.0

func smoke(host: Node, at: Vector3) -> bool:
	if cool > 0.0:
		return false
	cool = 20.0
	blind_t = 6.0
	sus = 0.0
	found = false
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3, 3)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.55, 0.57, 0.6, 0.45)
	m.albedo_texture = React._soft()
	q.material = m
	p.mesh = q
	p.amount = 40
	p.lifetime = 5.0
	p.one_shot = true
	p.explosiveness = 0.85
	p.spread = 180.0
	p.initial_velocity_max = 3.0
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.gravity = Vector3(0, 0.35, 0)
	host.add_child(p)
	p.global_position = at
	p.emitting = true
	host.get_tree().create_timer(6.0).timeout.connect(p.queue_free)
	return true

func _paint() -> void:
	var c := _arc.size * 0.5
	if sus > 0.02:
		var col := Color(1.0, 0.25, 0.1) if found else Color(1.0, 0.85, 0.4)
		var a := -PI * 0.5 - _dir
		_arc.draw_arc(c, 120.0, a - 0.45 * sus, a + 0.45 * sus, 24, col, 7.0, true)
	for i in 3:
		var at := Vector2(c.x - 26 + i * 26, 100)
		var pts := PackedVector2Array([at + Vector2(0, -9), at + Vector2(9, 0), at + Vector2(0, 9), at + Vector2(-9, 0)])
		if level > i:
			_arc.draw_colored_polygon(pts, Color(1.0, 0.3, 0.12))
		elif level > 0:
			pts.append(pts[0])
			_arc.draw_polyline(pts, Color(1, 1, 1, 0.5), 2.0)
