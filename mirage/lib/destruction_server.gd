class_name DestructionServer
extends Node

## Unreal Chaos Destruction mobile equivalent for Redot 4.5.
## Direct server-level destruction system. Spawns pre-fractured shards directly
## into PhysicsServer3D and RenderingServer without allocating heavy SceneTree nodes.

class ShardInstance:
	var body_rid: RID = RID()
	var visual_rid: RID = RID()
	var age: float = 0.0
	var max_age: float = 3.0

var _shards: Array[ShardInstance] = []
var _default_shape_rid: RID = RID()

func _ready() -> void:
	name = "DestructionServer"
	# Create a shared box collision shape RID for debris shards to save memory
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.3, 0.3, 0.3)
	_default_shape_rid = box_shape.get_rid()

func _physics_process(delta: float) -> void:
	if _shards.is_empty():
		return

	var space_rid: RID = get_world_3d().space
	var i: int = _shards.size() - 1

	while i >= 0:
		var shard: ShardInstance = _shards[i]
		shard.age += delta

		if shard.body_rid.is_valid():
			# Sync visual transform directly from physics server
			var xform: Transform3D = PhysicsServer3D.body_get_state(shard.body_rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
			if shard.visual_rid.is_valid():
				RenderingServer.instance_set_transform(shard.visual_rid, xform)

		if shard.age >= shard.max_age:
			_free_shard(shard)
			_shards.remove_at(i)

		i -= 1

func spawn_fractured_burst(origin: Vector3, shard_count: int, impulse_force: float = 5.0, mesh_resource: Mesh = null) -> void:
	var world_3d := get_world_3d()
	if not world_3d:
		return

	var space_rid: RID = world_3d.space
	var scenario_rid: RID = world_3d.scenario
	var count: int = clampi(shard_count, 1, 24) # Mobile cap to prevent VRAM spikes

	for k in range(count):
		var shard := ShardInstance.new()
		shard.max_age = randf_range(2.0, 3.5)

		# 1. Physics Server setup
		shard.body_rid = PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_space(shard.body_rid, space_rid)
		PhysicsServer3D.body_set_mode(shard.body_rid, PhysicsServer3D.BODY_MODE_RIGID)
		PhysicsServer3D.body_add_shape(shard.body_rid, _default_shape_rid)
		PhysicsServer3D.body_set_param(shard.body_rid, PhysicsServer3D.BODY_PARAM_MASS, 0.5)

		var offset := Vector3(randf_range(-0.4, 0.4), randf_range(0.1, 0.6), randf_range(-0.4, 0.4))
		var transform := Transform3D(Basis(), origin + offset)
		PhysicsServer3D.body_set_state(shard.body_rid, PhysicsServer3D.BODY_STATE_TRANSFORM, transform)

		# 2. Rendering Server setup
		if is_instance_valid(mesh_resource):
			shard.visual_rid = RenderingServer.instance_create()
			RenderingServer.instance_set_scenario(shard.visual_rid, scenario_rid)
			RenderingServer.instance_set_base(shard.visual_rid, mesh_resource.get_rid())
			RenderingServer.instance_set_transform(shard.visual_rid, transform)

		# 3. Apply explosion impulse
		var dir := (offset + Vector3(0.0, 0.5, 0.0)).normalized()
		var impulse := dir * randf_range(impulse_force * 0.6, impulse_force * 1.4)
		PhysicsServer3D.body_apply_central_impulse(shard.body_rid, impulse)

		_shards.append(shard)

func _free_shard(shard: ShardInstance) -> void:
	if shard.body_rid.is_valid():
		PhysicsServer3D.free_rid(shard.body_rid)
		shard.body_rid = RID()
	if shard.visual_rid.is_valid():
		RenderingServer.free_rid(shard.visual_rid)
		shard.visual_rid = RID()

func _exit_tree() -> void:
	for shard in _shards:
		_free_shard(shard)
	_shards.clear()
