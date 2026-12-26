class_name Karst
extends RefCounted
## وادٍ على الطراز الصيني: أعمدة صخرية شاهقة (نماذج Poly Haven) وبيوت وجسر وسحب ضباب.

const AT := Vector2(-440, 110) # من مركز العالم

static func build(host: Node3D, c: Vector2) -> int:
	var g := c + AT
	var rng := RandomNumberGenerator.new()
	rng.seed = 57
	var kit: Dictionary = Towns.kit()
	var batch := {}
	var pillars := 0
	for nm in ["coastal_cliff_01", "namaqualand_cliff_02", "coastal_cliff_02"]:
		var parts := BiomeWorld._ph(nm)
		if parts.is_empty():
			continue
		var span := maxf(BiomeWorld._span(parts), 0.1)
		var xfs := []
		for i in 9:
			var p := g + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(55.0, 170.0)
			var wide := rng.randf_range(16.0, 34.0) / span
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(wide, wide * rng.randf_range(2.6, 4.5), wide))
			xfs.append(Transform3D(b, Vector3(p.x, BiomeWorld.h_at(p.x, p.y) - 4.0, p.y)))
			pillars += 1
		BiomeWorld._mm_parts(host, parts, xfs, 900.0, true)
	var taken: Array = []
	for t in 500:
		if taken.size() >= 16:
			break
		var p := g + Vector2(rng.randf_range(-55, 55), rng.randf_range(-55, 55))
		if BiomeWorld.slope_at(p.x, p.y) > 0.2 or BiomeWorld.h_at(p.x, p.y) < BiomeWorld.WL + 0.7 or taken.any(func(o): return o.distance_to(p) < 14.0):
			continue
		taken.append(p)
		var house := "CnHouse%d" % (taken.size() % 2)
		if kit.has(house):
			Towns.put(batch, house, p, snappedf(rng.randf() * TAU, PI * 0.5))
	for i in 260:
		var p := g + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 190.0)
		if BiomeWorld.h_at(p.x, p.y) > BiomeWorld.WL + 0.7 and BiomeWorld.slope_at(p.x, p.y) < 0.4 and not taken.any(func(o): return o.distance_to(p) < 8.0):
			Towns.put(batch, "Tree%d" % (2 if i % 3 else 0), p, rng.randf() * TAU, rng.randf_range(0.8, 1.6), -0.1)
	if kit.has("CnBridge"):
		Towns.put(batch, "CnBridge", g + Vector2(0, 75), 0.0)
	Towns.flush(host, kit, batch)
	_mist(host, g, c, rng)
	return pillars

## سحب ضباب منخفضة داخل الوادي وعلى الحدود بين المناطق
static func _mist(host: Node3D, g: Vector2, c: Vector2, rng: RandomNumberGenerator) -> void:
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.3))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tx
	m.albedo_color = Color(0.82, 0.86, 0.9)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 8.0
	m.distance_fade_max_distance = 45.0
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var xfs := []
	for i in 110:
		var p: Vector2
		if i < 70:
			p = g + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30.0, 200.0)
		else: # حزام ضباب بين المرتفعات ووسط الخريطة
			p = c + Highlands.AT * 0.45 + Vector2(rng.randf_range(-25, 25), rng.randf_range(-170, 170))
		var s := rng.randf_range(26.0, 55.0)
		xfs.append(Transform3D(Basis().scaled(Vector3(s, s * 0.28, s)), Vector3(p.x, BiomeWorld.h_at(p.x, p.y) + rng.randf_range(2.0, 16.0), p.y)))
	Highlands._multi(host, q, m, xfs, false, 700.0)
