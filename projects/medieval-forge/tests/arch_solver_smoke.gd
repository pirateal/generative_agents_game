extends SceneTree

const ArchSolverScript = preload("res://scripts/structural/arch_solver.gd")


func _uniform_weights(count: int, weight_n: float) -> Array[float]:
	var weights: Array[float] = []
	for _i in range(count):
		weights.append(weight_n)
	return weights


func _initialize() -> void:
	var uniform := ArchSolverScript.evaluate(
		10.0, 3.0, 0.20, _uniform_weights(20, 50.0)
	)
	if uniform.has("error"):
		push_error("Uniform arch returned an error: %s" % str(uniform["error"]))
		quit(1)
		return
	if not bool(uniform["stable"]):
		push_error("Uniformly loaded parabolic arch should follow its funicular curve.")
		quit(1)
		return
	if not is_equal_approx(float(uniform["left_vertical_reaction_n"]), 500.0):
		push_error("Uniform arch left vertical reaction is incorrect.")
		quit(1)
		return
	if not is_equal_approx(float(uniform["right_vertical_reaction_n"]), 500.0):
		push_error("Uniform arch right vertical reaction is incorrect.")
		quit(1)
		return
	if not is_equal_approx(float(uniform["horizontal_abutment_thrust_n"]), 416.6666666667):
		push_error("Uniform arch horizontal thrust is incorrect.")
		quit(1)
		return

	var asym_loads: Array[Dictionary] = [
		{"x_m": 2.0, "force_n": 500.0}
	]
	var asym := ArchSolverScript.evaluate(
		10.0, 3.0, 0.25, _uniform_weights(20, 50.0), asym_loads
	)
	if asym.has("error"):
		push_error("Asymmetric arch returned an error: %s" % str(asym["error"]))
		quit(1)
		return
	if float(asym["left_vertical_reaction_n"]) <= float(asym["right_vertical_reaction_n"]):
		push_error("Asymmetric arch should shift vertical reaction toward the loaded abutment.")
		quit(1)
		return

	var heavy_loads: Array[Dictionary] = [
		{"x_m": 2.5, "force_n": 2000.0}
	]
	var thin_ring := ArchSolverScript.evaluate(
		10.0, 3.0, 0.20, _uniform_weights(20, 50.0), heavy_loads
	)
	if thin_ring.has("error"):
		push_error("Thin-ring arch returned an error: %s" % str(thin_ring["error"]))
		quit(1)
		return
	if bool(thin_ring["stable"]):
		push_error("Heavy eccentric loading should push the thrust line outside a thin ring.")
		quit(1)
		return

	var thick_ring := ArchSolverScript.evaluate(
		10.0, 3.0, 3.20, _uniform_weights(20, 50.0), heavy_loads
	)
	if thick_ring.has("error"):
		push_error("Thick-ring arch returned an error: %s" % str(thick_ring["error"]))
		quit(1)
		return
	if not bool(thick_ring["stable"]):
		push_error("Thicker ring should contain the tested arch thrust line.")
		quit(1)
		return

	var total_reaction: float = (
		float(asym["left_vertical_reaction_n"])
		+ float(asym["right_vertical_reaction_n"])
	)
	if not is_equal_approx(total_reaction, float(asym["total_vertical_load_n"])):
		push_error("Arch vertical reaction forces were not conserved.")
		quit(1)
		return

	print("Medieval Forge GDScript arch thrust-line tests passed.")
	quit(0)
