extends RefCounted
class_name World
# عالم مفتوح حول الحي: أرض تضاريسية بكثبان وتلال بعيدة (تخفي الأفق)، نباتات، نخيل، صخور. كلها بذور ثابتة.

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

static func _h(nz: FastNoiseLite, fnz: FastNoiseLite, x: float, z: float, rect: Rect2) -> float:
	var dx := maxf(maxf(rect.position.x - x, 0.0), x - rect.end.x)
	var dz := maxf(maxf(rect.position.y - z, 0.0), z - rect.end.y)
	var dist := sqrt(dx * dx + dz * dz)
	var t := smoothstep(35.0, 220.0, dist)
	var base := nz.get_noise_2d(x, z) * 9.0 + fnz.get_noise_2d(x, z) * 1.6
	var ring := smoothstep(260.0, 620.0, dist) * (30.0 + 25.0 * absf(nz.get_noise_2d(z * 0.4, x * 0.4)))
	return -0.25 + t * (base + 3.0) + ring - t * 3.0 * 0.0

static func build(host: Node3D, rect: Rect2, seed_v := 11) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var nz := FastNoiseLite.new()
	nz.seed = seed_v
	nz.frequency = 0.004
	nz.fractal_octaves = 3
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
			var h := _h(nz, fnz, x, z, rect)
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
	mi.name = "WorldTerrain"
	mi.mesh = mesh
	var gm := MatLib.mat("Ground083", 0.045).duplicate() as StandardMaterial3D
	gm.albedo_color = Color(0.72, 0.6, 0.46)
	mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	if not OS.has_environment("WORLD_NONE"):
		_scatter(host, rect, nz, fnz, rng)

static func _spot(rng: RandomNumberGenerator, rect: Rect2, near: float, far: float) -> Vector2:
	for _t in range(30):
		var p := Vector2(rng.randf_range(rect.position.x - far, rect.end.x + far), rng.randf_range(rect.position.y - far, rect.end.y + far))
		var dx := maxf(maxf(rect.position.x - p.x, 0.0), p.x - rect.end.x)
		var dz := maxf(maxf(rect.position.y - p.y, 0.0), p.y - rect.end.y)
		var d := sqrt(dx * dx + dz * dz)
		if d > near and d < far:
			return p
	return Vector2(rect.position.x - near - 5.0, rect.position.y)

static func _mm(host: Node3D, model: String, xf: Array, vis_end := 300.0, shadow := false) -> void:
	if xf.is_empty():
		return
	if OS.has_environment("WORLD_LITE") and not (model in OS.get_environment("WORLD_LITE").split(",")):
		return
	var parts := _mesh_of(MatLib.model(model))
	if parts.is_empty():
		push_warning("World: نموذج غائب " + model)
		return
	for pt in parts:
		for k in range(xf.size()):
			var mi := MeshInstance3D.new()
			mi.mesh = pt[0]
			mi.transform = (xf[k] as Transform3D) * (pt[2] as Transform3D)
			mi.visibility_range_end = vis_end
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			host.add_child(mi)

static func _xf(nz: FastNoiseLite, fnz: FastNoiseLite, rect: Rect2, p: Vector2, sc: float, rng: RandomNumberGenerator, tilt := 0.0) -> Transform3D:
	var y := _h(nz, fnz, p.x, p.y, rect)
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-tilt, tilt))
	return Transform3D(b.scaled(Vector3.ONE * sc), Vector3(p.x, y, p.y))

static func _mmh(host: Node3D, num: int, xf: Array, vis_end := 320.0, shadow := false) -> void:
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

