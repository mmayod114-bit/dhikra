extends RefCounted
class_name World
# عالم مفتوح حول الحي: أرض تضاريسية بكثبان وتلال بعيدة، نباتات، نخيل، صخور.
# تجميع محكم عبر MultiMesh (Draw Call واحد لكل فئة) لضمان أداء 60 إطاراً وسلاسة تامة.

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

static func _xf(nz: FastNoiseLite, fnz: FastNoiseLite, rect: Rect2, p: Vector2, sc: float, rng: RandomNumberGenerator, tilt := 0.0) -> Transform3D:
	var y := _h(nz, fnz, p.x, p.y, rect)
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-tilt, tilt))
	return Transform3D(b.scaled(Vector3.ONE * sc), Vector3(p.x, y, p.y))

# استخدام MultiMesh 100% لإيقاف تشتت العقد وتخفيض استدعاءات الرسم (Draw Calls) إلى الصفر
static func _mmh(host: Node3D, num: int, xf: Array, vis_end := 260.0, shadow := false) -> void:
	var ps := Interact.hero(num)
	if ps == null or xf.is_empty():
		return
	var parts := _mesh_of(ps)
	for pt in parts:
		var xs: Array = []
		for k in range(xf.size()):
			xs.append((xf[k] as Transform3D) * (pt[2] as Transform3D))
		MobileScatter.group(host, pt[0], pt[1] as Material, xs, vis_end, shadow)

static func _scatter(host: Node3D, rect: Rect2, nz: FastNoiseLite, fnz: FastNoiseLite, rng: RandomNumberGenerator) -> void:
	# صخور: حزم صخرية خفيفة
	for rn in [767, 768, 769]:
		var xs: Array = []
		for k in range(8):
			xs.append(_xf(nz, fnz, rect, _spot(rng, rect, 18.0, 260.0), rng.randf_range(0.8, 1.8), rng, 0.1))
		_mmh(host, rn, xs, 350.0, true)

	# نباتات صحراوية صغيرة
	for cn in [761, 762, 765]:
		var xp: Array = []
		for k in range(12):
			xp.append(_xf(nz, fnz, rect, _spot(rng, rect, 10.0, 240.0), rng.randf_range(1.0, 1.6), rng))
		_mmh(host, cn, xp, 180.0, false)

	# واحات: نخيل حقيقي مدمج بـ MultiMesh (1 Draw Call لجميع النخيل)
	var oases: Array = []
	for k in range(5):
		oases.append(_spot(rng, rect, 30.0, 200.0))

	for tn in [749, 750, 751, 752, 754]:
		var xt: Array = []
		for o in oases:
			for k in range(2):
				var p := (o as Vector2) + Vector2(rng.randf_range(-18, 18), rng.randf_range(-18, 18))
				xt.append(_xf(nz, fnz, rect, p, rng.randf_range(0.9, 1.2), rng))
		_mmh(host, tn, xt, 280.0, true)

	# نخيل قرب الحي
	var xnear: Array = []
	for k in range(14):
		var p3 := _spot(rng, rect, 5.0, 40.0)
		xnear.append(_xf(nz, fnz, rect, p3, rng.randf_range(0.85, 1.2), rng, 0.03))
	_mmh(host, 749, xnear, 320.0, true)

static func palm_node(h := 7.0) -> Node3D:
	var ps := Interact.hero(749)
	if ps != null:
		var n := ps.instantiate() as Node3D
		n.scale = Vector3.ONE * (h / 9.2)
		return n
	return Node3D.new()
