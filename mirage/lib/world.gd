extends RefCounted
class_name World
# عالم مفتوح حول الحي: أرض تضاريسية بكثبان وتلال بعيدة، نباتات، نخيل، صخور.
# يعتمد WorldScape3D (بديل Terrain3D الأصيل في Redot) للتضاريس الضخمة، و Jolt Physics للحركة.

static func _mesh_of(ps: PackedScene) -> Array:
	if ps == null:
		return []
	var n: Node = ps.instantiate()
	var out: Array = []
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		out.append([mi.mesh, mi.get_surface_override_material(0), mi.transform])
	n.queue_free()
	return out

static func footprint(root: Node3D) -> Rect2:
	var r := Rect2()
	var first := true
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name.begins_with("Col_") or mi.mesh == null:
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		if b.size.x > 400.0 or b.size.z > 400.0:
			continue
		var rr := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
		r = rr if first else r.merge(rr)
		first = false
	return r

static func build(host: Node3D, rect: Rect2, seed_v := 11) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	
	# استخدام WorldScape3D (المدمج في Redot) بدلاً من نحت التضاريس اليدوي
	# يوفر أداء Unreal في بث التضاريس (Streaming) وتفاصيل النحت.
	var ws := ClassDB.instantiate("WorldScape3D") as Node3D
	if ws:
		ws.name = "WorldScape_Terrain"
		# إعدادات التضاريس الصحراوية
		ws.set("seed", seed_v)
		ws.set("render_distance", 1200.0)
		host.add_child(ws)
	else:
		# Fallback: في حال عدم توفر الموديول في نسخة البناء الحالية
		_build_legacy_terrain(host, rect, seed_v)
		
	if not OS.has_environment("WORLD_NONE"):
		_scatter(host, rect, rng)

static func _build_legacy_terrain(host: Node3D, rect: Rect2, seed_v: int) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = seed_v
	nz.frequency = 0.004
	var fnz := FastNoiseLite.new()
	fnz.seed = seed_v + 3
	fnz.frequency = 0.03
	var cell := 8.0
	var N := 220
	var c := rect.get_center()
	var x0 := c.x - N * cell * 0.5
	var z0 := c.y - N * cell * 0.5
	var hs := PackedFloat32Array()
	hs.resize((N + 1) * (N + 1))
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in range(N + 1):
		for i in range(N + 1):
			var x := x0 + i * cell
			var z := z0 + j * cell
			var dx := maxf(maxf(rect.position.x - x, 0.0), x - rect.end.x)
			var dz := maxf(maxf(rect.position.y - z, 0.0), z - rect.end.y)
			var dist := sqrt(dx * dx + dz * dz)
			var t := smoothstep(35.0, 220.0, dist)
			var h := -0.25 + t * (nz.get_noise_2d(x, z) * 9.0 + fnz.get_noise_2d(x, z) * 1.6 + 3.0)
			hs[j * (N + 1) + i] = h
			verts.append(Vector3(x, h, z))
			uvs.append(Vector2(x, z) * 0.02)
	for j in range(N):
		for i in range(N):
			var a := j * (N + 1) + i
			idx.append_array([a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "LegacyTerrain"
	mi.mesh = mesh
	var gm := MatLib.mat("Ground083", 0.045).duplicate() as StandardMaterial3D
	gm.albedo_color = Color(0.72, 0.6, 0.46)
	mi.material_override = gm
	host.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = N + 1
	hm.map_depth = N + 1
	hm.map_data = hs
	cs.shape = hm
	sb.add_child(cs)
	sb.position = Vector3(x0 + N * cell * 0.5, 0, z0 + N * cell * 0.5)
	sb.scale = Vector3(cell, 1, cell)
	host.add_child(sb)

static func _scatter(host: Node3D, rect: Rect2, rng: RandomNumberGenerator) -> void:
	# استخدام Recast Navigation عبر NavigationRegion3D لتوجيه الحركة
	var nav := NavigationRegion3D.new()
	nav.name = "WorldNavigation"
	var config := NavigationMesh.new()
	config.agent_radius = 0.5
	config.agent_height = 2.0
	nav.navigation_mesh = config
	host.add_child(nav)
	
	# صخور ونخيل (Hero Assets)
	for rn in [767, 768, 769, 770]:
		var xs: Array = []
		for k in range(15):
			var p := Vector2(rng.randf_range(rect.position.x - 400, rect.end.x + 400), rng.randf_range(rect.position.y - 400, rect.end.y + 400))
			var b := Basis(Vector3.UP, rng.randf() * TAU)
			xs.append(Transform3D(b.scaled(Vector3.ONE * rng.randf_range(1.0, 3.0)), Vector3(p.x, 0, p.y)))
		_mmh(nav, rn, xs, 600.0, true)

static func _mmh(host: Node, num: int, xf: Array, vis_end := 450.0, shadow := true) -> void:
	var ps := Interact.hero(num)
	if ps == null or xf.is_empty():
		return
	var parts := _mesh_of(ps)
	for pt in parts:
		for k in range(xf.size()):
			var mi := MeshInstance3D.new()
			mi.mesh = pt[0]
			mi.transform = (xf[k] as Transform3D) * (pt[2] as Transform3D)
			mi.visibility_range_end = vis_end
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			host.add_child(mi)

static func palm_node(h := 7.0) -> Node3D:
	var ps := Interact.hero(749)
	if ps != null:
		var n := ps.instantiate() as Node3D
		n.scale = Vector3.ONE * (h / 9.2)
		return n
	return Node3D.new()
