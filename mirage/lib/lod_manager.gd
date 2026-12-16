class_name HierarchicalLODManager
extends Node

## Hierarchical LOD & Visibility Cull System for Redot 4.5 Mobile.
## Replaces Unreal Nanite/HLOD by auto-configuring GeometryInstance3D 
## visibility ranges based on Object AABB sizes and mobile frame budgets.

@export var max_small_prop_distance: float = 35.0
@export var max_medium_prop_distance: float = 75.0
@export var max_large_prop_distance: float = 160.0
@export var fade_margin: float = 5.0
@export var enable_cross_fade: bool = true

func _ready() -> void:
	name = "HierarchicalLODManager"

## Automatically scans and optimizes a node hierarchy for distance culling.
func apply_lod_to_tree(root_node: Node) -> int:
	if not is_instance_valid(root_node):
		return 0
	
	var processed_count: int = 0
	var nodes: Array[Node] = root_node.find_children("*", "GeometryInstance3D", true, false)
	
	if root_node is GeometryInstance3D:
		nodes.append(root_node)

	for node in nodes:
		var geom: GeometryInstance3D = node as GeometryInstance3D
		if not is_instance_valid(geom):
			continue
		
		# Skip nodes already manually configured
		if geom.visibility_range_end > 0.0:
			continue

		var size_max: float = 1.0
		if geom is MeshInstance3D and (geom as MeshInstance3D).mesh:
			var aabb: AABB = (geom as MeshInstance3D).mesh.get_aabb()
			var scale: Vector3 = geom.global_transform.basis.get_scale()
			size_max = maxf(aabb.size.x * scale.x, maxf(aabb.size.y * scale.y, aabb.size.z * scale.z))

		var cull_dist: float = max_medium_prop_distance
		if size_max < 1.5:
			cull_dist = max_small_prop_distance
		elif size_max > 6.0:
			cull_dist = max_large_prop_distance

		geom.visibility_range_begin = 0.0
		geom.visibility_range_end = cull_dist
		geom.visibility_range_begin_margin = 0.0
		geom.visibility_range_end_margin = fade_margin

		if enable_cross_fade:
			geom.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		else:
			geom.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

		processed_count += 1

	return processed_count
