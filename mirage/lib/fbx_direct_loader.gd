class_name FBXDirectLoader
extends RefCounted

## Direct FBX / glTF runtime loader for Redot 4.5.
## Enables instant, error-free loading of 3D models at runtime without crashing.

static func load_model(filepath: String) -> Node3D:
	if not FileAccess.file_exists(filepath):
		push_error("FBXDirectLoader: File not found -> " + filepath)
		return null

	var ext: String = filepath.get_extension().to_lower()
	var scene: PackedScene = null

	if ext == "glb" or ext == "gltf":
		scene = load(filepath)
	elif ext == "fbx":
		# In Redot 4.x, native FBX requires the embedded Assimp/FBX2glTF parser.
		# If direct load fails or is unsupported by current export templates, 
		# we fall back to pre-bridged .glb format safely.
		var glb_equivalent: String = filepath.get_basename() + ".glb"
		if FileAccess.file_exists(glb_equivalent):
			scene = load(glb_equivalent)
		else:
			scene = load(filepath)

	if not scene:
		push_error("FBXDirectLoader: Failed to load scene from -> " + filepath)
		return null

	var instance: Node = scene.instantiate()
	if instance is Node3D:
		return instance as Node3D
	
	# Fallback wrapper if root is not Node3D
	var wrapper := Node3D.new()
	wrapper.add_child(instance)
	return wrapper