static func _scatter(host: Node3D, rect: Rect2, nz: FastNoiseLite, fnz: FastNoiseLite, rng: RandomNumberGenerator) -> void:
	# صخور: حزم hero (assetsiii) صغيرة قرب الحي وكبيرة تؤطّر الوادي
	for rn in [767, 768, 769, 770]:
		var xs: Array = []
		for k in range(10):
			xs.append(_xf(nz, fnz, rect, _spot(rng, rect, 14.0, 300.0), rng.randf_range(0.8, 2.0), rng, 0.1))
		for k in range(5):
			xs.append(_xf(nz, fnz, rect, _spot(rng, rect, 140.0, 520.0), rng.randf_range(4.0, 9.0), rng, 0.1))
		_mmh(host, rn, xs, 600.0, true)
	# نباتات صحراوية
	for cn in [761, 762, 765, 765]:
		var xp: Array = []
		for k in range(16):
			xp.append(_xf(nz, fnz, rect, _spot(rng, rect, 8.0, 320.0), rng.randf_range(1.0, 1.8), rng))
		_mmh(host, cn, xp, 260.0)
	# واحات: نخيل وزيتون وتين وعشب وقصب
	var oases: Array = []
	for k in range(7):
		oases.append(_spot(rng, rect, 25.0, 230.0))
	for tn in [749, 750, 751, 752, 753, 754, 755, 756, 757, 758, 759, 760]:
		var xt: Array = []
		for o in oases:
			for k in range(2):
				var p := (o as Vector2) + Vector2(rng.randf_range(-22, 22), rng.randf_range(-22, 22))
				xt.append(_xf(nz, fnz, rect, p, rng.randf_range(0.9, 1.3), rng))
		_mmh(host, tn, xt, 420.0, true)
	for gn in [763, 764, 766]:
		var xg: Array = []
		for o in oases:
			for k in range(10):
				var p2 := (o as Vector2) + Vector2(rng.randf_range(-26, 26), rng.randf_range(-26, 26))
				xg.append(_xf(nz, fnz, rect, p2, rng.randf_range(1.0, 1.8), rng))
		_mmh(host, gn, xg, 220.0)
	# assets500: نخيل/أشجار/قصب (نماذج صغيرة مُكبَّرة) + القلعة البعيدة
	for pn in [2501, 2505, 2506, 2509, 2511, 2515]:
		var xq: Array = []
		for o in oases:
			for k in range(2):
				var p4 := (o as Vector2) + Vector2(rng.randf_range(-24, 24), rng.randf_range(-24, 24))
				xq.append(_xf(nz, fnz, rect, p4, rng.randf_range(3.6, 5.2), rng))
		_mmh(host, pn, xq, 420.0, true)
	for tn2 in [2601, 2602, 2603, 2605, 2609]:
		var xr: Array = []
		for o in oases:
			var p5 := (o as Vector2) + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))
			xr.append(_xf(nz, fnz, rect, p5, rng.randf_range(3.0, 4.4), rng))
		_mmh(host, tn2, xr, 380.0, true)
	for rn2 in [2801, 2804, 2807, 2810]:
		var xe: Array = []
		for o in oases:
			for k in range(8):
				var p6 := (o as Vector2) + Vector2(rng.randf_range(-26, 26), rng.randf_range(-26, 26))
				xe.append(_xf(nz, fnz, rect, p6, rng.randf_range(1.6, 2.6), rng))
		_mmh(host, rn2, xe, 200.0)
	# assets500 (دفعة 2): تضاريس منحوتة: كثبان وصخور وجروف تؤطّر الوادي
	for tn3 in [4001, 4002, 4003, 4005, 4008]:
		var xk: Array = []
		for k in range(6):
			xk.append(_xf(nz, fnz, rect, _spot(rng, rect, 120.0, 520.0), rng.randf_range(4.0, 11.0), rng, 0.05))
		_mmh(host, tn3, xk, 800.0, true)
	var cp := _spot(rng, rect, 300.0, 460.0)
	_mmh(host, 9000, [_xf(nz, fnz, rect, cp, 3.2, rng)], 900.0, true)
	# نخيل قرب الحي: نموذج حقيقي
	for k in range(26):
		var p3 := _spot(rng, rect, 3.0, 45.0)
		_mmh(host, [749, 750, 751, 754][k % 4], [_xf(nz, fnz, rect, p3, rng.randf_range(0.9, 1.25), rng, 0.04)], 450.0, true)

static func _frond_mesh() -> ArrayMesh:
	var seg := 7
	var len := 3.6
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for s in range(seg + 1):
		var t := float(s) / seg
		var w := sin(t * PI * 0.9 + 0.2) * 0.55 * (1.0 - t * 0.4)
		var y := -pow(t, 2.0) * 1.6
		var z := t * len
		verts.append(Vector3(-w, y, z))
		verts.append(Vector3(w, y, z))
		uvs.append(Vector2(0, t))
		uvs.append(Vector2(1, t))
	for s in range(seg):
		var a := s * 2
		idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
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
	return st.commit()

static func palm_node(h := 7.0) -> Node3D:
	return _palm_template(h)

static func _palm_template(h := 7.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Palm"
	var tr := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.3
	cm.height = h
	cm.radial_segments = 8
	tr.mesh = cm
	tr.position = Vector3(0, h * 0.5, 0)
	tr.material_override = MatLib.mat("rough_wood", 0.5)
	root.add_child(tr)
	var fm := _frond_mesh()
	var fmat := MatLib.mat("grass_medium_01", 0.5).duplicate() as StandardMaterial3D
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.albedo_color = Color(0.55, 0.75, 0.4)
	for k in range(11):
		var f := MeshInstance3D.new()
		f.mesh = fm
		f.material_override = fmat
		f.position = Vector3(0, h, 0)
		f.rotation = Vector3(deg_to_rad(-12.0 + (k % 3) * 8.0), k * TAU / 11.0, 0)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(f)
	return root
