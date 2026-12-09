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
		out.append([mi.mesh, mi.get_surface_override_material(0), mi.global_transform])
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

static func _scatter(host: Node3D, rect: Rect2, nz: FastNoiseLite, fnz: FastNoiseLite, rng: RandomNumberGenerator) -> void:
	# نباتات (assets Poly Haven) بكثافة
	var pl := _mesh_of(MatLib.model("weed_plant_02"))
	if not pl.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pl[0][0]
		var cnt := 900
		mm.instance_count = cnt
		for k in range(cnt):
			var p := _spot(rng, rect, 6.0, 330.0)
			var y := _h(nz, fnz, p.x, p.y, rect)
			var sc := rng.randf_range(1.2, 3.2)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(p.x, y, p.y)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.name = "WorldPlants"
		mmi.visibility_range_end = 260.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(mmi)
	# صخور: كتل مشوّهة بخامة صخر
	var rm := SphereMesh.new()
	rm.radial_segments = 8
	rm.rings = 5
	rm.radius = 1.0
	rm.height = 1.6
	rm.material = MatLib.mat("rock_wall_06", 0.35)
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	rmm.mesh = rm
	var rc := 320
	rmm.instance_count = rc
	for k in range(rc):
		var big := k < 40
		var p2 := _spot(rng, rect, 14.0 if not big else 140.0, 520.0 if big else 300.0)
		var y2 := _h(nz, fnz, p2.x, p2.y, rect)
		var s := rng.randf_range(0.6, 2.6) if not big else rng.randf_range(7.0, 18.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.9, 1.7), s * rng.randf_range(0.6, 1.2), s * rng.randf_range(0.9, 1.5)))
		rmm.set_instance_transform(k, Transform3D(b, Vector3(p2.x, y2 + s * 0.1, p2.y)))
	var rmi := MultiMeshInstance3D.new()
	rmi.multimesh = rmm
	rmi.name = "WorldRocks"
	host.add_child(rmi)
	# نخيل
	var palm := _palm_template()
	for k in range(110):
		var near_ring := k < 30
		var p3 := _spot(rng, rect, 3.0 if near_ring else 20.0, 40.0 if near_ring else 300.0)
		var y3 := _h(nz, fnz, p3.x, p3.y, rect)
		var pn := palm.duplicate() as Node3D
		pn.position = Vector3(p3.x, y3, p3.y)
		pn.rotation = Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * TAU, rng.randf_range(-0.05, 0.05))
		var ps := rng.randf_range(1.5, 2.4)
		pn.scale = Vector3.ONE * ps
		host.add_child(pn)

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
