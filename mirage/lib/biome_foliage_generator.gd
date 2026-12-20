class_name BiomeFoliageGenerator
extends RefCounted

# مولد الغطاء النباتي والعشب التكيفي باستخدام أصول Poly Haven (AAAA Poly Haven Grass)
# يوزع نماذج العشب الحقيقية بكثافة عالية جداً مع الحفاظ على أداء 60 إطاراً.

static func build_biome_foliage(host: Node3D, terrain_h_func: Callable, center: Vector2, radius: float = 350.0, seed_v := 42) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	
	# أصول العشب من Poly Haven (مفترضة في manifest)
	var grass_assets := [
		"grass_tuft_01", # عشب أخضر كثيف
		"dry_grass_clump_01", # عشب جاف ذهبي
		"desert_shrub_small" # شجيرات صحراوية
	]
	
	var moisture_noise := FastNoiseLite.new()
	moisture_noise.seed = seed_v
	moisture_noise.frequency = 0.01
	
	# إنشاء مجموعات MultiMesh لكل نوع عشب لضمان الأداء
	for asset_name in grass_assets:
		var model_scene := MatLib.model(asset_name)
		if model_scene == null: continue
		
		var mesh_data := _extract_mesh_from_scene(model_scene)
		if mesh_data.is_empty(): continue
		
		var transforms: Array[Transform3D] = []
		var samples := 1200 # عدد النسخ لكل نوع في القطاع الواحد
		
		for i in range(samples):
			var ang := rng.randf() * TAU
			var dist := sqrt(rng.randf()) * radius
			var x := center.x + cos(ang) * dist
			var z := center.y + sin(ang) * dist
			
			var moisture := moisture_noise.get_noise_2d(x, z)
			var y: float = terrain_h_func.call(x, z)
			
			# اختيار العشب بناءً على الرطوبة (Moisture)
			var should_spawn := false
			if asset_name == "grass_tuft_01" and moisture > 0.2: should_spawn = true
			elif asset_name == "dry_grass_clump_01" and moisture <= 0.2: should_spawn = true
			elif asset_name == "desert_shrub_small" and moisture < -0.3: should_spawn = true
			
			if should_spawn:
				var sc := rng.randf_range(0.6, 1.3)
				var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
				transforms.append(Transform3D(basis, Vector3(x, y, z)))
		
		if not transforms.is_empty():
			_create_multimesh(host, mesh_data["mesh"], mesh_data["material"], transforms)

static func _extract_mesh_from_scene(ps: PackedScene) -> Dictionary:
	var n := ps.instantiate()
	var out := {}
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi and mi.mesh:
			out["mesh"] = mi.mesh
			out["material"] = mi.get_surface_override_material(0)
			break
	n.queue_free()
	return out

static func _create_multimesh(host: Node3D, mesh: Mesh, mat: Material, xfs: Array[Transform3D]) -> void:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in range(xfs.size()):
		mm.set_instance_transform(i, xfs[i])
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.visibility_range_end = 100.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	host.add_child(mmi)
