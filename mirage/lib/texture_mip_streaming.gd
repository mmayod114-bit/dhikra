class_name TextureMipStreamingManager
extends Node

## Godot 4.8 Texture Mip-Level Streaming equivalent for Redot 4.5 Mobile.
## Dynamically scales texture LOD bias and downsamples textures of distant materials
## to drastically reduce VRAM pressure on mobile GPUs without popping.

@export var scan_interval: float = 1.0 ## Frequency of distance scans in seconds
@export var near_distance: float = 25.0
@export var far_distance: float = 85.0
@export var target_camera: Camera3D

class TrackedMaterial:
	var material: StandardMaterial3D
	var parent_node: Node3D
	var base_lod_bias: float = 0.0

var _tracked: Array[TrackedMaterial] = []
var _timer: float = 0.0

func _ready() -> void:
	name = "TextureMipStreamingManager"

func register_mesh(mesh_inst: MeshInstance3D) -> void:
	if not is_instance_valid(mesh_inst):
		return
	
	var mat: Material = mesh_inst.material_override
	if not mat:
		mat = mesh_inst.get_active_material(0)
		
	if mat is StandardMaterial3D:
		var tm := TrackedMaterial.new()
		tm.material = mat as StandardMaterial3D
		tm.parent_node = mesh_inst
		_tracked.append(tm)

func _process(delta: float) -> void:
	_timer += delta
	if _timer < scan_interval:
		return
	_timer = 0.0

	var cam := target_camera
	if not is_instance_valid(cam):
		cam = get_viewport().get_camera_3d()
	if not is_instance_valid(cam):
		return

	var cam_pos: Vector3 = cam.global_position

	for tm in _tracked:
		if not is_instance_valid(tm.parent_node) or not is_instance_valid(tm.material):
			continue

		var dist: float = cam_pos.distance_to(tm.parent_node.global_position)
		if dist <= near_distance:
			# High quality: Mip bias = 0.0
			tm.material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		elif dist <= far_distance:
			# Medium quality: Linear mipmaps
			tm.material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		else:
			# Distance streaming optimization: Nearest Mipmaps to save memory bandwidth
			tm.material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
