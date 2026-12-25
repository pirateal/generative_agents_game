extends SceneTree

const SolverScript = preload("res://scripts/structural/structural_solver.gd")
const StoneBlockScript = preload("res://scripts/building/stone_block.gd")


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
	var sandstone: Dictionary = StoneBlockScript.material_profile("sandstone")
	var limestone: Dictionary = StoneBlockScript.material_profile("limestone")
	var granite: Dictionary = StoneBlockScript.material_profile("granite")
	var brick: Dictionary = StoneBlockScript.material_profile("brick")
	if (
		float(limestone["density_kg_m3"]) <= float(sandstone["density_kg_m3"])
		or float(granite["compressive_strength_pa"]) <= float(limestone["compressive_strength_pa"])
		or float(brick["density_kg_m3"]) <= 0.0
	):
		push_error("Material profiles are invalid or not distinct.")
		quit(1)
		return

	print("STRUCTURAL TEST PHASE 1: basic stacks and support reactions.")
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
	var partial_result: Dictionary = SolverScript.evaluate([left, partial_lintel])
	if partial_result.has("error"):
		push_error("Partial-support stack returned an error: %s" % str(partial_result["error"]))
		quit(1)
		return
	if bool(partial_result["blocks"]["partial_lintel"]["stable"]):
		push_error("A partially supported lintel was marked stable.")
		quit(1)
		return

	print("STRUCTURAL TEST PHASE 2: eccentric loading and moment conservation.")
	var eccentric_base := _base_block("eccentric_base", Vector3i(0, 0, 0))
	eccentric_base["dimensions_cells"] = Vector3i(3, 1, 1)
	eccentric_base["mass_kg"] = 1000.0
	eccentric_base["bearing_area_m2"] = 3.0
	var heavy_upper := _base_block("heavy_upper", Vector3i(2, 1, 0))
	heavy_upper["mass_kg"] = 2200.0
	var eccentric_result: Dictionary = SolverScript.evaluate([eccentric_base, heavy_upper])
	if eccentric_result.has("error"):
		push_error("Eccentric stack returned an error: %s" % str(eccentric_result["error"]))
		quit(1)
		return
	var eccentric_base_result: Dictionary = eccentric_result["blocks"]["eccentric_base"]
	if bool(eccentric_base_result["middle_third_ok"]) or bool(eccentric_base_result["stable"]):
		push_error("An out-of-kern load was incorrectly marked stable.")
		quit(1)
		return
	if float(eccentric_base_result["minimum_pressure_pa"]) >= 0.0:
		push_error("Out-of-kern load did not produce negative edge pressure.")
		quit(1)
		return

	var safe_base := _base_block("safe_base", Vector3i(0, 0, 0))
	safe_base["dimensions_cells"] = Vector3i(3, 1, 1)
	safe_base["mass_kg"] = 1000.0
	safe_base["bearing_area_m2"] = 3.0
	var light_upper := _base_block("light_upper", Vector3i(2, 1, 0))
	light_upper["mass_kg"] = 300.0
	var safe_result: Dictionary = SolverScript.evaluate([safe_base, light_upper])
	if safe_result.has("error"):
		push_error("Safe eccentric stack returned an error: %s" % str(safe_result["error"]))
		quit(1)
		return
	if not bool(safe_result["blocks"]["safe_base"]["middle_third_ok"]):
		push_error("An in-kern load was incorrectly rejected.")
		quit(1)
		return

	var left_pier := _base_block("left_pier", Vector3i(0, 0, 0))
	var right_pier := _base_block("right_pier", Vector3i(1, 0, 0))
	var cap := _base_block("cap", Vector3i(0, 1, 0))
	cap["dimensions_cells"] = Vector3i(2, 1, 1)
	cap["mass_kg"] = 4400.0
	cap["bearing_area_m2"] = 1.84
	var upper_right := _base_block("upper_right", Vector3i(1, 2, 0))
	var moment_stack: Array[Dictionary] = [left_pier, right_pier, cap, upper_right]
	var moment_result: Dictionary = SolverScript.evaluate(moment_stack)
	if moment_result.has("error"):
		push_error("Moment-conservation stack returned an error: %s" % str(moment_result["error"]))
		quit(1)
		return
	var moment_blocks: Dictionary = moment_result["blocks"]
	var total_force: float = (
		float(moment_blocks["left_pier"]["applied_load_n"])
		+ float(moment_blocks["right_pier"]["applied_load_n"])
	)
	var total_moment: float = (
		float(moment_blocks["left_pier"]["applied_load_n"])
		* float(moment_blocks["left_pier"]["applied_resultant_x_m"])
		+ float(moment_blocks["right_pier"]["applied_load_n"])
		* float(moment_blocks["right_pier"]["applied_resultant_x_m"])
	)
	var expected_force := 11000.0 * 9.80665
	var expected_moment := (
		2200.0 * 9.80665 * 0.5
		+ 2200.0 * 9.80665 * 1.5
		+ 4400.0 * 9.80665 * 1.0
		+ 2200.0 * 9.80665 * 1.5
	)
	if not is_equal_approx(total_force, expected_force):
		push_error("Vertical reaction force was not conserved.")
		quit(1)
		return
	if not is_equal_approx(total_moment, expected_moment):
		push_error("Horizontal first moment was not conserved.")
		quit(1)
		return
	if is_equal_approx(
		float(moment_blocks["left_pier"]["applied_load_n"]),
		float(moment_blocks["right_pier"]["applied_load_n"])
	):
		push_error("Eccentric load did not shift reactions between piers.")
		quit(1)
		return

	var foundation_piers: Array[Dictionary] = [
		{
			"id": "foundation",
			"cell": Vector3i(0, 0, 0),
			"dimensions_cells": Vector3i(4, 1, 4),
			"mass_kg": 2200.0 * 16.0,
			"compressive_strength_pa": 30.0e6,
			"bearing_area_m2": 0.92 * 16.0,
			"joint_efficiency": 0.22
		}
	]
	for pier in [
		{"id": "pier_nw", "cell": Vector3i(0, 1, 0)},
		{"id": "pier_ne", "cell": Vector3i(3, 1, 0)},
		{"id": "pier_sw", "cell": Vector3i(0, 1, 3)},
		{"id": "pier_se", "cell": Vector3i(3, 1, 3)}
	]:
		foundation_piers.append({
			"id": pier["id"],
			"cell": pier["cell"],
			"dimensions_cells": Vector3i(1, 2, 1),
			"mass_kg": 2200.0 * 2.0,
			"compressive_strength_pa": 30.0e6,
			"bearing_area_m2": 0.92,
			"joint_efficiency": 0.22
		})
	var foundation_result: Dictionary = SolverScript.evaluate(foundation_piers)
	if foundation_result.has("error"):
		push_error("Large ground foundation test returned an error.")
		quit(1)
		return
	if (
		not bool(foundation_result["blocks"]["foundation"]["stable"])
		or int(foundation_result["blocks"]["foundation"]["support_count"]) != 0
	):
		push_error("Ground foundation should be stable and directly grounded.")
		quit(1)
		return
	for pier_id in ["pier_nw", "pier_ne", "pier_sw", "pier_se"]:
		var pier_result: Dictionary = foundation_result["blocks"][pier_id]
		if (
			not bool(pier_result["stable"])
			or pier_result["support_ids"] != ["foundation"]
		):
			push_error("Foundation did not support all four pier columns.")
			quit(1)
			return

	print("STRUCTURAL TEST PHASE 3: biaxial contact and friction.")
	var combined_contact := SolverScript.evaluate_combined_contact(
		100000.0, 30000.0, 40000.0, -20000.0, 10000.0, 2.0, 2.0, 0.60
	)
	if combined_contact.has("error") or str(combined_contact["contact_state"]) != "full_compression":
		push_error("Combined biaxial contact should retain full compression.")
		quit(1)
		return
	if (
		not is_equal_approx(float(combined_contact["eccentricity_x_m"]), 0.1)
		or not is_equal_approx(float(combined_contact["eccentricity_z_m"]), 0.2)
		or not is_equal_approx(float(combined_contact["minimum_pressure_pa"]), 2500.0)
		or not is_equal_approx(float(combined_contact["maximum_pressure_pa"]), 47500.0)
	):
		push_error("Combined contact biaxial pressure plane is incorrect.")
		quit(1)
		return
	if (
		not is_equal_approx(float(combined_contact["shear_demand_n"]), 50000.0)
		or not is_equal_approx(float(combined_contact["shear_capacity_n"]), 60000.0)
		or not bool(combined_contact["stable"])
	):
		push_error("Combined contact Coulomb shear capacity is incorrect.")
		quit(1)
		return

	var combined_partial := SolverScript.evaluate_combined_contact(
		100000.0, 0.0, 0.0, 0.0, 100000.0, 2.0, 2.0
	)
	if str(combined_partial["contact_state"]) != "partial_contact_required":
		push_error("Out-of-kern biaxial loading should request partial-contact analysis.")
		quit(1)
		return

	var combined_sliding := SolverScript.evaluate_combined_contact(
		100000.0, 40000.0, 40000.0, 0.0, 0.0, 2.0, 1.0, 0.50
	)
	if bool(combined_sliding["sliding_ok"]) or bool(combined_sliding["stable"]):
		push_error("Combined two-axis shear should fail the tested Coulomb limit.")
		quit(1)
		return

	var combined_open := SolverScript.evaluate_combined_contact(
		0.0, 1000.0, 500.0, 0.0, 0.0, 2.0, 1.0
	)
	if str(combined_open["contact_state"]) != "open" or float(combined_open["shear_capacity_n"]) != 0.0:
		push_error("Non-compressive combined contact should have zero shear capacity.")
		quit(1)
		return

	print("STRUCTURAL TEST PHASE 4: multi-block lateral equilibrium.")
	var two_block_lateral := SolverScript.evaluate_two_block_lateral_system(
		2.0, 3.0, 2.0, 100000.0,
		2.0, 2.0, 2.0, 200000.0,
		50000.0, 0.0, 1.0
	)
	if (
		two_block_lateral.has("error")
		or not bool(two_block_lateral["horizontal_force_conserved"])
		or not bool(two_block_lateral["vertical_force_conserved"])
		or not bool(two_block_lateral["stable"])
	):
		push_error("Two-block lateral system should conserve the load path and remain stable.")
		quit(1)
		return
	if (
		not is_equal_approx(
			float(two_block_lateral["interface_contact"]["eccentricity_x_m"]), 0.25
		)
		or not is_equal_approx(
			float(two_block_lateral["footing_contact"]["eccentricity_x_m"]), 0.50
		)
	):
		push_error("Two-block overturning moment was not accumulated down the stack.")
		quit(1)
		return

	var two_block_slide := SolverScript.evaluate_two_block_lateral_system(
		2.0, 2.0, 2.0, 100000.0,
		2.0, 2.0, 2.0, 50000.0,
		40000.0, 0.0, 1.0,
		0.0, 0.0, 0.30
	)
	if bool(two_block_slide["interface_contact"]["sliding_ok"]):
		push_error("Two-block system should detect inadequate interface friction.")
		quit(1)
		return

	var two_block_overturn := SolverScript.evaluate_two_block_lateral_system(
		2.0, 2.0, 2.0, 100000.0,
		2.0, 2.0, 2.0, 200000.0,
		50000.0, 0.0, 1.0
	)
	if (
		not bool(two_block_overturn["interface_contact"]["stable"])
		or str(two_block_overturn["footing_contact"]["contact_state"]) != "partial_contact_required"
		or bool(two_block_overturn["stable"])
	):
		push_error("Two-block system should distinguish interface stability from footing overturning.")
		quit(1)
		return

	var invalid_two_block := SolverScript.evaluate_two_block_lateral_system(
		2.0, 2.0, 2.0, 100000.0,
		2.0, 2.0, 2.0, 200000.0,
		10000.0, 0.0, 2.1
	)
	if not invalid_two_block.has("error"):
		push_error("Two-block system should reject a load application point outside the upper block.")
		quit(1)
		return

	print("STRUCTURAL TEST PHASE 5: rigid-block rocking thresholds.")
	var rigid_stable := SolverScript.evaluate_rigid_block_stability(
		100000.0, 2.0, 2.0, 3.0, 10000.0, 5000.0, 1.0, 0.0, 0.0, 0.60
	)
	if (
		not is_equal_approx(float(rigid_stable["rocking_interaction"]), 0.15)
		or str(rigid_stable["rocking_state"]) != "no_rocking"
		or not bool(rigid_stable["sliding_ok"])
		or not bool(rigid_stable["stable"])
	):
		push_error("Rigid-block combined rocking/sliding safe case failed.")
		quit(1)
		return

	var rigid_on_edge := SolverScript.evaluate_rigid_block_stability(
		100000.0, 2.0, 2.0, 2.0, 50000.0, 0.0, 2.0
	)
	if (
		str(rigid_on_edge["rocking_state"]) != "incipient_rocking"
		or bool(rigid_on_edge["rocking_ok"])
	):
		push_error("Rigid-block solver should detect incipient rocking at the footprint edge.")
		quit(1)
		return

	var rigid_biaxial := SolverScript.evaluate_rigid_block_stability(
		100000.0, 2.0, 2.0, 2.0, 60000.0, 60000.0, 1.0
	)
	if (
		str(rigid_biaxial["rocking_state"]) != "overturning"
		or bool(rigid_biaxial["stable"])
	):
		push_error("Rigid-block biaxial rocking interaction should fail.")
		quit(1)
		return

	var rigid_slide := SolverScript.evaluate_rigid_block_stability(
		100000.0, 4.0, 3.0, 2.0, 50000.0, 0.0, 0.25,
		0.0, 0.0, 0.30
	)
	if bool(rigid_slide["rocking_ok"]) and bool(rigid_slide["sliding_ok"]):
		push_error("Rigid-block solver should detect sliding below the Coulomb threshold.")
		quit(1)
		return

	print("STRUCTURAL TEST PHASE 6: lateral masonry column.")
	var lateral_courses: Array[Dictionary] = [
		{
			"height_m": 2.0, "width_m": 3.0, "depth_m": 2.0,
			"weight_n": 100000.0
		},
		{
			"height_m": 2.0, "width_m": 2.0, "depth_m": 2.0,
			"weight_n": 100000.0,
			"lateral_force_z_n": 5000.0,
			"load_height_m": 0.5
		},
		{
			"height_m": 2.0, "width_m": 2.0, "depth_m": 2.0,
			"weight_n": 100000.0,
			"lateral_force_x_n": 10000.0,
			"load_height_m": 1.0
		}
	]
	var lateral_column := SolverScript.evaluate_lateral_masonry_column(lateral_courses)
	if (
		lateral_column.has("error")
		or int(lateral_column["course_count"]) != 3
		or int(lateral_column["joint_count"]) != 2
	):
		push_error("Three-course lateral column did not return two interfaces.")
		quit(1)
		return
	var lateral_top_joint: Dictionary = lateral_column["joint_results"][0]
	var lateral_lower_joint: Dictionary = lateral_column["joint_results"][1]
	if (
		not is_equal_approx(float(lateral_top_joint["moment_z_nm"]), 10000.0)
		or not is_equal_approx(float(lateral_lower_joint["moment_x_nm"]), -2500.0)
		or not is_equal_approx(float(lateral_lower_joint["moment_z_nm"]), 30000.0)
	):
		push_error("Three-course lateral moments were not accumulated at the correct lever arms.")
		quit(1)
		return
	if (
		not is_equal_approx(float(lateral_column["base_overturning_moment_x_nm"]), -12500.0)
		or not is_equal_approx(float(lateral_column["base_overturning_moment_z_nm"]), 50000.0)
		or not bool(lateral_column["all_horizontal_forces_conserved"])
		or not bool(lateral_column["stable"])
	):
		push_error("Three-course lateral footing resultants were not conserved.")
		quit(1)
		return

	var lateral_sliding_courses: Array[Dictionary] = [
		{
			"height_m": 2.0, "width_m": 2.0, "depth_m": 2.0,
			"weight_n": 100000.0
		},
		{
			"height_m": 2.0, "width_m": 2.0, "depth_m": 2.0,
			"weight_n": 50000.0, "lateral_force_x_n": 40000.0,
			"load_height_m": 1.0
		}
	]
	var lateral_sliding := SolverScript.evaluate_lateral_masonry_column(
		lateral_sliding_courses, 0.30
	)
	if bool(lateral_sliding["joint_results"][0]["contact"]["sliding_ok"]):
		push_error("Lateral masonry column should detect upper-joint sliding.")
		quit(1)
		return

	print("STRUCTURAL TEST PHASE 7: rocking time integration.")
	var rocking_rest := SolverScript.simulate_rigid_block_rocking(
		1000.0, 2.0, 2.0, 4000.0, 2.0, 0.0, 0.0, 0.0, 0.0,
		9.80665, 0.001, 0.2
	)
	if str(rocking_rest["state"]) != "resting" or float(rocking_rest["maximum_angle_rad"]) != 0.0:
		push_error("Subcritical lateral force should leave the block at rest.")
		quit(1)
		return

	var rocking_start := SolverScript.simulate_rigid_block_rocking(
		1000.0, 2.0, 2.0, 6000.0, 2.0, 0.0, 0.0, 0.0, 0.0,
		9.80665, 0.001, 0.2
	)
	if str(rocking_start["state"]) != "rocking" or float(rocking_start["maximum_angle_rad"]) <= 0.0:
		push_error("Suprathreshold lateral force should initiate rocking.")
		quit(1)
		return

	var rocking_return := SolverScript.simulate_rigid_block_rocking(
		100.0, 1.0, 2.0, 0.0, -1.0, 0.0, 0.0, 0.8, 0.0,
		9.80665, 0.0005, 2.0
	)
	if str(rocking_return["state"]) != "returned_to_base" or not bool(rocking_return["stable"]):
		push_error("Subcritical free-rocking energy should return the block to the ground.")
		quit(1)
		return

	var rocking_tip := SolverScript.simulate_rigid_block_rocking(
		100.0, 1.0, 2.0, 0.0, -1.0, 0.0, 0.0, 1.5, 0.0,
		9.80665, 0.0005, 2.0
	)
	if (
		str(rocking_tip["state"]) != "overturning"
		or float(rocking_tip["maximum_angle_rad"]) < float(rocking_tip["critical_angle_rad"])
	):
		push_error("Supercritical initial rotational energy should overturn the block.")
		quit(1)
		return

	print("STRUCTURAL TEST PHASE 8: alternating-pivot impact integration.")
	var pivot_switching := SolverScript.simulate_rigid_block_pivot_switching(
		100.0, 1.0, 2.0, 0.0, -1.0, 0.0, 0.0, 0.8,
		1, -1.0, 0.0, 0.005, 9.80665, 0.001, 5.0
	)
	if (
		str(pivot_switching["state"]) != "settled"
		or int(pivot_switching["impact_count"]) <= 1
		or int(pivot_switching["pivot_switch_count"]) != int(pivot_switching["impact_count"])
		or not is_equal_approx(float(pivot_switching["impact_restitution"]), 0.70)
		or absf(float(pivot_switching["energy_balance_residual_j"])) >= 2.0
	):
		push_error("Alternating-pivot rocking restitution or energy balance failed.")
		quit(1)
		return

	var pivot_inelastic := SolverScript.simulate_rigid_block_pivot_switching(
		100.0, 1.0, 2.0, 0.0, -1.0, 0.0, 0.0, 0.8,
		1, 0.0, 0.0, 0.005, 9.80665, 0.001, 3.0
	)
	if str(pivot_inelastic["state"]) != "settled" or int(pivot_inelastic["impact_count"]) != 1:
		push_error("Zero-restitution landing should settle at the first impact.")
		quit(1)
		return



	print("STRUCTURAL TEST PHASE 9: bonded masonry stack rocking.")
	var bonded_courses: Array[Dictionary] = [
		{"height_m": 1.0, "width_m": 1.0, "depth_m": 1.0, "weight_n": 10000.0},
		{"height_m": 1.0, "width_m": 1.0, "depth_m": 1.0, "weight_n": 5000.0, "lateral_force_x_n": 1000.0}
	]
	var bonded_stack := SolverScript.simulate_bonded_masonry_stack_rocking(
		bonded_courses, 0.0, 0.4, 1, -1.0, 0.0, 0.005,
		0.60, 0.0, 20000000.0, 9.80665, 0.0001, 5.0
	)
	print(
		"BONDED STACK METRICS | energy=%.6f J | force=%.9f N | moment=%.9f N*m"
		% [
			float(bonded_stack["energy_balance_residual_j"]),
			float(bonded_stack["maximum_interface_force_residual_n"]),
			float(bonded_stack["maximum_interface_moment_residual_nm"])
		]
	)
	if (
		int(bonded_stack["course_count"]) != 2
		or bonded_stack["joint_results"].size() != 1
		or not is_equal_approx(float(bonded_stack["joint_results"][0]["normal_force_n"]), 5000.0)
		or not is_equal_approx(float(bonded_stack["joint_results"][0]["shear_x_n"]), 1000.0)
		or not is_equal_approx(float(bonded_stack["joint_results"][0]["moment_z_nm"]), 500.0)
		or not bool(bonded_stack["interface_equilibrium_ok"])
		or not bool(bonded_stack["all_interfaces_stable"])
		or float(bonded_stack["maximum_interface_force_residual_n"]) >= 0.000001
		or float(bonded_stack["maximum_interface_moment_residual_nm"]) >= 0.000001
		or absf(float(bonded_stack["energy_balance_residual_j"])) >= 2.0
	):
		push_error("Bonded masonry stack joint equilibrium or rocking energy check failed.")
		quit(1)
		return

	print("STRUCTURAL TEST PHASE 10: two-block impact impulse.")
	var impact := SolverScript.evaluate_block_impact(
		2.0, 2.0, Vector2(3.0, 0.0), Vector2.ZERO, Vector2.RIGHT, 0.5
	)
	if (
		str(impact["state"]) != "impact"
		or not is_equal_approx(float(impact["normal_impulse_n_s"]), 4.5)
		or not is_equal_approx(float(impact["velocity_a_after_m_s"].x), 0.75)
		or not is_equal_approx(float(impact["velocity_b_after_m_s"].x), 2.25)
		or float(impact["momentum_residual_kg_m_s"]) > 0.000001
		or not is_equal_approx(float(impact["kinetic_energy_loss_j"]), 3.375)
	):
		push_error("Two-block impact impulse or conservation check failed.")
		quit(1)
		return
	var separating := SolverScript.evaluate_block_impact(
		2.0, 5.0, Vector2(-1.0, 0.0), Vector2(2.0, 0.0), Vector2.RIGHT, 0.5
	)
	if str(separating["state"]) != "separating" or not is_zero_approx(float(separating["normal_impulse_n_s"])):
		push_error("Separating blocks must not receive an impulse.")
		quit(1)
		return
	var invalid := SolverScript.evaluate_block_impact(
		1.0, 1.0, Vector2.RIGHT, Vector2.ZERO, Vector2.ZERO, 0.5
	)
	if not invalid.has("error"):
		push_error("Impact solver must reject a zero-length contact normal.")
		quit(1)
		return

	print("Medieval Forge GDScript structural, rocking and impact tests passed.")
	quit(0)
