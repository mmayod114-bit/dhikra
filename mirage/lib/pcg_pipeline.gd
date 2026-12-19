class_name PCGExecutionPipeline
extends Node3D

# أنبوب تنفيذ التوليد الإجرائي (PCG Execution Pipeline)
# يوزع العشب والنباتات والصخور ديناميكياً بذكاء الأقاليم (Biomes) وتجميع MultiMesh.

func generate_ecosystem(host: Node3D, rect: Rect2, seed_v := 11) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	
	# تجهيز مصفوفات التجميع (MultiMesh) لكل نوع بيئة
	var grass_mesh := _create_grass_blade()
	var grass_material := ShaderMaterial.new()
	grass_material.shader = load("res://shaders/grass.gdshader")
	
	# تقسيم العالم إلى خلايا PCG (16x16 متر) لتوزيع متوازن
	var cell_size := 16.0
	var start_x := rect.position.x - 200.0
	var start_z := rect.position.y - 200.0
	var end_x := rect.end.x + 200.0
	var end_z := rect.end.y + 200.0
	
	for x in range(int(start_x), int(end_x), int(cell_size)):
		for z in range(int(start_z), int(end_z), int(cell_size)):
			var cell_pos := Vector3(x + cell_size/2.0, 0, z + cell_size/2.0)
			var btype := BiomeManager.get_biome_at(cell_pos, rect)
			var bdata := BiomeManager.get_biome_data(btype)
			
			if bdata["density"] > 0:
				_scatter_grass_in_cell(host, cell_pos, cell_size, bdata, grass_mesh, grass_material, rng)

func _create_grass_blade() -> Mesh:
	var am := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# رسم سعفة عشب بسيطة (AAAA Optimized)
	var w := 0.12
	var h := 1.0
	st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(-w, 0, 0))
	st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(w, 0, 0))
	st.set_uv(Vector2(0.5, 1)); st.add_vertex(Vector3(0, h, 0))
	
	return st.commit()

func _scatter_grass_in_cell(host: Node3D, pos: Vector3, size: float, data: Dictionary, mesh: Mesh, mat: Material, rng: RandomNumberGenerator) -> void:
	var count := int(data["density"] * (size / 10.0))
	var transforms: Array[Transform3D] = []
	
	# تخصيص خامة لكل إقليم (Biome Instance)
	var instance_mat := mat.duplicate() as ShaderMaterial
	instance_mat.set_shader_parameter("base_color", data["color"])
	instance_mat.set_shader_parameter("tip_color", data["color"] + data["color_variation"])
	instance_mat.set_shader_parameter("wind_speed", data["wind_speed"])
	
	for i in range(count):
		var px := pos.x + rng.randf_range(-size/2.0, size/2.0)
		var pz := pos.z + rng.randf_range(-size/2.0, size/2.0)
		
		# فحص الارتفاع (Raycast) لضمان التصاق العشب بالأرض
		var py := 0.0 # سيتم جلب الارتفاع الحقيقي من WorldScape3D
		
		var sc := rng.randf_range(data["scale"].x, data["scale"].y)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		transforms.append(Transform3D(basis, Vector3(px, py, pz)))
	
	if not transforms.is_empty():
		MobileScatter.group(host, mesh, instance_mat, transforms, 120.0, false)
