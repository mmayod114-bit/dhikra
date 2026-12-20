extends SceneTree
func _init() -> void:
	for c in ["Terrain3D", "VoxelTerrain", "VoxelGeneratorNoise", "EffekseerEmitter3D", "BTPlayer", "BTAction", "LimboHSM"]:
		print("ADDON_CLASS ", c, " ", ClassDB.class_exists(c))
	print("JOLT ", ProjectSettings.get_setting("physics/3d/physics_engine"))
	quit()
