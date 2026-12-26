class_name Places
## مزرعة النخيل، أشجار موزعة، ممرات ترابية، والممر المؤدي إلى الكهف.

static func _list() -> Dictionary:
	var d := {}
	var f := FileAccess.open("res://data/approved_assets.json", FileAccess.READ)
	if f != null:
		for a: Dictionary in JSON.parse_string(f.get_as_text()):
			d[str(a["id"])] = a
	return d

# [أجزاء، صندوق الإحاطة] أو فارغ إن لم يُستورد
static func _load(all: Dictionary, id: String) -> Array:
	if not all.has(id):
		return []
	var sk: bool = all[id]["source"] == "sketchfab"
	var path := "res://assets/lib/sk_%s/scene.gltf" % id if sk else "res://assets/lib/ph_%s/%s.gltf" % [id, id]
	if not ResourceLoader.exists(path):
		return []
	var parts := Settlement._parts(load(path) as PackedScene)
	if parts.is_empty():
		return []
	var bb := AABB()
	for i in parts.size():
		var box: AABB = (parts[i][2] as Transform3D) * (parts[i][0] as Mesh).get_aabb()
		bb = box if i == 0 else bb.merge(box)
	return [parts, bb]

# يضع نموذجًا بأكبر بُعد = size وقاعدته على الأرض
static func _put(host: Node3D, m: Array, pos: Vector2, size: float, yaw: float, solid: bool) -> void:
	if m.is_empty():
		return
	var bb: AABB = m[1]
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size / maxf(bb.get_longest_axis_size(), 0.001))
	var mid := Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
	var root := Transform3D(basis, Vector3(pos.x, BiomeWorld.h_at(pos.x, pos.y) - 0.1, pos.y) - basis * mid)
	if solid:
		Settlement._add(host, m[0], root, size > 6.0)
	else:
		for pt in m[0]:
			var mi := MeshInstance3D.new()
			mi.mesh = pt[0]
			mi.transform = root * (pt[2] as Transform3D)
			if pt[1] != null:
				mi.material_override = pt[1]
			mi.visibility_range_end = 260.0
			host.add_child(mi)

