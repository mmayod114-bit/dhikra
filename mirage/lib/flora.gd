class_name Flora
extends Node3D
## نباتات مراجَعة من الموارد الجديدة (assets/flora): نخيل وتين شوكي وسرخس وشجيرات، على دفعات MultiMesh.

var centre := Vector2.ZERO

# [مركز المنطقة، نصف القطر، {النموذج: العدد}]
const AREAS := [
	[Vector2(150, -150), 75.0, {"fig_a": 40, "fig_b": 40, "datepalm_a": 14, "fanpalm_a": 8}],
	[Vector2(-170, -150), 80.0, {"datepalm_a": 50, "datepalm_b": 50, "fern": 90, "shrub": 60}],
	[Vector2(30, 260), 75.0, {"fig_a": 35, "shrub": 40, "fanpalm_b": 10}],
	[Vector2(420, 60), 180.0, {"tree": 70, "fern": 160, "shrub": 120}],
	[Vector2(-190, -70), 110.0, {"datepalm_a": 60, "datepalm_b": 60, "fanpalm_a": 16, "fanpalm_b": 12, "fig_b": 30}],
]

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var parts := {}
	for a in AREAS:
		for id: String in a[2]:
			var path := "res://assets/flora/%s.glb" % id
			if not ResourceLoader.exists(path):
				continue
			if not parts.has(id):
				parts[id] = BiomeWorld._mesh_of(load(path) as PackedScene)
				for pt in parts[id]:
					Wind.apply(pt[0], 0.025 if id.begins_with("datepalm") or id.begins_with("fanpalm") or id == "tree" else 0.05)
			var xfs: Array = []
			for i in int(a[2][id]):
				var p: Vector2 = centre + a[0] + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(a[1])
				var y := BiomeWorld.h_at(p.x, p.y)
				# لا نزرع في الماء ولا على الجرف ولا داخل ساحة المقر
				var inside := (p - centre - (a[0] as Vector2))
				if y < BiomeWorld.WL + 0.3 or BiomeWorld.slope_at(p.x, p.y) > 0.7 or (maxf(absf(inside.x), absf(inside.y)) < 26.0):
					continue
				var s := rng.randf_range(0.75, 1.3)
				xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, y - 0.08, p.y)))
			var small := id in ["fern", "shrub", "fig_a", "fig_b"]
			BiomeWorld._mm_parts(self, parts[id], xfs, 90.0 if small else 260.0, not small)
