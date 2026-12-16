extends Node

## Test harness for newly integrated Unreal-equivalent AAAA modules in Redot 4.5.
## Verifies EQS spatial queries, ActionLockStateMachine, and HierarchicalLODManager.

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

	print("--- ALL UNREAL AAAA MODULE TESTS PASSED PERFECTLY ---")
	get_tree().quit()
