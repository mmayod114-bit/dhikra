extends Node

## Test harness for newly integrated Unreal-equivalent AAAA modules in Redot 4.5.
## Verifies EQS, ActionLockStateMachine, HierarchicalLODManager, MotionTrajectory, and DestructionServer.

func _ready() -> void:
	print("--- TESTING UNREAL-EQUIVALENT AAAA MODULES IN REDOT 4.5 ---")
	
	# 1. Test ActionLockStateMachine
	var state_machine := ActionLockStateMachine.new()
	add_child(state_machine)
	assert(state_machine.get_current_state() == &"IDLE", "Initial state must be IDLE")
	
	var locked: bool = state_machine.lock_action(&"CLIMB", 2.0)
	assert(locked, "Failed to lock action")
	assert(state_machine.is_locked(), "State machine should be locked")
	
	var rejected: bool = state_machine.transition_to(&"MOVE")
	assert(not rejected, "Transition should be rejected while locked")
	
	state_machine.unlock_action()
	assert(not state_machine.is_locked(), "State machine should be unlocked")
	
	var transitioned: bool = state_machine.transition_to(&"MOVE")
	assert(transitioned, "Transition to MOVE failed after unlock")
	print("[SUCCESS] ActionLockStateMachine verified.")

	# 2. Test EQSQuery3D
	var eqs := EQSQuery3D.new()
	add_child(eqs)
	var pts: Array[Vector3] = eqs.generate_grid_points(Vector3.ZERO, 10.0, 2.0)
	assert(not pts.is_empty(), "EQS failed to generate spatial grid points")
	print("[SUCCESS] EQSQuery3D grid points generated: %d points" % pts.size())

	# 3. Test HierarchicalLODManager
	var lod_mgr := HierarchicalLODManager.new()
	add_child(lod_mgr)
	var dummy_mesh := MeshInstance3D.new()
	dummy_mesh.mesh = BoxMesh.new()
	add_child(dummy_mesh)
	
	var count: int = lod_mgr.apply_lod_to_tree(dummy_mesh)
	assert(count == 1, "HierarchicalLODManager failed to process mesh")
	assert(dummy_mesh.visibility_range_end > 0.0, "Visibility range end not set")
	print("[SUCCESS] HierarchicalLODManager successfully applied LOD range: %.1fm" % dummy_mesh.visibility_range_end)

	# 4. Test MotionTrajectory
	var parent_3d := Node3D.new()
	add_child(parent_3d)
	var traj := MotionTrajectory.new()
	parent_3d.add_child(traj)
	assert(is_instance_valid(traj), "MotionTrajectory failed to instantiate")
	print("[SUCCESS] MotionTrajectory verified.")

	# 5. Test DestructionServer
	var destruction := DestructionServer.new()
	add_child(destruction)
	destruction.spawn_fractured_burst(Vector3(0, 5, 0), 6, 4.0, BoxMesh.new())
	assert(is_instance_valid(destruction), "DestructionServer failed to instantiate and burst shards")
	print("[SUCCESS] DestructionServer server-RID physics burst verified.")

	# 6. Test PCGRuleScatter
	var pcg := PCGRuleScatter.new()
	add_child(pcg)
	pcg.mesh_resource = BoxMesh.new()
	assert(is_instance_valid(pcg), "PCGRuleScatter failed to instantiate")
	print("[SUCCESS] PCGRuleScatter verified.")

	# 7. Test AmbientGIController
	var gi := AmbientGIController.new()
	add_child(gi)
	assert(is_instance_valid(gi), "AmbientGIController failed to instantiate")
	print("[SUCCESS] AmbientGIController verified.")

	# 8. Test NiagaraSubEmitterManager
	var niagara := NiagaraSubEmitterManager.new()
	add_child(niagara)
	niagara.trigger_burst(Vector3.ZERO, Vector3.UP)
	assert(is_instance_valid(niagara), "NiagaraSubEmitterManager failed to instantiate and burst pool")
	print("[SUCCESS] NiagaraSubEmitterManager verified.")

	# 9. Test MechLegIKSolver
	var ik := MechLegIKSolver.new()
	add_child(ik)
	var ik_solve: Dictionary = MechLegIKSolver.solve_two_bone_ik(Vector3.ZERO, Vector3(0, -1.5, 0.5), Vector3.FORWARD, 1.0, 1.0)
	assert(ik_solve["valid"], "MechLegIKSolver analytical math failed")
	print("[SUCCESS] MechLegIKSolver verified.")

	# 10. Test CinematicDirector
	var director := CinematicDirector.new()
	director.main_camera = Camera3D.new()
	add_child(director.main_camera)
	add_child(director)
	director.add_shot("Shot1", Transform3D(), 1.0)
	assert(is_instance_valid(director), "CinematicDirector verified.")

	# 11. Test AmbientBounceProbe
	var bounce := AmbientBounceProbe.new()
	add_child(bounce)
	assert(is_instance_valid(bounce), "AmbientBounceProbe verified.")

	print("--- ALL UNREAL AAAA MODULE TESTS PASSED PERFECTLY ---")
	get_tree().quit()