static func _path(host: Node3D, pts: Array, width: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in pts.size() - 1:
		var a: Vector2 = pts[s]
		var b: Vector2 = pts[s + 1]
		var side := (b - a).normalized().orthogonal() * width * 0.5
		var n := int(a.distance_to(b) / 1.5) + 1
		for i in n:
			var p := a.lerp(b, float(i) / n)
			var q := a.lerp(b, float(i + 1) / n)
			for v: Vector2 in [p - side, q - side, p + side, p + side, q - side, q + side]:
				st.set_uv(v * 0.25)
				st.add_vertex(Vector3(v.x, BiomeWorld.h_at(v.x, v.y) + 0.12, v.y))
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_texture = BiomeWorld._role_tex("mud", "mud")
	m.albedo_color = Color(0.82, 0.82, 0.76)
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	host.add_child(mi)

# أنسب بقعة مستوية يابسة قرب النقطة المطلوبة
static func _flat(want: Vector2, reach := 4, avoid: Array = []) -> Vector2:
	var best := want
	var score := 1e9
	for i in range(-reach, reach + 1):
		for j in range(-reach, reach + 1):
			var p := want + Vector2(i, j) * 10.0
			var s := Vector2(i, j).length() * 0.01
			if avoid.any(func(a: Array) -> bool: return p.distance_to(a[0]) < a[1]):
				continue
			for o: Vector2 in [Vector2.ZERO, Vector2(18, 0), Vector2(-18, 0), Vector2(0, 18), Vector2(0, -18)]:
				var q := p + o
				s += BiomeWorld.slope_at(q.x, q.y) + (10.0 if BiomeWorld.h_at(q.x, q.y) < BiomeWorld.WL + 1.0 else 0.0)
			if s < score:
				score = s
				best = p
	return best

static func build(host: Node3D, c: Vector2) -> Dictionary:
	var all := _list()
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var town := c + Vector2(110, 115)
	var farm := _flat(town + Vector2(-20, 105), 10, [[town, 90.0]])
	var cave := _flat(farm + Vector2(-95, 45), 5, [[town, 90.0], [farm, 60.0]])
	var avoid: Array = [[town, 80.0], [farm, 48.0], [cave, 40.0]]
	var kit := Towns.kit()
	var batch := {}
	var sites: Array = []
	for e in [[Vector2(-190, -70), 8, 4, true, 75.0], [Vector2(250, -80), 4, 2, false, 40.0], [Vector2(-50, -240), 4, 2, false, 40.0], [Vector2(-230, 180), 4, 2, false, 40.0]]:
		var at := _flat(c + e[0], 8, avoid)
		Towns.settlement(batch, at, e[1], e[2], e[3], rng)
		avoid.append([at, e[4]])
		sites.append(at)
		for r in int(e[2]):
			var z: float = at.y - e[2] * 13.0 + 13.0 + r * 26.0
			_path(host, [Vector2(at.x - e[1] * 6.0, z), Vector2(at.x + e[1] * 6.0, z)], 4.5)
		_path(host, [town, town.lerp(at, 0.5) + Vector2(12, -9), at], 3.0)
	var stats := {"palms": 0, "trees": 0, "farm": [farm.x, farm.y], "cave": [cave.x, cave.y]}

	# المزرعة: منزل كبير، صفوف نخيل، بئر، سياج
	Towns.put(batch, "BigHouse", farm, 0.0)
	Towns.put(batch, "Well", farm + Vector2(13, 11), 0.0)
	for n in ["Cart", "Hay", "Hay", "Jar", "Jar", "Crate", "Barrel", "Bench"]:
		Towns.put(batch, n, farm + Vector2(rng.randf_range(-13, 13), rng.randf_range(8, 14)), rng.randf() * TAU)
	var palms: Array = []
	for id in ["d05c8ffb6ec64a7184c4b673e21f7224", "e8c0ea53410947b0b7f20d33702f4098", "4e7b4ac7b9e04b5fb2370abe683e8223", "18be79cb272f42aab63d2f816efcbf00"]:
		var m := _load(all, id)
		if not m.is_empty():
			palms.append(m)
	for i in range(-3, 4):
		for j in range(-3, 4):
			if palms.is_empty() or (absi(i) < 2 and absi(j) < 2):
				continue
			var p := farm + Vector2(i, j) * 8.5 + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			_put(host, palms[rng.randi() % palms.size()], p, rng.randf_range(6.5, 9.5), rng.randf() * TAU, false)
			stats["palms"] += 1
	for k in range(-6, 7):
		for side: float in [-30.0, 30.0]:
			Towns.put(batch, "Fence", farm + Vector2(k * 4.6, side), 0.0)
			if absi(k) > 1:
				Towns.put(batch, "Fence", farm + Vector2(side, k * 4.6), PI * 0.5)

	# أشجار وشجيرات متنوعة في تجمعات
	var kinds: Array = []
	for e in [["a3c43e1c505b47b4a10cf3a6f80bf7d4", 6.0], ["6fbd1594b62b4f94951dcca9e74a7347", 6.0], ["95db2aee35304a8dbfc08c47b33ace0c", 5.0], ["62618c3260b142cfb7ef499d75a8d21a", 1.6], ["acc6c43913864ace8d5942d65417ab35", 2.4], ["7a0f2bf2982c4ff8bacc67856fdbfae2", 1.3], ["9cd6cf1553844d4999530f8916991cef", 1.1]]:
		var m := _load(all, e[0])
		if not m.is_empty():
			kinds.append([m, e[1]])
	for _g in 22:
		var g := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40.0, 260.0)
		for _i in 6:
			var p := g + Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12))
			if kinds.is_empty() or p.distance_to(town) < 70.0 or p.distance_to(farm) < 45.0 or p.distance_to(cave) < 40.0 or BiomeWorld.h_at(p.x, p.y) < BiomeWorld.WL + 0.8 or BiomeWorld.slope_at(p.x, p.y) > 0.35:
				continue
			var k: Array = kinds[rng.randi() % kinds.size()]
			_put(host, k[0], p, float(k[1]) * rng.randf_range(0.8, 1.3), rng.randf() * TAU, false)
			stats["trees"] += 1

	# الممرات: البلدة ← المزرعة ← ممر متعرج إلى الكهف
	_path(host, [town + Vector2(0, 58), town + Vector2(-8, 80), farm + Vector2(0, -32), farm + Vector2(0, -12)], 3.2)
	var mouth := cave + Vector2(24, 0)
	var way: Array = [farm + Vector2(-30, 0), farm.lerp(mouth, 0.35) + Vector2(0, -14), farm.lerp(mouth, 0.7) + Vector2(0, 11), mouth]
	_path(host, way, 2.0)
	for i in range(1, 4):
		var p: Vector2 = way[i]
		_lantern(host, Vector3(p.x + 1.6, BiomeWorld.h_at(p.x + 1.6, p.y), p.y), Color(1.0, 0.66, 0.3), 9.0)
	_cave(host, all, cave, rng)
	stats["forest"] = Towns.forests(batch, c, avoid, rng)
	Towns.scrub(batch, c, rng)
	for i in 3:
		Towns.put(batch, "Tent", farm + Vector2(-42, -12 + i * 12), PI * 0.5)
	Towns.put(batch, "Majlis", farm + Vector2(-17, 13), 0.0)
	Towns.put(batch, "Garden", farm + Vector2(19, -17), 0.0)
	Towns.put(batch, "Goods", farm + Vector2(-5, 8), 0.0)
	Towns.put(batch, "Goods", farm + Vector2(5, 8), 0.0)
	_mist(host, c, rng)
	stats["kit"] = Towns.flush(host, kit, batch)
	stats["sites"] = sites.map(func(v: Vector2) -> Array: return [v.x, v.y])
	return stats

