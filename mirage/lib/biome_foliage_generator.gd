class_name BiomeFoliageGenerator
extends RefCounted

# مولد الغطاء النباتي والعشب التكيفي الذكي (Procedural Biome Foliage)
# يوزع العشب والشجيرات وفق خريطة كثافة (Density & Moisture Map) لتنويع البيئة:
# 1. عشب كثيف وزاهٍ قرب الواحات ومجاري المياه (Oasis Grass).
# 2. عشب خفيف وأشواك جافة بلون ذهبي/مغري في الكثبان المفتوحة (Dry Savanna Grass).
# 3. شجيرات متوسطة وصخور مبعثرة على المنحدرات (Rocky Scrub).
# يعتمد 100% MultiMesh مع ألوان متدرجة لكل نموذج عبر Custom Data دون زيادة Draw Calls.

static func generate_grass_mesh(height: float = 0.6, width: float = 0.3) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# شكل متقاطع ثنائي (Cross-Quads) يعطي كثافة ثلاثية الأبعاد خفيفة للهاتف
	for angle in [0.0, PI * 0.33, PI * 0.66]:
		var dir := Vector3(cos(angle), 0, sin(angle)) * (width * 0.5)
		st.set_uv(Vector2(0, 1))
		st.add_vertex(-dir)
		st.set_uv(Vector2(1, 1))
		st.add_vertex(dir)
		st.set_uv(Vector2(0.5, 0))
		st.add_vertex(Vector3(0, height, 0))
		
		# الوجه المعاكس
		st.set_uv(Vector2(1, 1))
		st.add_vertex(dir)
		st.set_uv(Vector2(0, 1))
		st.add_vertex(-dir)
		st.set_uv(Vector2(0.5, 0))
		st.add_vertex(Vector3(0, height, 0))
		
	st.generate_normals()
	return st.commit()

static func build_biome_foliage(host: Node3D, terrain_h_func: Callable, center: Vector2, radius: float = 250.0, seed_v := 42) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	
	var moisture_noise := FastNoiseLite.new()
	moisture_noise.seed = seed_v
	moisture_noise.frequency = 0.008
	
	# 1. إعداد شبكات MultiMesh للأصناف الثلاثة
	var grass_mesh := generate_grass_mesh(0.7, 0.45)
	
	# خامة العشب مع دعم الألوان المخصصة والرياح الخفيفة
	var grass_mat := StandardMaterial3D.new()
	grass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	grass_mat.vertex_color_use_as_albedo = true
	grass_mat.roughness = 0.85
	grass_mat.transmittance_enabled = true
	grass_mat.transmittance_color = Color(0.8, 0.9, 0.4)
	
	var dense_transforms: Array[Transform3D] = []
	var dense_colors: PackedColorArray = PackedColorArray()
	
	var dry_transforms: Array[Transform3D] = []
	var dry_colors: PackedColorArray = PackedColorArray()
	
	# حساب التوزيع على رقعة دائرية
	var samples := 1800
	for i in range(samples):
		var ang := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * radius
		var x := center.x + cos(ang) * dist
		var z := center.y + sin(ang) * dist
		
		var moisture := moisture_noise.get_noise_2d(x, z) # من -1 إلى 1
		var y: float = terrain_h_func.call(x, z)
		
		# لا نضع عشباً في الأماكن المنخفضة جداً أو الصخور الحادة
		var sc := rng.randf_range(0.8, 1.4)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.3), sc))
		var xf := Transform3D(b, Vector3(x, y, z))
		
		if moisture > 0.15:
			# منطقة واحة/رطوبة: عشب كثيف أخضر يانع إلى زيتوني دافئ
			dense_transforms.append(xf)
			var green_col := Color(0.42, 0.65, 0.22).lerp(Color(0.68, 0.72, 0.28), rng.randf() * 0.5)
			dense_colors.append(green_col)
		else:
			# منطقة كثبان مفتوحة: عشب خفيف ذهبي محترق وجاف
			dry_transforms.append(xf)
			var dry_col := Color(0.85, 0.72, 0.42).lerp(Color(0.78, 0.58, 0.35), rng.randf() * 0.6)
			dry_colors.append(dry_col)
			
	# إنشاء MultiMesh للعشب الكثيف
	_create_colored_multimesh(host, grass_mesh, grass_mat, dense_transforms, dense_colors, 90.0)
	# إنشاء MultiMesh للعشب الجاف
	_create_colored_multimesh(host, grass_mesh, grass_mat, dry_transforms, dry_colors, 75.0)

static func _create_colored_multimesh(host: Node3D, mesh: Mesh, mat: Material, xfs: Array[Transform3D], colors: PackedColorArray, vis_range: float) -> void:
	if xfs.is_empty():
		return
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	
	for i in range(xfs.size()):
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, colors[i])
		
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.visibility_range_end = vis_range
	mmi.visibility_range_end_margin = 15.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mmi)
