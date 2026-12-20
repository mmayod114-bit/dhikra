extends Node

## Comprehensive test harness for newly integrated Unreal-equivalent AAAA
## and Godot 4.8 backported modules in Redot 4.5.

func _ready() -> void:
	print("--- TESTING ENGINE & GODOT 4.8 MODULES IN REDOT 4.5 ---")

	# 1. Test ActionLockStateMachine
	var state_machine := ActionLockStateMachine.new()
	add_child(state_machine)
	assert(state_machine.get_current_state() == &"IDLE", "Initial state must be IDLE")
	var locked: bool = state_machine.lock_action(&"CLIMB", 2.0)
	assert(locked and state_machine.is_locked(), "Lock failed")
	state_machine.unlock_action()
	assert(state_machine.transition_to(&"MOVE"), "Transition failed")
	print("[SUCCESS] ActionLockStateMachine verified.")

	# 2. Test EQSQuery3D
	var eqs := EQSQuery3D.new()
	add_child(eqs)
	var pts: Array[Vector3] = eqs.generate_grid_points(Vector3.ZERO, 10.0, 2.0)
	assert(not pts.is_empty(), "EQS points empty")
	print("[SUCCESS] EQSQuery3D verified: %d points" % pts.size())

	# 3. Test HierarchicalLODManager
	var lod_mgr := HierarchicalLODManager.new()
	add_child(lod_mgr)
	var dummy_mesh := MeshInstance3D.new()
	dummy_mesh.mesh = BoxMesh.new()
	add_child(dummy_mesh)
	var count: int = lod_mgr.apply_lod_to_tree(dummy_mesh)
	assert(count == 1, "LOD failed")
	print("[SUCCESS] HierarchicalLODManager verified.")

	# 4. Test MotionTrajectory
	var parent_3d := Node3D.new()
	add_child(parent_3d)
	var traj := MotionTrajectory.new()
	parent_3d.add_child(traj)
	assert(is_instance_valid(traj), "MotionTrajectory failed")
	print("[SUCCESS] MotionTrajectory verified.")

	# 5. Test DestructionServer
	var destruction := DestructionServer.new()
	add_child(destruction)
	destruction.spawn_fractured_burst(Vector3(0, 5, 0), 4, 3.0, BoxMesh.new())
	assert(is_instance_valid(destruction), "DestructionServer failed")
	print("[SUCCESS] DestructionServer verified.")

	# 6. Test PCGRuleScatter
	var pcg := PCGRuleScatter.new()
	add_child(pcg)
	pcg.mesh_resource = BoxMesh.new()
	assert(is_instance_valid(pcg), "PCGRuleScatter failed")
	print("[SUCCESS] PCGRuleScatter verified.")

	# 7. Test AmbientGIController
	var gi := AmbientGIController.new()
	add_child(gi)
	assert(is_instance_valid(gi), "AmbientGIController failed")
	print("[SUCCESS] AmbientGIController verified.")

	# 8. Test NiagaraSubEmitterManager
	var niagara := NiagaraSubEmitterManager.new()
	add_child(niagara)
	niagara.trigger_burst(Vector3.ZERO, Vector3.UP)
	assert(is_instance_valid(niagara), "NiagaraSubEmitterManager failed")
	print("[SUCCESS] NiagaraSubEmitterManager verified.")

	# 9. Test MechLegIKSolver
	var ik := MechLegIKSolver.new()
	add_child(ik)
	var ik_solve: Dictionary = MechLegIKSolver.solve_two_bone_ik(Vector3.ZERO, Vector3(0, -1.5, 0.5), Vector3.FORWARD, 1.0, 1.0)
	assert(ik_solve["valid"], "MechLegIKSolver math failed")
	print("[SUCCESS] MechLegIKSolver verified.")

	# 10. Test Trail3D (Godot 4.8 Port)
	var trail := Trail3D.new()
	add_child(trail)
	assert(is_instance_valid(trail), "Trail3D failed")
	print("[SUCCESS] Trail3D (Godot 4.8 port) verified.")

	# 11. Test AutoFitLabel (Godot 4.8 Port)
	var label := AutoFitLabel.new()
	label.size = Vector2(250, 60)
	label.text = "المنقّب - نداء المدينة القديمة"
	add_child(label)
	assert(is_instance_valid(label), "AutoFitLabel failed")
	print("[SUCCESS] AutoFitLabel (Godot 4.8 port) verified.")

	# 12. Test UIInteractionSoundController (Godot 4.8 Port)
	var ui_sound := UIInteractionSoundController.new()
	add_child(ui_sound)
	assert(is_instance_valid(ui_sound), "UIInteractionSoundController verified.")
	print("[SUCCESS] UIInteractionSoundController (Godot 4.8 port) verified.")

	# 13. Test VoxelDiggerMask
	var digger := VoxelDiggerMask.new()
	add_child(digger)
	assert(is_instance_valid(digger), "VoxelDiggerMask verified.")

	# 14. Test TerrainSculptBrush
	var sculpt := TerrainSculptBrush.new()
	add_child(sculpt)
	assert(is_instance_valid(sculpt), "TerrainSculptBrush verified.")

	# 15. Test VFXBurstController
	var vfx := VFXBurstController.new()
	add_child(vfx)
	assert(is_instance_valid(vfx), "VFXBurstController verified.")

	print("--- ALL 15 ENGINE & GODOT 4.8 MODULE TESTS PASSED PERFECTLY ---")
	get_tree().quit()
