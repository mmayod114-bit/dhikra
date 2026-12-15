class_name MobileScatter
extends RefCounted

const CHUNK_SIZE: float = 64.0

static func group(host: Node3D, mesh: Mesh, mat: Material, xforms: Array, max_dist: float = 180.0, shadow: bool = false) -> Array[MultiMeshInstance3D]:
	var chunks: Dictionary = {}
	
	for xf_any in xforms:
		var xform: Transform3D = xf_any
		var origin: Vector3 = xform.origin
		var cx := int(floor(origin.x / CHUNK_SIZE))
		var cz := int(floor(origin.z / CHUNK_SIZE))
		var key := Vector2i(cx, cz)
		
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(xform)
	
	var result_instances: Array[MultiMeshInstance3D] = []
	var base_aabb := mesh.get_aabb() if mesh else AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	
	for key in chunks.keys():
		var list: Array = chunks[key]
		var count := list.size()
		if count == 0:
			continue
			
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = count
		
		var chunk_aabb := AABB()
		for i in range(count):
			var local_xform: Transform3D = list[i]
			multimesh.set_instance_transform(i, local_xform)
			var ab: AABB = local_xform * base_aabb
			chunk_aabb = ab if i == 0 else chunk_aabb.merge(ab)
		
		multimesh.custom_aabb = chunk_aabb
		
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = multimesh
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_begin = 0.0
		mmi.visibility_range_begin_margin = 0.0
		mmi.visibility_range_end = max_dist
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		
		host.add_child(mmi)
		result_instances.append(mmi)
		
	return result_instances
