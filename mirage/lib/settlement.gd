class_name Settlement
## قرية وسوق وأطلال من الأصول المعتمدة فقط (data/approved_assets.json).

# أكبر بُعد بالأمتار لنماذج Sketchfab (مقاساتها غير موحدة)؛ نماذج Poly Haven بمقياسها الحقيقي.
const SIZE := {"houses": 10.0, "market": 3.2, "interior": 1.6, "ruins": 8.0, "caves": 14.0, "nature": 4.0}
const RING := {"market": [3.0, 14.0], "interior": [6.0, 16.0], "houses": [20.0, 46.0], "ruins": [62.0, 90.0], "caves": [96.0, 130.0], "nature": [50.0, 70.0]}

static func build(host: Node3D, center: Vector2) -> Dictionary:
	var stats := {"placed": 0, "missing": 0}
	var f := FileAccess.open("res://data/approved_assets.json", FileAccess.READ)
	if f == null:
		return stats
	var list: Variant = JSON.parse_string(f.get_as_text())
	if not list is Array:
		return stats
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var taken: Array = [] # [Vector2, radius]
	var slot := {"houses": 0, "market": 0}
	_street(host, center)
	for k in range(-5, 6): # الشارع محجوز
		taken.append([center + Vector2(0, k * 9.0), 3.0])
	for a: Dictionary in list:
		var id := str(a["id"])
		var cat := str(a["category"])
		if cat == "farm" or cat == "scatter":
			continue
		var sk: bool = a["source"] == "sketchfab"
		var path := "res://assets/lib/sk_%s/scene.gltf" % id if sk else "res://assets/lib/ph_%s/%s.gltf" % [id, id]
		if not ResourceLoader.exists(path):
			stats["missing"] += 1
			continue
		var parts := _parts(load(path) as PackedScene)
		if parts.is_empty():
			stats["missing"] += 1
			continue
		var bb := AABB()
		for i in parts.size():
			var box: AABB = (parts[i][2] as Transform3D) * (parts[i][0] as Mesh).get_aabb()
			bb = box if i == 0 else bb.merge(box)
		var sc := 1.0
		if sk:
			sc = float(SIZE.get(cat, 3.0)) / maxf(bb.get_longest_axis_size(), 0.001)
		var rad := maxf(bb.size.x, bb.size.z) * sc * 0.5
		var spot: Variant = null
		var lined := slot.has(cat) and not (cat == "houses" and rad < 2.0)
		if lined:
			var i: int = slot[cat]
			var side := -1.0 if i % 2 == 0 else 1.0
			var off := (6.0 + rad) if cat == "houses" else 4.6
			var step := 17.0 if cat == "houses" else 5.5
			var along := ((i / 2 + 1) / 2) * step * (1.0 if (i / 2) % 2 == 1 else -1.0)
			var q := center + Vector2(side * off, along)
			if absf(along) < 60.0 and BiomeWorld.h_at(q.x, q.y) > BiomeWorld.WL + 0.6:
				spot = q
				slot[cat] = i + 1
		if spot == null:
			lined = false
			spot = _spot(rng, center, RING.get(cat, [20.0, 60.0]), rad, taken)
		if spot == null:
			continue
		var p: Vector2 = spot
		taken.append([p, rad])
		var y := BiomeWorld.h_at(p.x, p.y)
		var face := atan2(center.x - p.x, center.y - p.y) # نحو ساحة السوق
		if lined:
			face = PI * 0.5 if p.x < center.x else -PI * 0.5 # الواجهة نحو الشارع
		var basis := Basis(Vector3.UP, face).scaled(Vector3.ONE * sc)
		var mid := Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
		var root := Transform3D(basis, Vector3(p.x, y - 0.05, p.y) - basis * mid)
		if cat == "houses" and City.fit(Vector3(p.x, y - 0.05, p.y), face, rad * 2.0, 2 + int(stats["placed"]) % 3):
			stats["placed"] += 1
			continue
		_add(host, parts, root, cat == "houses" or cat == "ruins" or cat == "caves")
		stats["placed"] += 1
	return stats

static func _street(host: Node3D, c: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 100:
		for j in 4:
			var q: Array = []
			for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var x := c.x - 3.6 + (j + d.x) * 1.8
				var z := c.y - 60.0 + (i + d.y) * 1.2
				q.append(Vector3(x, BiomeWorld.h_at(x, z) + 0.09, z))
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.set_uv(Vector2((q[k] as Vector3).x, (q[k] as Vector3).z) * 0.3)
				st.add_vertex(q[k])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_texture = BiomeWorld._role_tex("gravel", "gravel")
	m.albedo_color = Color(0.72, 0.68, 0.62)
	m.roughness = 0.95
	for fn in (DirAccess.get_files_at("res://assets/tex_street") if DirAccess.dir_exists_absolute("res://assets/tex_street") else PackedStringArray()):
		var path := "res://assets/tex_street/" + fn.trim_suffix(".import")
		if "_Color" in path and ResourceLoader.exists(path):
			m.albedo_texture = load(path)
			m.albedo_color = Color(0.55, 0.62, 0.56) # يعادل وردية الحجر
		elif "_NormalGL" in path and ResourceLoader.exists(path):
			m.normal_enabled = true
			m.normal_texture = load(path)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	host.add_child(mi)

# كل الشبكات بتحويلها التراكمي (نماذج Sketchfab متعددة العقد)
static func _parts(ps: PackedScene) -> Array:
	var out: Array = []
	if ps == null:
		return out
	var n: Node = ps.instantiate()
	var stack: Array = [[n, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var e: Array = stack.pop_back()
		var node: Node = e[0]
		var xf: Transform3D = e[1]
		if node is Node3D:
			xf = xf * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			out.append([(node as MeshInstance3D).mesh, (node as MeshInstance3D).get_surface_override_material(0), xf])
		for c in node.get_children():
			stack.append([c, xf])
	n.free()
	return out

static func _spot(rng: RandomNumberGenerator, c: Vector2, ring: Array, rad: float, taken: Array) -> Variant:
	for _t in 60:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(ring[0], ring[1])
		if BiomeWorld.h_at(p.x, p.y) < BiomeWorld.WL + 0.6 or BiomeWorld.slope_at(p.x, p.y) > 0.3:
			continue
		if taken.all(func(t: Array) -> bool: return p.distance_to(t[0]) > rad + float(t[1]) + 0.8):
			return p
	return null

static func _add(host: Node3D, parts: Array, root: Transform3D, exact: bool) -> void:
	for pt in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = pt[0]
		mi.transform = root * (pt[2] as Transform3D)
		if pt[1] != null:
			mi.material_override = pt[1]
		mi.visibility_range_end = 450.0
		host.add_child(mi)
		# تصادم مطابق للمباني (يمكن دخولها) ومبسّط للأغراض الصغيرة
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		if exact:
			cs.shape = (pt[0] as Mesh).create_trimesh_shape()
			body.set_meta("climb", true)
		else:
			cs.shape = (pt[0] as Mesh).create_convex_shape(true, true)
		body.add_child(cs)
		mi.add_child(body)
