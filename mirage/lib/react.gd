class_name React
extends Node3D
## تفاعل البيئة مع الحركة: آثار تظهر وتختفي، غبار تحت العجلات، وأوراق تتساقط وتتطاير.

const MARKS := 80
const LIFE := 9.0

var _mm: MultiMesh
var _age := PackedFloat32Array()
var _at: Array[Transform3D] = []
var _next := 0
var _last := Vector3.INF
var _dust: CPUParticles3D
var _kick: CPUParticles3D
var _fall: CPUParticles3D
var centre := Vector2.ZERO

func _ready() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(0.45, 0.85)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = q
	_mm.instance_count = MARKS * 2
	_age.resize(MARKS * 2)
	_at.resize(MARKS * 2)
	for i in MARKS * 2:
		_age[i] = LIFE
		_mm.set_instance_color(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))
	add_child(mi)
	_dust = _puffs(24, 0.9, Vector2(0.9, 0.9), Color(0.72, 0.6, 0.45, 0.35), _soft(), 0.4)
	_kick = _puffs(20, 1.1, Vector2(0.16, 0.1), Color(0.45, 0.42, 0.14), null, -5.0)
	_fall = _puffs(90, 7.0, Vector2(0.14, 0.09), Color(0.5, 0.46, 0.12), null, -0.55)
	_fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fall.emission_box_extents = Vector3(22, 1, 22)
	_fall.initial_velocity_max = 1.2
	_fall.spread = 180.0

static func _soft() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	return t

func _puffs(n: int, life: float, size: Vector2, col: Color, tex: Texture2D, grav: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.albedo_texture = tex
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex != null:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
	q.material = m
	p.mesh = q
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0.5, grav, 0.2)
	p.angle_max = 360.0
	p.angular_velocity_max = 200.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	add_child(p)
	return p

## me موضع الآلة، fwd اتجاهها، grounded على الأرض
func tick(dt: float, me: Vector3, fwd: Vector3, grounded: bool, speed: float) -> void:
	var p := Vector2(me.x, me.z) - centre
	var green := p.distance_to(Highlands.AT) < 260.0 or p.distance_to(Karst.AT) < 220.0
	var ground := BiomeWorld.h_at(me.x, me.z)
	var moving := grounded and speed > 1.5 and me.y - ground < 2.0
	_dust.global_position = Vector3(me.x, ground + 0.2, me.z) - fwd * 0.7
	_dust.emitting = moving and not green
	_kick.global_position = Vector3(me.x, ground + 0.15, me.z)
	_kick.emitting = moving and green
	_fall.global_position = me + Vector3.UP * 9.0
	_fall.emitting = green
	if moving and (_last == Vector3.INF or me.distance_to(_last) > 0.8):
		_last = me
		var right := Vector3(-fwd.z, 0, fwd.x)
		var yaw := atan2(fwd.x, fwd.z)
		for s: float in [-0.5, 0.5]:
			var at := me + right * s
			at.y = BiomeWorld.h_at(at.x, at.z) + 0.04
			_at[_next] = Transform3D(Basis(Vector3.UP, yaw), at)
			_mm.set_instance_transform(_next, _at[_next])
			_age[_next] = 0.0
			_next = (_next + 1) % (MARKS * 2)
	for i in MARKS * 2:
		if _age[i] < LIFE:
			_age[i] += dt
			_mm.set_instance_color(i, Color(0.12, 0.08, 0.05, 0.55 * clampf(1.0 - _age[i] / LIFE, 0.0, 1.0)))

## شرارات وغبار لحظة التلامس، ثم أثر على الأرض
static func hit(host: Node, at: Vector3, col: Color, big := false) -> void:
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.05, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	b.material = m
	p.mesh = b
	p.amount = 34 if big else 14
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.45
	p.local_coords = false
	p.spread = 180.0
	p.particle_flag_align_y = true
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 11.0 if big else 7.0
	p.gravity = Vector3(0, -14, 0)
	host.add_child(p)
	p.global_position = at
	p.emitting = true
	host.get_tree().create_timer(0.8).timeout.connect(p.queue_free)

## حلقة أرضية (موجة صدمة أو إنذار ضربة الزعيم)
static func ring(host: Node, at: Vector3, radius: float, col: Color, time: float) -> void:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.92
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 4
	mi.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	mi.material_override = m
	host.add_child(mi)
	mi.global_position = at + Vector3.UP * 0.15
	mi.scale = Vector3(0.3, 0.6, 0.3)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(radius, 0.6, radius), time)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
