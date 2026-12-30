class_name BossRig
extends Node3D
## نموذج آلة من Blender مع حركة إجرائية: وقفة حية، مشي، عجلات، دوّارات، أقمشة، وضربة.

var model := ""
var _j := {} # اسم المفصل -> عقدة
var _rest := {}
var _t := 0.0
var _last := Vector3.INF
var _gait := 0.0
var _move := 0.0
var _hit := 0.0
var _flinch := Spring.new(3.5, 0.3)

static func make(name_: String, size := 1.2) -> BossRig:
	var r := BossRig.new()
	r.model = name_
	var path := "res://assets/chars/%s.glb" % name_
	if not ResourceLoader.exists(path):
		return r
	var body := (load(path) as PackedScene).instantiate() as Node3D
	body.scale = Vector3.ONE * size
	r.add_child(body)
	var tail := RegEx.create_from_string("[._]?\\d{3}$")
	for n: Node in body.find_children("*", "Node3D", true, false):
		if n is MeshInstance3D:
			(n as MeshInstance3D).visibility_range_end = 230.0
			continue
		var key := tail.sub(str(n.name), "")
		r._j[key] = n
		r._rest[key] = (n as Node3D).transform
	return r

func flinch(power: float) -> void:
	_flinch.v -= power * 5.0

## ضربة: الذراعان يرتفعان ثم يهويان
func strike() -> void:
	_hit = 1.0

func _turn(key: String, axis: Vector3, angle: float) -> void:
	if _j.has(key):
		var rest: Transform3D = _rest[key]
		(_j[key] as Node3D).basis = rest.basis * Basis(axis, angle)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	var p := global_position
	var speed := 0.0 if _last == Vector3.INF else Vector2(p.x - _last.x, p.z - _last.z).length() / maxf(dt, 0.001)
	_last = p
	_move = move_toward(_move, clampf(speed / 2.0, 0.0, 1.0), dt * 3.0)
	_gait += dt * clampf(speed, 0.0, 8.0) * 1.6
	_hit = maxf(0.0, _hit - dt * 1.6)
	_flinch.step(0.0, dt)
	var s := sin(_gait)
	var breathe := sin(_t * 1.7)
	# 1→0.6 رفع (تمهيد)، ثم هويّ سريع وارتداد
	var swing := 0.0
	if _hit > 0.6:
		swing = -2.0 * (1.0 - _hit) / 0.4
	elif _hit > 0.0:
		swing = lerpf(0.7, -2.0, clampf((_hit - 0.4) / 0.2, 0.0, 1.0)) if _hit > 0.4 else 0.7 * _hit / 0.4
	for k: String in ["L", "R"]:
		var side := 1.0 if k == "L" else -1.0
		_turn("leg_" + k, Vector3.RIGHT, s * side * 0.45 * _move)
		_turn("shin_" + k, Vector3.RIGHT, maxf(0.0, -cos(_gait) * side) * 0.6 * _move)
		_turn("arm_" + k, Vector3.RIGHT, -s * side * 0.3 * _move + swing + breathe * 0.04)
		_turn("fore_" + k, Vector3.RIGHT, -0.12 - breathe * 0.05 + minf(0.0, swing) * 0.35)
		_turn("pod_" + k, Vector3.RIGHT, -0.25 * _hit + sin(_t * 0.8 + side) * 0.05)
		_turn("crane_" + k, Vector3.FORWARD, sin(_t * 0.9 + side) * 0.12 + swing * 0.4)
	_turn("torso", Vector3.UP, s * 0.1 * _move + sin(_t * 0.6) * 0.06 * (1.0 - _move) + _hit * 0.2)
	if absf(_flinch.x) > 0.001 or absf(_flinch.v) > 0.01:
		rotation.x = _flinch.x * 0.5
	_turn("head", Vector3.UP, sin(_t * 0.45) * 0.45 * (1.0 - _hit))
	_turn("crane", Vector3.UP, sin(_t * 0.5) * 0.8)
	for i in 3:
		_turn("cloth%d" % i, Vector3.RIGHT, sin(_t * 3.0 + i * 1.3) * 0.18 + _move * 0.5)
	for key: String in _j:
		var n := _j[key] as Node3D
		if key.begins_with("wheel"):
			n.rotate_object_local(Vector3.RIGHT, dt * speed * 2.0)
		elif key.begins_with("spin"):
			var fast := 1.6 + _hit * 14.0
			if key == "spin_L" or key == "spin_R":
				n.rotate_object_local(Vector3.BACK, dt * fast * 3.0)
			else:
				n.rotate_object_local(Vector3.UP, dt * fast * (-1.0 if key == "spin1" else 1.0))
	if _j.has("hips"):
		var hips: Transform3D = _rest["hips"]
		(_j["hips"] as Node3D).position = hips.origin + Vector3.UP * (breathe * 0.025 + absf(cos(_gait)) * 0.07 * _move)
