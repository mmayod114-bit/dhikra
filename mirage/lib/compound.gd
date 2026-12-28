class_name Compound
extends Node3D
## كتل الحيّ المتراكبة (tools/bake_compound.py) بخامات Poly Haven، في أماكن مكشوفة ومستوية.

const MATS := {"plaster": ["damaged_plaster", 0.35], "ochre": ["sandstone_cracks", 0.35], "stone": ["sandstone_blocks_05", 0.4],
	"wood": ["fine_grained_wood", 0.8], "cloth": ["Fabric079", 0.6], "tile": ["roof_tiles", 0.8]}
const COUNT := 4
const HALF := 11.0

var centre := Vector2.ZERO
var spots: Array[Vector3] = []

func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var path := "res://assets/props/compound.glb"
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1812
	for i in 400:
		if spots.size() >= COUNT:
			break
		var p := centre + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(45.0, 170.0)
		if not _fits(p) or spots.any(func(s: Vector3) -> bool: return Vector2(s.x, s.z).distance_to(p) < 30.0):
			continue
		var b: Node3D = scene.instantiate()
		add_child(b)
		b.global_position = Vector3(p.x, BiomeWorld.h_at(p.x, p.y) - 0.05, p.y)
		b.rotation.y = rng.randi() % 4 * PI / 2.0
		_dress(b)
		spots.append(b.global_position)
	print("COMPOUND ", spots.size())

func _dress(b: Node) -> void:
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and MATS.has(m.resource_name):
				var r: Array = MATS[m.resource_name]
				var tinted := MatLib.mat(r[0], r[1]).duplicate() as StandardMaterial3D
				if m.resource_name in ["plaster", "ochre", "stone"]: # يبيضّ تحت الشمس
					tinted.albedo_color = Color(0.78, 0.66, 0.52) if m.resource_name != "ochre" else Color(0.74, 0.55, 0.38)
				mi.set_surface_override_material(i, tinted)

# أرض مستوية فوق الماء ولا بناء فوقها
func _fits(p: Vector2) -> bool:
	var space := get_world_3d().direct_space_state
	var h0 := BiomeWorld.h_at(p.x, p.y)
	if h0 < BiomeWorld.WL + 0.4:
		return false
	for ix in range(-2, 3):
		for iz in range(-2, 3):
			var q := p + Vector2(ix, iz) * HALF * 0.5
			var h := BiomeWorld.h_at(q.x, q.y)
			if absf(h - h0) > 0.5:
				return false
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, h + 60.0, q.y), Vector3(q.x, h - 3.0, q.y)))
			if not hit.is_empty() and (hit["position"] as Vector3).y > h + 0.5:
				return false
	return true