# ضباب خفيف يطفو بين الأشجار
static func _mist(host: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.22))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	m.albedo_color = Color(0.85, 0.86, 0.82)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 6.0
	m.distance_fade_max_distance = 25.0
	var q := QuadMesh.new()
	q.size = Vector2(22, 7)
	q.material = m
	for i in 90:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60.0, 380.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.position = Vector3(p.x, BiomeWorld.h_at(p.x, p.y) + 2.0, p.y)
		mi.visibility_range_end = 200.0
		host.add_child(mi)

static func _glow(col: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = e
	return m

static func _lantern(host: Node3D, at: Vector3, col: Color, rng_m: float) -> void:
	for d in [[Vector3(0.09, 1.3, 0.09), 0.65, false], [Vector3(0.24, 0.3, 0.24), 1.45, true]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = d[0]
		b.material = _glow(col, 3.0) if d[2] else null
		mi.mesh = b
		mi.position = at + Vector3(0, d[1], 0)
		host.add_child(mi)
	var l := OmniLight3D.new()
	l.position = at + Vector3(0, 1.7, 0)
	l.light_color = col
	l.omni_range = rng_m
	l.light_energy = 1.6
	host.add_child(l)

# كهف صخري: قوس ممتد على محور x مدخله شرقًا، وخلفيته مغلقة
static func _cave(host: Node3D, all: Dictionary, c: Vector2, rng: RandomNumberGenerator) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in 21:
		var x := c.x - 18.0 + i * 2.0
		var y := BiomeWorld.h_at(x, c.y) - 0.6
		var ring: Array = []
		for j in 17:
			var a := PI * j / 16.0
			var grow := 1.0 + 0.55 * sin(PI * clampf(i / 20.0, 0.0, 1.0)) # القاعة أوسع في الوسط
			var bump := 1.0 + 0.35 * noise.get_noise_3d(x, a * 9.0, c.y)
			ring.append(Vector3(x, y + sin(a) * 4.6 * grow * bump, c.y + cos(a) * 4.8 * grow * bump))
		# جدار يهبط حتى الأرض من الجانبين فلا تبقى فجوة
		for j: int in [0, 16]:
			var q: Vector3 = ring[j]
			ring[j] = Vector3(q.x, minf(q.y, BiomeWorld.h_at(q.x, q.z) - 2.5), q.z)
		ring.insert(1, Vector3(ring[0].x, y, ring[0].z))
		ring.insert(17, Vector3(ring[17].x, y, ring[17].z))
		rings.append(ring)
	for i in 20:
		for j in 18:
			for v: Vector3 in [rings[i][j], rings[i + 1][j], rings[i][j + 1], rings[i][j + 1], rings[i + 1][j], rings[i + 1][j + 1]]:
				st.add_vertex(v)
	var back := Vector3(c.x - 18.5, BiomeWorld.h_at(c.x - 18.0, c.y), c.y)
	for j in 18:
		for v: Vector3 in [back, rings[0][j], rings[0][j + 1]]:
			st.add_vertex(v)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_texture = BiomeWorld._role_tex("rock_a", "rock")
	m.albedo_color = Color(0.62, 0.52, 0.42)
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.22
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	host.add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.set_meta("climb", true)
	var cs := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)
	# داخل الكهف: بلورات مضيئة، كنوز، صناديق، مصابيح
	for i in 34:
		var p := Vector2(c.x - rng.randf_range(-8.0, 17.0), c.y + rng.randf_range(3.0, 5.0) * (1.0 if i % 2 == 0 else -1.0))
		var cr := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.0
		pm.bottom_radius = rng.randf_range(0.1, 0.24)
		pm.height = rng.randf_range(0.5, 1.5)
		pm.radial_segments = 6
		pm.material = _glow([Color(0.1, 0.55, 0.75), Color(0.4, 0.2, 0.8), Color(0.8, 0.5, 0.1)][i % 3], 0.8)
		cr.mesh = pm
		cr.position = Vector3(p.x, BiomeWorld.h_at(p.x, p.y) + pm.height * 0.3, p.y)
		cr.rotation = Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5))
		host.add_child(cr)
	for i in 3:
		var p := c + Vector2(8.0 - i * 10.0, -2.6 if i % 2 == 0 else 2.6)
		_lantern(host, Vector3(p.x, BiomeWorld.h_at(p.x, p.y), p.y), Color(1.0, 0.62, 0.28), 11.0)
	var picks: Array = []
	for id: String in all:
		var t := str(all[id]["title"])
		if t.contains("Chest") or t.contains("Crate") or t.contains("Barrel") or t.contains("Jug"):
			picks.append([_load(all, id), 0.9 if t.contains("Jug") else 1.3])
	for i in mini(picks.size() * 2, 12):
		var e: Array = picks[i % picks.size()]
		var p := c + Vector2(-13.0 + rng.randf_range(-2.5, 4.0), rng.randf_range(-3.5, 3.5))
		_put(host, e[0], p, e[1], rng.randf() * TAU, true)
