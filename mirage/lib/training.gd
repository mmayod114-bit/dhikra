class_name Training
extends Node3D
## يكسو علامات منطقة التدريب بقطع منمذجة (tools/bake_training.py). التصادم والمنطق كما هما.

var district: Node3D

func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for n in district.find_children("Grapple_Anchor_*", "Node3D", true, false):
		_put("grapple_ring", (n as Node3D).global_position, 0.0)
		_hide(n)
	for n in district.find_children("Climb_Cracked_Wall_*", "Node3D", true, false):
		_wall(n as Node3D)
	for n in district.find_children("Switch_Flood_Valve_*", "Node3D", true, false):
		var box := _box(n)
		var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
		if _put("valve", foot, 0.0) != null:
			_hide(n)
	for n in district.find_children("Lift_Flood_Escape_*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var box := _box(mi)
		var deck := _put("platform", Vector3(box.get_center().x, box.end.y + 0.02, box.get_center().z), 0.0)
		if deck != null:
			deck.reparent(mi) # تتحرك مع المصعد
			mi.layers = 0

func _meshes(n: Node) -> Array:
	var out: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		out.append(n)
	return out

func _box(n: Node) -> AABB:
	var box := AABB((n as Node3D).global_position, Vector3.ZERO)
	var first := true
	for mi: MeshInstance3D in _meshes(n):
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

# إخفاء الرسم فقط؛ الأبناء والتصادم يبقون
func _hide(n: Node) -> void:
	for mi: MeshInstance3D in _meshes(n):
		mi.layers = 0

func _put(id: String, at: Vector3, yaw: float) -> Node3D:
	var path := "res://assets/props/%s.glb" % id
	if not ResourceLoader.exists(path):
		return null
	var node: Node3D = (load(path) as PackedScene).instantiate()
	add_child(node)
	node.name = "%s_%d" % [id, get_child_count()]
	node.global_position = at
	node.rotation.y = yaw
	return node

# يلصق الجدار بأقرب واجهة حول العلامة؛ إن لم توجد يبقى الأصل كما هو
func _wall(marker: Node3D) -> void:
	var space := get_world_3d().direct_space_state
	var at := _box(marker).get_center()
	var own: Array[RID] = []
	for body in marker.find_children("*", "CollisionObject3D", true, false):
		own.append((body as CollisionObject3D).get_rid())
	var best := {}
	var near := 3.0
	for i in 8:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		var q := PhysicsRayQueryParameters3D.create(at - dir * 0.6, at + dir * 3.0)
		q.exclude = own
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and at.distance_to(hit["position"]) < near and absf((hit["normal"] as Vector3).y) < 0.3:
			near = at.distance_to(hit["position"])
			best = hit
	if best.is_empty():
		return
	var normal: Vector3 = best["normal"]
	var face: Vector3 = best["position"] + normal * 0.06
	var down := PhysicsRayQueryParameters3D.create(face + normal * 0.5, face + normal * 0.5 + Vector3.DOWN * 12.0)
	down.exclude = own
	var floor_hit := space.intersect_ray(down)
	var base: float = floor_hit["position"].y if not floor_hit.is_empty() else 0.0
	var wall := _put("climb_wall", Vector3(face.x, base, face.z), atan2(normal.x, normal.z))
	if wall != null:
		wall.scale.y = clampf((at.y + 0.8 - base) / 5.1, 0.6, 1.8)
		_hide(marker)
