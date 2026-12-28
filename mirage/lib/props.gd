class_name Props
extends Node3D
## مشاهد حول المقر: مخازن وحطب وعشب يتمايل. النماذج من tools/bake_props.py.

var centre := Vector2.ZERO

# المشهد: [النموذج، إزاحة x، إزاحة z، دوران]
const SCENES := {
	"store": [["crate", 0.0, 0.0, 0.0], ["crate", 1.9, 0.2, 0.3], ["barrel", -1.6, 0.4, 0.0], ["barrel", -2.4, -0.2, 1.0]],
	"yard": [["wood", 0.0, 0.0, 0.3], ["crate", 3.0, 1.2, 1.2], ["barrel", -2.6, 1.0, 0.0]],
}
var _parts := {}
var _xfs := {}

func _ready() -> void:
	await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	var names: Array = SCENES.keys()
	var placed: Array[Vector2] = []
	for i in 90:
		if placed.size() >= 14:
			break
		var p := centre + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30.0, 130.0)
		if not _free(p, 7.0) or placed.any(func(q: Vector2) -> bool: return q.distance_to(p) < 24.0):
			continue
		placed.append(p)
		var yaw := rng.randf() * TAU
		for e in SCENES[names[placed.size() % names.size()]]:
			var q := p + Vector2(e[1], e[2]).rotated(-yaw)
			_add(e[0], q, yaw + float(e[3]), 1.0)
	for i in 2600:
		var p := centre + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 150.0
		if _free(p, 0.0):
			_add("tuft" if i % 9 == 0 else "grass", p, rng.randf() * TAU, rng.randf_range(0.6, 1.3))
	for id: String in _xfs:
		var low := id in ["grass", "tuft"]
		BiomeWorld._mm_parts(self, _parts[id], _xfs[id], 55.0 if low else 160.0, not low)

# أرض مكشوفة: فوق الماء، مستوية، ولا شيء مبني فوقها
func _free(p: Vector2, r: float) -> bool:
	var y := BiomeWorld.h_at(p.x, p.y)
	if y < BiomeWorld.WL + 0.4 or BiomeWorld.slope_at(p.x, p.y) > 0.25:
		return false
	var space := get_world_3d().direct_space_state
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		var q := p + o
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, y + 60.0, q.y), Vector3(q.x, y - 3.0, q.y)))
		if not hit.is_empty() and (hit["position"] as Vector3).y > BiomeWorld.h_at(q.x, q.y) + 0.6:
			return false
	return true

func _add(id: String, p: Vector2, yaw: float, s: float) -> void:
	if not _parts.has(id):
		var path := "res://assets/props/%s.glb" % id
		var parts: Array = BiomeWorld._mesh_of(load(path) as PackedScene) if ResourceLoader.exists(path) else []
		if id in ["grass", "tuft"]:
			for pt in parts:
				Wind.apply(pt[0], 0.18)
		_parts[id] = parts
		_xfs[id] = []
	_xfs[id].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(p.x, BiomeWorld.h_at(p.x, p.y) - 0.05, p.y)))
