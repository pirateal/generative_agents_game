extends SceneTree

const SolverScript = preload("res://scripts/structural/structural_solver.gd")


func _base_block(block_id: String, cell: Vector3i) -> Dictionary:
	return {
		"id": block_id,
		"cell": cell,
		"dimensions_cells": Vector3i.ONE,
		"mass_kg": 2200.0,
		"compressive_strength_pa": 30.0e6,
		"bearing_area_m2": 0.92,
		"joint_efficiency": 0.22
	}


func _initialize() -> void:
	var sound_stack: Array[Dictionary] = [
		_base_block("foundation", Vector3i(0, 0, 0)),
		_base_block("upper", Vector3i(0, 1, 0))
	]
	var sound_result: Dictionary = SolverScript.evaluate(sound_stack)
	if sound_result.has("error"):
		push_error("Sound stack returned an error: %s" % str(sound_result["error"]))
		quit(1)
		return
	var sound_blocks: Dictionary = sound_result["blocks"]
	if not bool(sound_blocks["foundation"]["stable"]) or not bool(sound_blocks["upper"]["stable"]):
		push_error("A supported, adequately strong stack was marked unstable.")
		quit(1)
		return

	var weak_base := _base_block("weak_foundation", Vector3i(0, 0, 0))
	weak_base["mass_kg"] = 100.0
	weak_base["compressive_strength_pa"] = 100.0
	weak_base["bearing_area_m2"] = 0.1
	weak_base["joint_efficiency"] = 0.1
	var weak_stack: Array[Dictionary] = [
		weak_base,
		_base_block("upper_block", Vector3i(0, 1, 0))
	]
	var weak_result: Dictionary = SolverScript.evaluate(weak_stack)
	if weak_result.has("error"):
		push_error("Weak stack returned an error: %s" % str(weak_result["error"]))
		quit(1)
		return
	var weak_blocks: Dictionary = weak_result["blocks"]
	if bool(weak_blocks["weak_foundation"]["stable"]) or bool(weak_blocks["upper_block"]["supported"]):
		push_error("Foundation failure did not propagate to the block above.")
		quit(1)
		return

	var left := _base_block("left", Vector3i(0, 0, 0))
	var right := _base_block("right", Vector3i(1, 0, 0))
	var lintel := _base_block("lintel", Vector3i(0, 1, 0))
	lintel["dimensions_cells"] = Vector3i(2, 1, 1)
	lintel["mass_kg"] = 4400.0
	lintel["bearing_area_m2"] = 1.84
	var multi_stack: Array[Dictionary] = [left, right, lintel]
	var multi_result: Dictionary = SolverScript.evaluate(multi_stack)
	if multi_result.has("error"):
		push_error("Multi-support stack returned an error: %s" % str(multi_result["error"]))
		quit(1)
		return
	var multi_blocks: Dictionary = multi_result["blocks"]
	if not bool(multi_blocks["lintel"]["stable"]):
		push_error("A fully supported lintel was marked unstable.")
		quit(1)
		return
	if int(multi_blocks["lintel"]["support_count"]) != 2:
		push_error("Lintel did not identify two separate supports.")
		quit(1)
		return
	var expected_reaction := (2200.0 + 2200.0) * 9.80665
	if not is_equal_approx(float(multi_blocks["left"]["applied_load_n"]), expected_reaction):
		push_error("Left support received an incorrect reaction.")
		quit(1)
		return
	if not is_equal_approx(float(multi_blocks["right"]["applied_load_n"]), expected_reaction):
		push_error("Right support received an incorrect reaction.")
		quit(1)
		return

	var partial_lintel := _base_block("partial_lintel", Vector3i(0, 1, 0))
	partial_lintel["dimensions_cells"] = Vector3i(2, 1, 1)
	partial_lintel["bearing_area_m2"] = 1.84
	var partial_stack: Array[Dictionary] = [left, partial_lintel]
	var partial_result: Dictionary = SolverScript.evaluate(partial_stack)
	if partial_result.has("error"):
		push_error("Partial-support stack returned an error: %s" % str(partial_result["error"]))
		quit(1)
		return
	if bool(partial_result["blocks"]["partial_lintel"]["stable"]):
		push_error("A partially supported lintel was marked stable.")
		quit(1)
		return

	print("Medieval Forge GDScript structural solver tests passed.")
	quit(0)
