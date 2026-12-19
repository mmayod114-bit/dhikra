class_name RuntimeFBXImporter
extends Node

## Runtime FBX / 3D Asset Importer for Redot 4.5.
## Enables drag-and-drop or path-based loading of raw FBX models directly 
## into active game scenes with automatic collision generation and safety checks.

@export var default_import_path: String = "res://assets/imported/"

static func import_and_spawn(filepath: String, parent_node: Node) -> Node3D:
	if filepath.is_empty() or not FileAccess.file_exists(filepath):
		push_error("RuntimeFBXImporter: Invalid file path -> " + filepath)
		return null

	var model_node: Node3D = FBXDirectLoader.load_model(filepath)
	if not model_node:
		return null

	if is_instance_valid(parent_node):
		parent_node.add_child(model_node)

	# Automatically generate collision shapes for meshes if missing
	_ensure_collisions(model_node)
	return model_node

static func _ensure_collisions(node: Node) -> void:
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)

	for m in meshes:
		var mesh_inst := m as MeshInstance3D
		if not is_instance_valid(mesh_inst):
			continue
		
		# Check if static body collision already exists
		var has_collision: bool = false
		for child in mesh_inst.get_children():
			if child is StaticBody3D:
				has_collision = true
				break

		if not has_collision and mesh_inst.mesh != null:
			var static_body := StaticBody3D.new()
			static_body.name = "AutoStaticBody"
			var col_shape := CollisionShape3D.new()
			col_shape.name = "AutoColShape"
			col_shape.shape = mesh_inst.mesh.create_convex_shape(true, true)
			
			static_body.add_child(col_shape)
			mesh_inst.add_child(static_body)
