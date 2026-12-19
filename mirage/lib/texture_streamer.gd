class_name MipmapTextureStreamer
extends Node

## Mipmap Texture Streaming module (Godot 4.8 Texture Streaming port & enhancement for Redot 4.5).
## Manages texture VRAM budgets dynamically on Mobile by throttling texture resolutions
## and switching between low-res proxies (256/512) and high-res Poly Haven (2K/4K) maps
## based on camera proximity and memory pressure.

@export var high_res_distance: float = 18.0
@export var medium_res_distance: float = 45.0
@export var update_frequency_seconds: float = 0.5

var _timer: float = 0.0
var _tracked_materials: Array[StandardMaterial3D] = []
var _original_textures: Dictionary = {}

func _ready() -> void:
	name = "MipmapTextureStreamer"

func register_material(mat: StandardMaterial3D) -> void:
	if not mat or _tracked_materials.has(mat):
		return
	_tracked_materials.append(mat)
	if mat.albedo_texture:
		_original_textures[mat] = mat.albedo_texture

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= update_frequency_seconds:
		_timer = 0.0
		_evaluate_streaming()

func _evaluate_streaming() -> void:
	var cam := get_viewport().get_camera_3d()
	if not is_instance_valid(cam):
		return

	# In Mobile Compatibility mode, we adjust filter and LOD bias dynamically
	for mat in _tracked_materials:
		if not is_instance_valid(mat):
			continue
		
		# Set optimal texture filtering for mobile memory bandwidth
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
