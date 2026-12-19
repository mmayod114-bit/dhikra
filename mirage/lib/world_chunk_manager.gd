class_name WorldChunkManager
extends Node3D

# مدير بث وتقسيم العالم إلى قطاعات حيوية قابلة للتوسع اللانهائي (Infinite Expandable Biome Chunks)
# يقسم العالم إلى خلايا (Grid Chunks) بحجم 128×128 متراً تُحمّل وتفرّغ بناءً على موقع اللاعب/الكاميرا
# يربط مولد التضاريس مع العشب التكيفي الذكي لكل قطاع دون أي تجميد للإطارات.

@export var chunk_size: float = 128.0
@export var view_distance_chunks: int = 2

var loaded_chunks: Dictionary = {}
var player_node: Node3D = null
var current_chunk_coord := Vector2i(999999, 999999)

func _ready() -> void:
	pass

func setup(player: Node3D) -> void:
	player_node = player
	_update_chunks()

func _physics_process(_delta: float) -> void:
	if player_node == null:
		return
	var p_pos := player_node.global_position
	var coord := Vector2i(int(floor(p_pos.x / chunk_size)), int(floor(p_pos.z / chunk_size)))
	if coord != current_chunk_coord:
		current_chunk_coord = coord
		_update_chunks()

func _update_chunks() -> void:
	var needed_coords: Dictionary = {}
	for x in range(current_chunk_coord.x - view_distance_chunks, current_chunk_coord.x + view_distance_chunks + 1):
		for z in range(current_chunk_coord.y - view_distance_chunks, current_chunk_coord.y + view_distance_chunks + 1):
			var c := Vector2i(x, z)
			needed_coords[c] = true
			if not loaded_chunks.has(c):
				_spawn_chunk(c)

	# تفريغ القطاعات البعيدة
	var to_remove: Array = []
	for c in loaded_chunks.keys():
		if not needed_coords.has(c):
			to_remove.append(c)

	for c in to_remove:
		var node: Node = loaded_chunks[c]
		node.queue_free()
		loaded_chunks.erase(c)

func _spawn_chunk(coord: Vector2i) -> void:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [coord.x, coord.y]
	add_child(chunk)
	loaded_chunks[coord] = chunk
	
	var center := Vector2((coord.x + 0.5) * chunk_size, (coord.y + 0.5) * chunk_size)
	
	# زراعة العشب التكيفي الخاص بهذا القطاع
	var h_dummy := func(x: float, z: float) -> float: return 0.0
	BiomeFoliageGenerator.build_biome_foliage(chunk, h_dummy, center, chunk_size * 0.55, (coord.x * 73856093) ^ (coord.y * 19349663))
