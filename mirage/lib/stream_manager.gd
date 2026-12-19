class_name StreamManager
extends Node

# مدير بث وتوسعة العالم (Scalable World Streamer)
# يقسم العالم إلى قطاعات (Cells 64x64) ويقوم بتحميل/تفريغ البيئة والنباتات ديناميكياً.
# يضمن بقاء استهلاك الذاكرة ثابتاً مهما كبرت الخريطة.

const CELL_SIZE := 64.0
const LOAD_RADIUS := 2.0 # عدد الخلايا حول اللاعب

var active_cells := {}
var player: Node3D
var world_root: Node3D
var rect_main: Rect2

func setup(p: Node3D, root: Node3D, r: Rect2) -> void:
	player = p
	world_root = root
	rect_main = r

func _process(_delta: float) -> void:
	if player == null: return
	
	var px := int(floor(player.global_position.x / CELL_SIZE))
	var pz := int(floor(player.global_position.z / CELL_SIZE))
	
	var needed := []
	for i in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
		for j in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
			needed.append(Vector2i(px + i, pz + j))
			
	# تفريغ الخلايا البعيدة
	for key in active_cells.keys():
		if not Vector2i(key.x, key.y) in needed:
			active_cells[key].queue_free()
			active_cells.erase(key)
			
	# تحميل الخلايا الجديدة
	for pos in needed:
		if not active_cells.has(pos):
			_spawn_cell(pos)

func _spawn_cell(cpos: Vector2i) -> void:
	var cell := Node3D.new()
	cell.name = "Cell_%d_%d" % [cpos.x, cpos.y]
	cell.position = Vector3(cpos.x * CELL_SIZE, 0, cpos.y * CELL_SIZE)
	world_root.add_child(cell)
	active_cells[cpos] = cell
	
	# توليد البيئة والنباتات بناءً على إقليم الخلية (Biome)
	var biome_type := BiomeManager.get_biome_at(cell.global_position, rect_main)
	var data := BiomeManager.get_biome_data(biome_type)
	
	_populate_vegetation(cell, data)

func _populate_vegetation(parent: Node3D, data: Dictionary) -> void:
	# استخدام MultiMesh لتوزيع العشب بكثافة عالية وبأداء 60FPS
	var count := int(data["density"] * 10.0)
	if count <= 0: return
	
	var mm := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.instance_count = count
	
	# استخدام نموذج عشب بسيط (Quad) مع شيدر الرياح
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.0, 1.2)
	m.mesh = mesh
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data["color"]
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mm.material_override = mat
	
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(parent.name)
	
	for i in range(count):
		var x := rng.randf_range(0, CELL_SIZE)
		var z := rng.randf_range(0, CELL_SIZE)
		var sc := rng.randf_range(data["scale"].x, data["scale"].y)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(x, 0, z))
		m.set_instance_transform(i, xf)
		
	mm.multimesh = m
	mm.visibility_range_end = 120.0
	parent.add_child(mm)
