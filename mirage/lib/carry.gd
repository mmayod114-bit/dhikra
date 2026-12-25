class_name Carry
extends Node3D
## أشياء تُحمل وتُرمى وتُستعمل (جرّة، صندوق، برميل، فانوس). الفكرة على نمط COGITO، بكود خاص.

const KINDS := {"Jar": "جرّة", "Crate": "صندوق", "Barrel": "برميل", "Lamp": "فانوس"}
var items: Array[RigidBody3D] = []
var held: RigidBody3D
var _kit := {}

func spawn(around: Vector3, count := 12) -> void:
	if _kit.is_empty():
		_kit = Towns.kit()
	for i in count:
		var k: String = KINDS.keys()[i % KINDS.size()]
		if not _kit.has(k):
			continue
		var mesh: Mesh = _kit[k]
		var s := 0.4 if k == "Lamp" else 0.7
		var box := mesh.get_aabb()
		var b := RigidBody3D.new()
		b.collision_layer = 16
		b.collision_mask = 1 | 16
		b.mass = 4.0
		b.set_meta("kind", k)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.scale = Vector3.ONE * s
		mi.position = -box.get_center() * s
		b.add_child(mi)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = box.size * s
		cs.shape = sh
		b.add_child(cs)
		if k == "Lamp":
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.7, 0.35)
			l.omni_range = 9.0
			l.visible = false
			l.position.y = box.size.y * s * 0.4
			l.name = "Light"
			b.add_child(l)
		var p := around + Vector3(3.0 + (i % 4) * 1.4, 0, -2.0 + (i / 4) * 1.6)
		p.y = around.y + sh.size.y * 0.5 + 0.3 # يسقط على ما تحته
		b.position = p
		b.sleeping = true
		add_child(b)
		items.append(b)

func nearest(from: Vector3, reach := 2.6) -> RigidBody3D:
	var best: RigidBody3D
	for b in items:
		var d := from.distance_to(b.global_position)
		if d < reach:
			reach = d
			best = b
	return best

## يحمل الأقرب، أو يرمي المحمول إلى الأمام. يعيد رسالة للاعب.
func toggle(from: Vector3, fwd: Vector3) -> String:
	if held != null:
		held.freeze = false
		held.collision_layer = 16
		held.collision_mask = 1 | 16
		held.apply_central_impulse((fwd * 6.0 + Vector3.UP * 3.0) * held.mass)
		held = null
		return "رميت الشيء"
	held = nearest(from)
	if held == null:
		return "لا شيء قريب يُحمل"
	held.freeze = true
	held.collision_layer = 0
	held.collision_mask = 0
	return "حملت: " + str(KINDS[held.get_meta("kind")])

func use(from: Vector3) -> String:
	var b := held if held != null else nearest(from)
	if b == null:
		return "لا شيء يُستعمل"
	if b.has_node("Light"):
		var l := b.get_node("Light") as OmniLight3D
		l.visible = not l.visible
		return "الفانوس مضاء" if l.visible else "أطفأت الفانوس"
	if held == b:
		held.freeze = false
		held.collision_layer = 16
		held.collision_mask = 1 | 16
		held = null
		return "وضعت الشيء"
	return "احمله أولًا"

func follow(from: Vector3, fwd: Vector3, yaw: float) -> void:
	if held != null:
		held.global_position = from + fwd * 0.85 + Vector3.UP * 0.25
		held.rotation = Vector3(0, yaw, 0)
