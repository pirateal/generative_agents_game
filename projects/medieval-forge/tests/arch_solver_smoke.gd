extends SceneTree

const ArchSolverScript = preload("res://scripts/structural/arch_solver.gd")
const ArchAssemblyScript = preload("res://scripts/building/arch_assembly.gd")


func _uniform_weights(count: int, weight_n: float) -> Array[float]:
	var weights: Array[float] = []
	for _i in range(count):
		weights.append(weight_n)
	return weights


func _initialize() -> void:

	var arch_build: Dictionary = ArchAssemblyScript.build_arch(
		10.0, 3.0, 0.8, 20, 1.0, "sandstone"
	)
	if arch_build.has("error"):
		push_error("Arch mesh generation failed: %s" % str(arch_build["error"]))
		quit(1)
		return
	var arch_node: Node3D = arch_build["assembly"]
	if int(arch_build["voussoir_count"]) != 20 or arch_node.get_child_count() != 23:
		push_error("Arch assembly should contain 20 voussoirs, two abutments and one thrust overlay.")
		quit(1)
		return
	var overlay: Node3D = arch_node.get_node("ThrustLineOverlay")
	if overlay.get_child_count() != 20:
		push_error("Thrust overlay should contain one segment per arch interval.")
		quit(1)
		return
	var first_segment := overlay.get_child(0) as MeshInstance3D
	if first_segment == null or first_segment.mesh == null:
		push_error("Thrust overlay segment has no renderable mesh.")
		quit(1)
		return

	var configured_arch: Dictionary = ArchAssemblyScript.build_arch(
		12.0, 3.6, 0.8, 24, 1.0, "granite", 4.0, 1.0, 0.60
	)
	if configured_arch.has("error"):
		push_error("Configurable granite arch was rejected: %s" % str(configured_arch["error"]))
		quit(1)
		return
	var configured_node: Node3D = configured_arch["assembly"]
	if (
		not is_equal_approx(float(configured_node.get_meta("span_m")), 12.0)
		or not is_equal_approx(float(configured_node.get_meta("rise_m")), 3.6)
		or not is_equal_approx(float(configured_node.get_meta("abutment_width_m")), 4.0)
	):
		push_error("Configurable arch dimensions were not preserved.")
		quit(1)
		return
	var configured_overlay: Node3D = configured_node.get_node("ThrustLineOverlay")
	if configured_overlay.get_child_count() != 24:
		push_error("Configured arch thrust overlay should contain 24 segments.")
		quit(1)
		return

	var profiles: Array[String] = ["parabolic", "pointed", "segmental", "round"]
	for arch_profile in profiles:
		var profile_result: Dictionary = ArchSolverScript.evaluate(
			10.0, 3.0, 2.0, _uniform_weights(20, 100.0), [], arch_profile
		)
		if profile_result.has("error"):
			push_error("Arch profile %s returned an error: %s" % [arch_profile, str(profile_result["error"])])
			quit(1)
			return
		if str(profile_result["arch_profile"]) != arch_profile:
			push_error("Arch solver did not retain the requested profile.")
			quit(1)
			return
		if not is_equal_approx(
			float(profile_result["left_vertical_reaction_n"])
			+ float(profile_result["right_vertical_reaction_n"]),
			float(profile_result["total_vertical_load_n"])
		):
			push_error("Profile %s did not conserve vertical reactions." % arch_profile)
			quit(1)
			return
		var profile_build: Dictionary = ArchAssemblyScript.build_arch(
			10.0, 5.0, 4.0, 20, 1.0, "sandstone", 6.0, 1.0, 0.60, arch_profile
		)
		if profile_build.has("error"):
			push_error("Profile %s assembly rejected: %s" % [arch_profile, str(profile_build["error"])])
			quit(1)
			return
		var profile_node: Node3D = profile_build["assembly"]
		if str(profile_node.get_meta("arch_profile")) != arch_profile:
			push_error("Arch assembly did not retain profile metadata.")
			quit(1)
			return
		var profile_overlay: Node3D = profile_node.get_node("ThrustLineOverlay")
		if profile_overlay.get_child_count() != 20:
			push_error("Profile %s thrust overlay was not generated." % arch_profile)
			quit(1)
			return

	var joint_pass := ArchSolverScript.evaluate_masonry_joint_contact(
		100000.0, 30000.0, 10000.0, 2.0, 1.0, 0.60
	)
	if joint_pass.has("error") or not bool(joint_pass["stable"]):
		push_error("Full-contact masonry joint should pass the tested friction check.")
		quit(1)
		return
	if str(joint_pass["contact_state"]) != "full_compression":
		push_error("Masonry joint full-contact state was not detected.")
		quit(1)
		return
	if not is_equal_approx(float(joint_pass["maximum_pressure_pa"]), 65000.0):
		push_error("Masonry joint maximum pressure is incorrect.")
		quit(1)
		return

	var joint_slide := ArchSolverScript.evaluate_masonry_joint_contact(
		100000.0, 70000.0, 40000.0, 2.0, 1.0, 0.50, 1000.0
	)
	if joint_slide.has("error") or str(joint_slide["contact_state"]) != "partial_compression":
		push_error("Masonry joint partial-contact state was not detected.")
		quit(1)
		return
	if bool(joint_slide["sliding_ok"]) or bool(joint_slide["stable"]):
		push_error("Overloaded masonry joint should fail the Coulomb sliding check.")
		quit(1)
		return

	var joint_cohesion := ArchSolverScript.evaluate_masonry_joint_contact(
		100000.0, 70000.0, 0.0, 2.0, 1.0, 0.50, 10000.0
	)
	if not bool(joint_cohesion["sliding_ok"]):
		push_error("Joint cohesion should contribute to shear capacity.")
		quit(1)
		return

	var joint_open := ArchSolverScript.evaluate_masonry_joint_contact(
		0.0, 1000.0, 0.0, 2.0, 1.0
	)
	if (
		str(joint_open["contact_state"]) != "open"
		or joint_open["maximum_pressure_pa"] != null
		or not is_equal_approx(float(joint_open["sliding_safety_factor"]), 0.0)
		or bool(joint_open["stable"])
	):
		push_error("Non-compressive joint should be classified as open.")
		quit(1)
		return

	var joint_open_no_shear := ArchSolverScript.evaluate_masonry_joint_contact(
		0.0, 0.0, 0.0, 2.0, 1.0
	)
	if (
		joint_open_no_shear["sliding_safety_factor"] != null
		or not bool(joint_open_no_shear["sliding_ok"])
	):
		push_error("Open joint with zero shear should report no shear demand.")
		quit(1)
		return

	var joint_no_contact := ArchSolverScript.evaluate_masonry_joint_contact(
		100000.0, 0.0, 100000.0, 2.0, 1.0
	)
	if (
		str(joint_no_contact["contact_state"]) != "no_static_contact"
		or joint_no_contact["maximum_pressure_pa"] != null
	):
		push_error("Joint resultant outside the face should lose static contact.")
		quit(1)
		return

	var full_bearing := ArchSolverScript.evaluate_foundation_bearing(
		100000.0, 10000.0, 2.0, 1.0
	)
	if full_bearing.has("error") or str(full_bearing["contact_state"]) != "full_compression":
		push_error("Full-compression footing bearing calculation failed.")
		quit(1)
		return
	if not is_equal_approx(float(full_bearing["minimum_pressure_pa"]), 35000.0):
		push_error("Full-compression minimum pressure is incorrect.")
		quit(1)
		return

	var partial_bearing := ArchSolverScript.evaluate_foundation_bearing(
		100000.0, 40000.0, 2.0, 1.0
	)
	if partial_bearing.has("error") or str(partial_bearing["contact_state"]) != "partial_compression":
		push_error("Partial-compression footing contact was not detected.")
		quit(1)
		return
	if not is_equal_approx(float(partial_bearing["contact_width_m"]), 1.8):
		push_error("Triangular footing contact width is incorrect.")
		quit(1)
		return

	var lost_contact := ArchSolverScript.evaluate_foundation_bearing(
		100000.0, 100000.0, 2.0, 1.0
	)
	if (
		lost_contact.has("error")
		or lost_contact["maximum_pressure_pa"] != null
		or bool(lost_contact["stable"])
	):
		push_error("Footing resultant outside the base should fail contact equilibrium.")
		quit(1)
		return

	var bearing_capacity_failure := ArchSolverScript.evaluate_foundation_bearing(
		100000.0, 0.0, 2.0, 1.0, 40000.0
	)
	if bool(bearing_capacity_failure["stable"]):
		push_error("Footing above the allowable bearing pressure should fail.")
		quit(1)
		return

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


	var arch_loads := _uniform_weights(20, 2200.0 * 0.4 * 9.80665)
	var default_arch := ArchSolverScript.evaluate(10.0, 3.0, 0.8, arch_loads)
	if default_arch.has("error"):
		push_error("Default abutment arch reference failed.")
		quit(1)
		return
	var narrow_abutment := ArchSolverScript.evaluate_abutment(
		float(default_arch["left_vertical_reaction_n"]),
		float(default_arch["horizontal_abutment_thrust_n"]),
		1.0, 1.0, 1.0, 2200.0, 0.60, 1.0
	)
	if narrow_abutment.has("error"):
		push_error("Narrow abutment check returned an error.")
		quit(1)
		return
	if bool(narrow_abutment["stable"]):
		push_error("A one-metre abutment should fail the current sliding/overturning check.")
		quit(1)
		return

	var wide_abutment := ArchSolverScript.evaluate_abutment(
		float(default_arch["left_vertical_reaction_n"]),
		float(default_arch["horizontal_abutment_thrust_n"]),
		3.0, 1.0, 1.0, 2200.0, 0.60, 1.0
	)
	if wide_abutment.has("error") or not bool(wide_abutment["stable"]):
		push_error("A three-metre abutment should pass the current basic stability check.")
		quit(1)
		return

	var rejected_arch := ArchAssemblyScript.build_arch(
		10.0, 3.0, 0.8, 20, 1.0, "sandstone", 1.0
	)
	if not rejected_arch.has("error"):
		push_error("Arch builder should reject undersized one-metre abutments.")
		quit(1)
		return

	var supported_arch := ArchAssemblyScript.build_arch(
		10.0, 3.0, 0.8, 20, 1.0, "sandstone", 3.0
	)
	if supported_arch.has("error"):
		push_error("Arch builder should accept the tested three-metre abutments.")
		quit(1)
		return
	var assembly_node: Node3D = supported_arch["assembly"]
	if not is_equal_approx(float(assembly_node.get_meta("abutment_width_m")), 3.0):
		push_error("Arch assembly did not retain its abutment width.")
		quit(1)
		return

	var two_courses: Array[Dictionary] = [
		{"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0, "weight_n": 10000.0},
		{
			"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0,
			"weight_n": 10000.0, "vertical_load_n": 20000.0
		}
	]
	var two_course_result: Dictionary = ArchSolverScript.evaluate_masonry_stack(two_courses)
	if two_course_result.has("error") or int(two_course_result["joint_count"]) != 1:
		push_error("Two-course masonry stack did not return one valid interface.")
		quit(1)
		return
	var two_course_joint: Dictionary = two_course_result["joints"][0]
	if not is_equal_approx(float(two_course_joint["normal_force_n"]), 30000.0):
		push_error("Two-course stack vertical resultant is incorrect.")
		quit(1)
		return
	if not bool(two_course_result["stable"]):
		push_error("Centred two-course stack should pass its interface check.")
		quit(1)
		return

	var three_courses: Array[Dictionary] = [
		{"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0, "weight_n": 10000.0},
		{"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0, "weight_n": 10000.0},
		{
			"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0,
			"weight_n": 10000.0, "lateral_load_n": 1000.0,
			"lateral_load_height_m": 1.0
		}
	]
	var three_course_result: Dictionary = ArchSolverScript.evaluate_masonry_stack(three_courses)
	if three_course_result.has("error") or int(three_course_result["joint_count"]) != 2:
		push_error("Three-course masonry stack did not return two interfaces.")
		quit(1)
		return
	var lower_stack_joint: Dictionary = three_course_result["joints"][0]
	var upper_stack_joint: Dictionary = three_course_result["joints"][1]
	if (
		not is_equal_approx(float(lower_stack_joint["normal_force_n"]), 20000.0)
		or not is_equal_approx(float(lower_stack_joint["moment_nm"]), 3000.0)
		or not is_equal_approx(float(upper_stack_joint["moment_nm"]), 1000.0)
	):
		push_error("Three-course stack did not accumulate forces and moments down the stack.")
		quit(1)
		return

	var eccentric_courses: Array[Dictionary] = [
		{"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0, "weight_n": 10000.0},
		{
			"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0,
			"weight_n": 20000.0, "vertical_load_n": 100000.0,
			"vertical_load_eccentricity_m": 0.60
		}
	]
	var eccentric_stack: Dictionary = ArchSolverScript.evaluate_masonry_stack(eccentric_courses)
	var eccentric_contact: Dictionary = eccentric_stack["joints"][0]["contact"]
	if (
		str(eccentric_contact["contact_state"]) != "partial_compression"
		or not bool(eccentric_contact["stable"])
	):
		push_error("Eccentric masonry stack did not detect partial compression.")
		quit(1)
		return

	var sliding_courses: Array[Dictionary] = [
		{"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0, "weight_n": 10000.0},
		{
			"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0,
			"weight_n": 10000.0, "lateral_load_n": 10000.0,
			"lateral_load_height_m": 0.10
		}
	]
	var sliding_stack: Dictionary = ArchSolverScript.evaluate_masonry_stack(
		sliding_courses, 0.30
	)
	var sliding_contact: Dictionary = sliding_stack["joints"][0]["contact"]
	if bool(sliding_contact["sliding_ok"]) or bool(sliding_stack["stable"]):
		push_error("Masonry stack should fail when inter-course friction is exceeded.")
		quit(1)
		return

	var invalid_stack: Dictionary = ArchSolverScript.evaluate_masonry_stack([
		{"height_m": 2.0, "width_m": 2.0, "depth_m": 1.0, "weight_n": 1000.0}
	])
	if not invalid_stack.has("error"):
		push_error("Masonry stack should reject a single course.")
		quit(1)
		return

	print("Medieval Forge GDScript arch thrust-line and abutment tests passed.")
	quit(0)
