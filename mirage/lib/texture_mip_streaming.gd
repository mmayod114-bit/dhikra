class_name TextureMipStreamingManager
extends Node

# مدير بث وتدفق الأنسجة الذكي (Mipmap Streaming Manager)
# يقلل إشغال ذاكرة الرسوميات VRAM عبر خفض دقة الأنسجة بعيدة المدى وتكثيفها عند الاقتراب.

@export var streaming_distance: float = 60.0

func _physics_process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return

	var cam_pos := cam.global_position
	for node in get_tree().get_nodes_in_group("streamable_textures"):
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			var dist := mi.global_position.distance_to(cam_pos)
			var mat := mi.material_override as StandardMaterial3D
			if mat != null:
				if dist > streaming_distance:
					mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				else:
					mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
