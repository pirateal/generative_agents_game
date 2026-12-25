extends SceneTree

const SolverScript = preload("res://scripts/structural/structural_solver.gd")


func _initialize() -> void:
	var sound_stack: Array[Dictionary] = [
		{
			"id": "foundation",
			"cell": Vector3i(0, 0, 0),
			"mass_kg": 2200.0,
			"compressive_strength_pa": 30.0e6,
			"bearing_area_m2": 0.92,
			"joint_efficiency": 0.22
		},
		{
			"id": "upper",
			"cell": Vector3i(0, 1, 0),
			"mass_kg": 2200.0,
			"compressive_strength_pa": 30.0e6,
			"bearing_area_m2": 0.92,
			"joint_efficiency": 0.22
		}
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

	var weak_stack: Array[Dictionary] = [
		{
			"id": "weak_foundation",
			"cell": Vector3i(0, 0, 0),
			"mass_kg": 100.0,
			"compressive_strength_pa": 100.0,
			"bearing_area_m2": 0.1,
			"joint_efficiency": 0.1
		},
		{
			"id": "upper_block",
			"cell": Vector3i(0, 1, 0),
			"mass_kg": 2200.0,
			"compressive_strength_pa": 30.0e6,
			"bearing_area_m2": 0.92,
			"joint_efficiency": 0.22
		}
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

	print("Medieval Forge GDScript structural solver tests passed.")
	quit(0)
