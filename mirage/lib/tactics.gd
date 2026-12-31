class_name Tactics
extends Node
## نبضة الرصد، شحنات التركيز من التعطيل الصامت، وعقود ميدانية بشرط.

# [النص، العدد، الشرط: "unseen" دون اكتشاف / "unhurt" دون إصابة]
const CONTRACTS := [
	["عطّل 3 آليات صامتًا", 3, "unseen"],
	["أسقط 5 آليات دون أن تُصاب", 5, "unhurt"],
]

var combat: Combat
var focus := 0 # 0..3
var scan_cool := 0.0
var _job := 0
var _count := 0

## خلف الهدف أو لم يَرَك بعد: ضربة قريبة تعطّله دون إنذار
func silent(u: Dictionary) -> bool:
	if u["kind"] == "boss" or combat.alert.found or combat.alert.sus >= 0.6:
		return false
	# الإسقاط الصامت من الخلف أو الجنب فقط
	var n := u["n"] as Node3D
	var to: Vector3 = combat.host.pl.global_position - n.position
	to.y = 0.0
	return n.basis.z.normalized().dot(to.normalized()) < 0.25

func downed(u: Dictionary, quiet: bool) -> void:
	if quiet:
		focus = mini(3, focus + 1)
	var need: String = CONTRACTS[_job][2]
	if u["kind"] == "boss" or (need == "unseen" and not quiet):
		return
	_count += 1
	if _count >= int(CONTRACTS[_job][1]):
		combat.hp = 100.0
		focus = 3
		combat.host._say("اكتمل العقد: امتلأ الدرع والتركيز")
		_job = (_job + 1) % CONTRACTS.size()
		_count = 0

func hurt() -> void:
	if CONTRACTS[_job][2] == "unhurt":
		_count = 0

func line() -> String:
	return "%s (%d/%d)  |  تركيز %d" % [CONTRACTS[_job][0], _count, CONTRACTS[_job][1], focus]

## يبطئ الزمن ويعطّل ما يصل إلى ثلاث آليات قريبة أمامك
func strike(from: Vector3, fwd: Vector3) -> void:
	if focus == 0:
		combat.host._say("التركيز يُشحن بالتعطيل الصامت")
		return
	var near := combat.units.filter(func(u):
		var d: Vector3 = (u["n"] as Node3D).position - from
		return u["kind"] != "boss" and d.length() < 14.0 and d.normalized().dot(fwd) > -0.2)
	if near.is_empty():
		return
	near.sort_custom(func(a, b): return (a["n"] as Node3D).position.distance_to(from) < (b["n"] as Node3D).position.distance_to(from))
	near = near.slice(0, focus)
	focus -= near.size()
	Engine.time_scale = 0.3
	for i in near.size():
		var u: Dictionary = near[i]
		get_tree().create_timer(0.2 * i + 0.05, true, false, true).timeout.connect(func():
			if combat.units.has(u):
				var at: Vector3 = (u["n"] as Node3D).position + Vector3.UP
				React.ring(combat, at, 2.5, Color(0.3, 0.95, 0.9, 0.9), 0.2)
				combat.finish(u, true))
	get_tree().create_timer(0.2 * near.size() + 0.2, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

## تُظهر الآليات والنوى من خلف الجدران خمس ثوانٍ
func scan(at: Vector3) -> void:
	if scan_cool > 0.0:
		combat.host._say("الرصد يُعاد شحنه")
		return
	scan_cool = 12.0
	React.ring(combat, at, 70.0, Color(0.3, 0.9, 1.0, 0.8), 1.2)
	for u in combat.units:
		var n := u["n"] as Node3D
		if n.position.distance_to(at) < 80.0:
			_mark(n.global_position + Vector3.UP * (7.0 if u["kind"] == "boss" else 2.4), Color(1.0, 0.3, 0.15))
	for c: Node3D in combat.board._cores.values():
		if c.global_position.distance_to(at) < 160.0:
			_mark(c.global_position + Vector3.UP * 1.5, Color(0.3, 0.95, 0.9))

func _mark(at: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.35
	s.height = 0.9
	s.radial_segments = 4
	s.rings = 1
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.no_depth_test = true
	m.disable_fog = true
	mi.material_override = m
	combat.add_child(mi)
	mi.global_position = at
	get_tree().create_timer(5.0).timeout.connect(mi.queue_free)
