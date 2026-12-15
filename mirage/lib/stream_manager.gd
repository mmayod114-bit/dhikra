class_name StreamManager
extends Node

@export var cell_size: float = 96.0
@export var load_radius: int = 2
@export var unload_radius: int = 3
@export var target: Node3D

signal cell_loaded(key: Vector2i)
signal cell_unloaded(key: Vector2i)

var _cells: Dictionary = {} 
var _nodes_in_cells: Dictionary = {} 
var _load_queue: Array[Vector2i] = []
var _unload_queue: Array[Vector2i] = []
var _loading_requests: Dictionary = {} 
var _active_cells: Dictionary = {} 
var _last_target_cell: Vector2i = Vector2i(999999, 999999)
var _timer: Timer

func _init() -> void:
	name = "StreamManager"

func _ready() -> void:
	_timer = Timer.new()
	_timer.wait_time = 0.25
	_timer.one_shot = false
	_timer.autostart = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)

func register(pos: Vector3, scene_path: String, xform: Transform3D) -> void:
	if scene_path.is_empty():
		push_warning("StreamManager: Attempted to register empty scene path.")
		return
	var key: Vector2i = _world_to_cell(pos)
	if not _cells.has(key):
		_cells[key] = []
	(_cells[key] as Array).append({
		"type": "spawn",
		"path": scene_path,
		"transform": xform,
		"instance": null
	})

func register_node(node: Node3D) -> void:
	if not is_instance_valid(node):
		push_warning("StreamManager: Attempted to register invalid node.")
		return
	var key: Vector2i = _world_to_cell(node.global_position)
	if not _nodes_in_cells.has(key):
		_nodes_in_cells[key] = []
	(_nodes_in_cells[key] as Array).append(node)
	node.process_mode = Node.PROCESS_MODE_DISABLED
	node.visible = false

func _world_to_cell(pos: Vector3) -> Vector2i:
	var cx: int = floori(pos.x / cell_size)
	var cz: int = floori(pos.z / cell_size)
	return Vector2i(cx, cz)

func _on_timer_timeout() -> void:
	if not is_instance_valid(target):
		return
	
	var current_cell: Vector2i = _world_to_cell(target.global_position)
	if current_cell != _last_target_cell:
		_last_target_cell = current_cell
		_update_cell_radius(current_cell)
	
	_process_load_queue()
	_process_unload_queue()

func _update_cell_radius(center: Vector2i) -> void:
	var desired_cells: Dictionary = {}
	
	for x in range(-load_radius, load_radius + 1):
		for z in range(-load_radius, load_radius + 1):
			if x * x + z * z <= load_radius * load_radius:
				var k: Vector2i = center + Vector2i(x, z)
				desired_cells[k] = true
				if not _active_cells.has(k) and not _load_queue.has(k) and not _loading_requests.has(k):
					if (_cells.has(k) or _nodes_in_cells.has(k)):
						_load_queue.append(k)
	
	var active_keys: Array = _active_cells.keys()
	for k in active_keys:
		var dist_x: int = absi(k.x - center.x)
		var dist_y: int = absi(k.y - center.y)
		if maxi(dist_x, dist_y) > unload_radius:
			if not _unload_queue.has(k):
				_unload_queue.append(k)

func _process_load_queue() -> void:
	var req_keys: Array = _loading_requests.keys()
	for k in req_keys:
		var path: String = _loading_requests[k]
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var res: Resource = ResourceLoader.load_threaded_get(path)
			_loading_requests.erase(k)
			if res is PackedScene:
				_instantiate_cell_assets(k, res as PackedScene)
			_active_cells[k] = true
			emit_signal("cell_loaded", k)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loading_requests.erase(k)
			push_warning("StreamManager: Failed to load resource for cell " + str(k))

	if _load_queue.size() > 0 and _loading_requests.size() == 0:
		var k: Vector2i = _load_queue.pop_front()
		if _cells.has(k):
			var items: Array = _cells[k] as Array
			if items.size() > 0:
				var first_item: Dictionary = items[0]
				var path: String = first_item["path"]
				var err: Error = ResourceLoader.load_threaded_request(path)
				if err == OK:
					_loading_requests[k] = path
				else:
					push_warning("StreamManager: Threaded request error for " + path)
		elif _nodes_in_cells.has(k):
			_activate_pre_registered_nodes(k)
			_active_cells[k] = true
			emit_signal("cell_loaded", k)

func _instantiate_cell_assets(key: Vector2i, scene: PackedScene) -> void:
	if not _cells.has(key):
		return
	var items: Array = _cells[key] as Array
	for item in items:
		var inst: Node = scene.instantiate()
		if inst is Node3D:
			var n3d: Node3D = inst as Node3D
			add_child(n3d)
			n3d.global_transform = item["transform"]
			item["instance"] = n3d

func _activate_pre_registered_nodes(key: Vector2i) -> void:
	if not _nodes_in_cells.has(key):
		return
	var nodes: Array = _nodes_in_cells[key] as Array
	for node in nodes:
		if is_instance_valid(node):
			node.process_mode = Node.PROCESS_MODE_INHERIT
			node.visible = true

func _process_unload_queue() -> void:
	if _unload_queue.size() > 0:
		var k: Vector2i = _unload_queue.pop_front()
		_active_cells.erase(k)
		
		if _cells.has(k):
			var items: Array = _cells[k] as Array
			for item in items:
				var inst: Node = item["instance"]
				if is_instance_valid(inst):
					inst.queue_free()
				item["instance"] = null
		
		if _nodes_in_cells.has(k):
			var nodes: Array = _nodes_in_cells[k] as Array
			for node in nodes:
				if is_instance_valid(node):
					node.process_mode = Node.PROCESS_MODE_DISABLED
					node.visible = false
					
		emit_signal("cell_unloaded", k)

func get_stats() -> Dictionary:
	return {
		"loaded": _active_cells.size(),
		"queued": _load_queue.size() + _unload_queue.size() + _loading_requests.size()
	}
