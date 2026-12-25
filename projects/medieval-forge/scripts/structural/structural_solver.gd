extends RefCounted
class_name StructuralSolver

# Grid-aligned masonry gravity solver with multiple supports and compression-only
# bearing pressure. This is a gameplay model; it does not solve lateral loads,
# shear, bending, friction, arch thrust, or dynamic collapse.

static func evaluate_combined_contact(
	normal_force_n: float,
	shear_x_n: float,
	shear_z_n: float,
	moment_x_nm: float,
	moment_z_nm: float,
	width_m: float,
	depth_m: float,
	friction_coefficient: float = 0.60,
	cohesion_pa: float = 0.0,
	compressive_strength_pa: float = 20000000.0
) -> Dictionary:
	if (
		width_m <= 0.0 or depth_m <= 0.0
		or friction_coefficient < 0.0 or cohesion_pa < 0.0
		or compressive_strength_pa <= 0.0
	):
		return {"error": "Combined-contact dimensions and material parameters are invalid."}
	var shear_demand: float = Vector2(shear_x_n, shear_z_n).length()
	var area: float = width_m * depth_m
	if normal_force_n <= 0.0:
		return {
			"contact_state": "open",
			"normal_force_n": normal_force_n,
			"shear_x_n": shear_x_n,
			"shear_z_n": shear_z_n,
			"shear_demand_n": shear_demand,
			"moment_x_nm": moment_x_nm,
			"moment_z_nm": moment_z_nm,
			"eccentricity_x_m": null,
			"eccentricity_z_m": null,
			"minimum_pressure_pa": null,
			"maximum_pressure_pa": null,
			"friction_capacity_n": 0.0,
			"cohesion_capacity_n": 0.0,
			"shear_capacity_n": 0.0,
			"sliding_safety_factor": 0.0 if shear_demand > 0.0 else null,
			"bearing_ok": false,
			"sliding_ok": is_zero_approx(shear_demand),
			"stable": false
		}

	var centre_x: float = width_m * 0.5
	var centre_z: float = depth_m * 0.5
	var eccentricity_x: float = moment_z_nm / normal_force_n
	var eccentricity_z: float = -moment_x_nm / normal_force_n
	var mean_pressure: float = normal_force_n / area
	var gradient_x: float = 12.0 * normal_force_n * eccentricity_x / (area * width_m * width_m)
	var gradient_z: float = 12.0 * normal_force_n * eccentricity_z / (area * depth_m * depth_m)
	var edge_delta: float = absf(gradient_x) * width_m * 0.5 + absf(gradient_z) * depth_m * 0.5
	var minimum_pressure: float = mean_pressure - edge_delta
	var maximum_pressure: float = mean_pressure + edge_delta
	var middle_third_ok: bool = minimum_pressure >= -0.00000001
	var contact_state: String = "full_compression" if middle_third_ok else "partial_contact_required"
	var bearing_ok: bool = middle_third_ok and maximum_pressure <= compressive_strength_pa
	var friction_capacity: float = friction_coefficient * normal_force_n
	var cohesion_capacity: float = cohesion_pa * area
	var shear_capacity: float = friction_capacity + cohesion_capacity
	var sliding_factor: Variant = null if is_zero_approx(shear_demand) else shear_capacity / shear_demand
	var sliding_ok: bool = (
		true if is_zero_approx(shear_demand) else float(sliding_factor) >= 1.0
	)
	return {
		"contact_state": contact_state,
		"normal_force_n": normal_force_n,
		"shear_x_n": shear_x_n,
		"shear_z_n": shear_z_n,
		"shear_demand_n": shear_demand,
		"moment_x_nm": moment_x_nm,
		"moment_z_nm": moment_z_nm,
		"eccentricity_x_m": eccentricity_x,
		"eccentricity_z_m": eccentricity_z,
		"mean_pressure_pa": mean_pressure,
		"pressure_gradient_x_pa_per_m": gradient_x,
		"pressure_gradient_z_pa_per_m": gradient_z,
		"minimum_pressure_pa": minimum_pressure,
		"maximum_pressure_pa": maximum_pressure,
		"friction_coefficient": friction_coefficient,
		"friction_capacity_n": friction_capacity,
		"cohesion_pa": cohesion_pa,
		"cohesion_capacity_n": cohesion_capacity,
		"shear_capacity_n": shear_capacity,
		"sliding_safety_factor": sliding_factor,
		"compressive_strength_pa": compressive_strength_pa,
		"middle_third_ok": middle_third_ok,
		"bearing_ok": bearing_ok,
		"sliding_ok": sliding_ok,
		"stable": bearing_ok and sliding_ok
	}


static func evaluate_two_block_lateral_system(
	lower_height_m: float,
	lower_width_m: float,
	lower_depth_m: float,
	lower_weight_n: float,
	upper_height_m: float,
	upper_width_m: float,
	upper_depth_m: float,
	upper_weight_n: float,
	lateral_force_x_n: float = 0.0,
	lateral_force_z_n: float = 0.0,
	lateral_load_height_m: float = -1.0,
	applied_moment_x_nm: float = 0.0,
	applied_moment_z_nm: float = 0.0,
	friction_coefficient: float = 0.60,
	cohesion_pa: float = 0.0,
	compressive_strength_pa: float = 20000000.0
) -> Dictionary:
	if (
		minf(minf(minf(lower_height_m, lower_width_m), minf(lower_depth_m, upper_height_m)), minf(upper_width_m, upper_depth_m)) <= 0.0
		or lower_weight_n <= 0.0 or upper_weight_n <= 0.0
	):
		return {"error": "Two-block geometry and weights must be positive."}
	var load_height: float = (
		upper_height_m * 0.5 if lateral_load_height_m < 0.0
		else lateral_load_height_m
	)
	if load_height < 0.0 or load_height > upper_height_m:
		return {"error": "Lateral load height must lie within the upper block."}
	if friction_coefficient < 0.0 or cohesion_pa < 0.0 or compressive_strength_pa <= 0.0:
		return {"error": "Two-block contact material parameters are invalid."}

	var interface_width: float = minf(lower_width_m, upper_width_m)
	var interface_depth: float = minf(lower_depth_m, upper_depth_m)
	var interface_moment_x: float = applied_moment_x_nm - lateral_force_z_n * load_height
	var interface_moment_z: float = applied_moment_z_nm + lateral_force_x_n * load_height
	var interface_contact: Dictionary = evaluate_combined_contact(
		upper_weight_n, lateral_force_x_n, lateral_force_z_n,
		interface_moment_x, interface_moment_z,
		interface_width, interface_depth,
		friction_coefficient, cohesion_pa, compressive_strength_pa
	)
	if interface_contact.has("error"):
		return interface_contact

	var total_weight: float = lower_weight_n + upper_weight_n
	var total_height: float = lower_height_m + load_height
	var base_moment_x: float = applied_moment_x_nm - lateral_force_z_n * total_height
	var base_moment_z: float = applied_moment_z_nm + lateral_force_x_n * total_height
	var footing_contact: Dictionary = evaluate_combined_contact(
		total_weight, lateral_force_x_n, lateral_force_z_n,
		base_moment_x, base_moment_z,
		lower_width_m, lower_depth_m,
		friction_coefficient, cohesion_pa, compressive_strength_pa
	)
	if footing_contact.has("error"):
		return footing_contact

	return {
		"lower_weight_n": lower_weight_n,
		"upper_weight_n": upper_weight_n,
		"total_vertical_reaction_n": total_weight,
		"lateral_force_x_n": lateral_force_x_n,
		"lateral_force_z_n": lateral_force_z_n,
		"lateral_load_height_m": load_height,
		"total_height_to_load_m": total_height,
		"interface_contact": interface_contact,
		"footing_contact": footing_contact,
		"horizontal_force_conserved": (
			is_equal_approx(
				float(interface_contact["shear_x_n"]),
				float(footing_contact["shear_x_n"])
			)
			and is_equal_approx(
				float(interface_contact["shear_z_n"]),
				float(footing_contact["shear_z_n"])
			)
		),
		"vertical_force_conserved": is_equal_approx(
			total_weight, lower_weight_n + upper_weight_n
		),
		"stable": bool(interface_contact["stable"] and footing_contact["stable"]),
		"scope": "Centred two-block static system; no displacement, rocking history or nonlinear partial-contact redistribution."
	}


static func evaluate_rigid_block_stability(
	weight_n: float,
	width_m: float,
	depth_m: float,
	height_m: float,
	shear_x_n: float = 0.0,
	shear_z_n: float = 0.0,
	load_height_m: float = -1.0,
	applied_moment_x_nm: float = 0.0,
	applied_moment_z_nm: float = 0.0,
	friction_coefficient: float = 0.60,
	cohesion_pa: float = 0.0
) -> Dictionary:
	if minf(minf(weight_n, width_m), minf(depth_m, height_m)) <= 0.0:
		return {"error": "Rigid-block weight and geometry must be positive."}
	var applied_height: float = height_m * 0.5 if load_height_m < 0.0 else load_height_m
	if applied_height < 0.0 or applied_height > height_m:
		return {"error": "Load height must lie within the block."}
	if friction_coefficient < 0.0 or cohesion_pa < 0.0:
		return {"error": "Friction and cohesion must be non-negative."}

	var moment_x: float = applied_moment_x_nm - shear_z_n * applied_height
	var moment_z: float = applied_moment_z_nm + shear_x_n * applied_height
	var restoring_moment_x: float = weight_n * depth_m * 0.5
	var restoring_moment_z: float = weight_n * width_m * 0.5
	var rocking_ratio_x: float = absf(moment_x) / restoring_moment_x
	var rocking_ratio_z: float = absf(moment_z) / restoring_moment_z
	var rocking_interaction: float = rocking_ratio_x + rocking_ratio_z
	var rocking_margin: float = 1.0 - rocking_interaction
	var rocking_onset: bool = rocking_interaction >= 1.0
	var rocking_ok: bool = not rocking_onset

	var shear_demand: float = Vector2(shear_x_n, shear_z_n).length()
	var contact_area: float = width_m * depth_m
	var friction_capacity: float = friction_coefficient * weight_n
	var cohesion_capacity: float = cohesion_pa * contact_area
	var sliding_capacity: float = friction_capacity + cohesion_capacity
	var sliding_factor: Variant = null if is_zero_approx(shear_demand) else sliding_capacity / shear_demand
	var sliding_ok: bool = (
		true if is_zero_approx(shear_demand) else float(sliding_factor) >= 1.0
	)
	var rocking_state: String = "overturning" if rocking_interaction > 1.0 else (
		"incipient_rocking" if rocking_onset else "no_rocking"
	)
	var rocking_sf: Variant = null if is_zero_approx(rocking_interaction) else 1.0 / rocking_interaction
	return {
		"weight_n": weight_n,
		"width_m": width_m,
		"depth_m": depth_m,
		"height_m": height_m,
		"load_height_m": applied_height,
		"shear_x_n": shear_x_n,
		"shear_z_n": shear_z_n,
		"shear_demand_n": shear_demand,
		"moment_x_nm": moment_x,
		"moment_z_nm": moment_z,
		"restoring_moment_x_nm": restoring_moment_x,
		"restoring_moment_z_nm": restoring_moment_z,
		"rocking_ratio_x": rocking_ratio_x,
		"rocking_ratio_z": rocking_ratio_z,
		"rocking_interaction": rocking_interaction,
		"rocking_margin": rocking_margin,
		"rocking_onset": rocking_onset,
		"rocking_state": rocking_state,
		"rocking_safety_factor": rocking_sf,
		"friction_capacity_n": friction_capacity,
		"cohesion_capacity_n": cohesion_capacity,
		"sliding_capacity_n": sliding_capacity,
		"sliding_safety_factor": sliding_factor,
		"sliding_ok": sliding_ok,
		"rocking_ok": rocking_ok,
		"stable": rocking_ok and sliding_ok,
		"scope": "Quasi-static rigid-block threshold; no inertia, impact or cyclic rocking integration."
	}


static func evaluate_lateral_masonry_column(
	courses: Array[Dictionary],
	friction_coefficient: float = 0.60,
	cohesion_pa: float = 0.0,
	compressive_strength_pa: float = 20000000.0
) -> Dictionary:
	if courses.size() < 2:
		return {"error": "Lateral masonry column requires at least two courses."}
	if friction_coefficient < 0.0 or cohesion_pa < 0.0 or compressive_strength_pa <= 0.0:
		return {"error": "Lateral masonry column material parameters are invalid."}

	for index in range(courses.size()):
		var course: Dictionary = courses[index]
		var height: float = float(course.get("height_m", 0.0))
		var width: float = float(course.get("width_m", 0.0))
		var depth: float = float(course.get("depth_m", 0.0))
		var weight: float = float(course.get("weight_n", 0.0))
		var load_height: float = float(course.get("load_height_m", height * 0.5))
		if minf(minf(height, width), minf(depth, weight)) <= 0.0:
			return {"error": "Course %d geometry and weight must be positive." % index}
		if load_height < 0.0 or load_height > height:
			return {"error": "Course %d lateral load height must lie within the course." % index}
		if float(course.get("vertical_load_n", 0.0)) < 0.0:
			return {"error": "Course %d vertical load must be non-negative." % index}

	var joint_results: Array[Dictionary] = []
	for lower_index in range(courses.size() - 2, -1, -1):
		var normal_force: float = 0.0
		var shear_x: float = 0.0
		var shear_z: float = 0.0
		var moment_x: float = 0.0
		var moment_z: float = 0.0
		var height_above_joint: float = 0.0
		for upper_index in range(lower_index + 1, courses.size()):
			var upper: Dictionary = courses[upper_index]
			var course_height: float = float(upper["height_m"])
			var load_height: float = float(upper.get("load_height_m", course_height * 0.5))
			var lever_arm: float = height_above_joint + load_height
			var vertical_load: float = float(upper.get("vertical_load_n", 0.0))
			var force_x: float = float(upper.get("lateral_force_x_n", 0.0))
			var force_z: float = float(upper.get("lateral_force_z_n", 0.0))
			normal_force += float(upper["weight_n"]) + vertical_load
			shear_x += force_x
			shear_z += force_z
			moment_x += (
				float(upper.get("applied_moment_x_nm", 0.0))
				- force_z * lever_arm
				- vertical_load * float(upper.get("vertical_eccentricity_z_m", 0.0))
			)
			moment_z += (
				float(upper.get("applied_moment_z_nm", 0.0))
				+ force_x * lever_arm
				+ vertical_load * float(upper.get("vertical_eccentricity_x_m", 0.0))
			)
			height_above_joint += course_height

		var lower: Dictionary = courses[lower_index]
		var upper: Dictionary = courses[lower_index + 1]
		var joint_width: float = minf(float(lower["width_m"]), float(upper["width_m"]))
		var joint_depth: float = minf(float(lower["depth_m"]), float(upper["depth_m"]))
		var contact: Dictionary = evaluate_combined_contact(
			normal_force, shear_x, shear_z, moment_x, moment_z,
			joint_width, joint_depth,
			friction_coefficient, cohesion_pa, compressive_strength_pa
		)
		if contact.has("error"):
			return contact
		joint_results.append({
			"lower_course_index": lower_index,
			"upper_course_index": lower_index + 1,
			"normal_force_n": normal_force,
			"shear_x_n": shear_x,
			"shear_z_n": shear_z,
			"moment_x_nm": moment_x,
			"moment_z_nm": moment_z,
			"joint_width_m": joint_width,
			"joint_depth_m": joint_depth,
			"contact": contact,
			"stable": bool(contact["stable"])
		})

	var total_normal: float = 0.0
	var total_shear_x: float = 0.0
	var total_shear_z: float = 0.0
	var base_moment_x: float = 0.0
	var base_moment_z: float = 0.0
	var height_above_ground: float = 0.0
	for course in courses:
		var course_height: float = float(course["height_m"])
		var load_height: float = float(course.get("load_height_m", course_height * 0.5))
		var absolute_load_height: float = height_above_ground + load_height
		var vertical_load: float = float(course.get("vertical_load_n", 0.0))
		var force_x: float = float(course.get("lateral_force_x_n", 0.0))
		var force_z: float = float(course.get("lateral_force_z_n", 0.0))
		total_normal += float(course["weight_n"]) + vertical_load
		total_shear_x += force_x
		total_shear_z += force_z
		base_moment_x += (
			float(course.get("applied_moment_x_nm", 0.0))
			- force_z * absolute_load_height
			- vertical_load * float(course.get("vertical_eccentricity_z_m", 0.0))
		)
		base_moment_z += (
			float(course.get("applied_moment_z_nm", 0.0))
			+ force_x * absolute_load_height
			+ vertical_load * float(course.get("vertical_eccentricity_x_m", 0.0))
		)
		height_above_ground += course_height

	var bottom: Dictionary = courses[0]
	var footing: Dictionary = evaluate_combined_contact(
		total_normal, total_shear_x, total_shear_z, base_moment_x, base_moment_z,
		float(bottom["width_m"]), float(bottom["depth_m"]),
		friction_coefficient, cohesion_pa, compressive_strength_pa
	)
	if footing.has("error"):
		return footing

	var stable_joint_count: int = 0
	var horizontal_conserved: bool = true
	for joint in joint_results:
		if bool(joint["stable"]):
			stable_joint_count += 1
		var expected_shear_x: float = 0.0
		var expected_shear_z: float = 0.0
		for upper_index in range(int(joint["upper_course_index"]), courses.size()):
			expected_shear_x += float(courses[upper_index].get("lateral_force_x_n", 0.0))
			expected_shear_z += float(courses[upper_index].get("lateral_force_z_n", 0.0))
		if (
			not is_equal_approx(float(joint["shear_x_n"]), expected_shear_x)
			or not is_equal_approx(float(joint["shear_z_n"]), expected_shear_z)
		):
			horizontal_conserved = false
	return {
		"course_count": courses.size(),
		"joint_count": joint_results.size(),
		"joint_results": joint_results,
		"total_vertical_reaction_n": total_normal,
		"total_lateral_force_x_n": total_shear_x,
		"total_lateral_force_z_n": total_shear_z,
		"base_overturning_moment_x_nm": base_moment_x,
		"base_overturning_moment_z_nm": base_moment_z,
		"footing_contact": footing,
		"all_horizontal_forces_conserved": horizontal_conserved,
		"stable_joint_count": stable_joint_count,
		"failed_joint_count": joint_results.size() - stable_joint_count,
		"stable": stable_joint_count == joint_results.size() and bool(footing["stable"]),
		"scope": "Centred vertical course stack with horizontal loads and rigid biaxial interfaces; no lateral side contacts, block rotation, rocking dynamics or nonlinear partial-contact redistribution."
	}


static func simulate_rigid_block_rocking(
	mass_kg: float,
	width_m: float,
	height_m: float,
	outward_force_n: float = 0.0,
	load_height_m: float = -1.0,
	applied_moment_nm: float = 0.0,
	initial_angle_rad: float = 0.0,
	initial_angular_velocity_rad_s: float = 0.0,
	damping_nms: float = 0.0,
	gravity: float = 9.80665,
	time_step_s: float = 0.001,
	duration_s: float = 1.0
) -> Dictionary:
	var values: Array[float] = [
		mass_kg, width_m, height_m, outward_force_n, applied_moment_nm,
		initial_angle_rad, initial_angular_velocity_rad_s, damping_nms,
		gravity, time_step_s, duration_s
	]
	for value in values:
		if is_nan(value) or is_inf(value):
			return {"error": "Rocking inputs must be finite."}
	if minf(minf(mass_kg, width_m), minf(height_m, minf(gravity, time_step_s))) <= 0.0:
		return {"error": "Rocking mass, geometry, gravity and time step must be positive."}
	if duration_s < 0.0 or damping_nms < 0.0:
		return {"error": "Rocking duration and damping must be non-negative."}
	if time_step_s > 0.02:
		return {"error": "Time step must be <= 0.02 seconds."}
	var step_count: int = int(ceil(duration_s / time_step_s)) if duration_s > 0.0 else 0
	if step_count > 250000:
		return {"error": "Rocking simulation exceeds 250000 integration steps."}

	var load_height: float = height_m * 0.5 if load_height_m < 0.0 else load_height_m
	if load_height < 0.0 or load_height > height_m:
		return {"error": "Load height must lie within the block."}
	if initial_angle_rad < 0.0:
		return {"error": "Initial rocking angle must be non-negative."}

	var half_width: float = width_m * 0.5
	var half_height: float = height_m * 0.5
	var critical_angle: float = atan2(half_width, half_height)
	var inertia_about_toe: float = mass_kg * (width_m * width_m + height_m * height_m) / 3.0
	var restoring_moment: float = mass_kg * gravity * half_width
	var radius_to_centre: float = sqrt(half_width * half_width + half_height * half_height)
	var potential_at_rest: float = mass_kg * gravity * half_height
	var energy_barrier: float = mass_kg * gravity * (radius_to_centre - half_height)

	var angle: float = initial_angle_rad
	var angular_velocity: float = initial_angular_velocity_rad_s
	var maximum_angle: float = angle
	var elapsed: float = 0.0
	var external_work: float = 0.0
	var damping_energy: float = 0.0
	var impact_energy_loss: float = 0.0
	var steps: int = 0
	var state: String = "rocking"
	if angle >= critical_angle:
		angle = critical_angle
		state = "overturning"
	elif is_zero_approx(angle) and angular_velocity <= 0.0:
		var initial_torque: float = (
			outward_force_n * load_height + applied_moment_nm - restoring_moment
		)
		if initial_torque <= 0.0:
			angular_velocity = 0.0
			state = "resting"

	while steps < step_count and not ["resting", "returned_to_base", "overturning"].has(state):
		var dt: float = minf(time_step_s, duration_s - elapsed)
		if dt <= 0.0:
			break
		var external_torque: float = (
			outward_force_n * (
				half_width * sin(angle) + load_height * cos(angle)
			) + applied_moment_nm
		)
		var gravity_torque: float = -mass_kg * gravity * (
			half_width * cos(angle) - half_height * sin(angle)
		)
		var damping_torque: float = -damping_nms * angular_velocity
		var angular_acceleration: float = (
			external_torque + gravity_torque + damping_torque
		) / inertia_about_toe
		var previous_velocity: float = angular_velocity
		angular_velocity += angular_acceleration * dt
		var average_velocity: float = 0.5 * (previous_velocity + angular_velocity)
		external_work += external_torque * average_velocity * dt
		damping_energy += damping_nms * average_velocity * average_velocity * dt
		var next_angle: float = angle + angular_velocity * dt
		elapsed += dt
		steps += 1
		if next_angle >= critical_angle:
			angle = critical_angle
			maximum_angle = maxf(maximum_angle, angle)
			state = "overturning"
			break
		if next_angle <= 0.0 and angular_velocity < 0.0:
			impact_energy_loss += 0.5 * inertia_about_toe * angular_velocity * angular_velocity
			angle = 0.0
			angular_velocity = 0.0
			state = "returned_to_base"
			break
		angle = maxf(0.0, next_angle)
		maximum_angle = maxf(maximum_angle, angle)

	var kinetic_energy: float = 0.5 * inertia_about_toe * angular_velocity * angular_velocity
	var potential_energy: float = mass_kg * gravity * (
		half_width * sin(angle) + half_height * cos(angle)
	)
	var initial_potential: float = mass_kg * gravity * (
		half_width * sin(initial_angle_rad) + half_height * cos(initial_angle_rad)
	)
	var initial_energy: float = (
		0.5 * inertia_about_toe * initial_angular_velocity_rad_s
		* initial_angular_velocity_rad_s + initial_potential
	)
	var final_energy: float = kinetic_energy + potential_energy
	var energy_residual: float = (
		final_energy - initial_energy - external_work
		+ damping_energy + impact_energy_loss
	)
	return {
		"state": state,
		"mass_kg": mass_kg,
		"width_m": width_m,
		"height_m": height_m,
		"load_height_m": load_height,
		"critical_angle_rad": critical_angle,
		"final_angle_rad": angle,
		"maximum_angle_rad": maximum_angle,
		"final_angular_velocity_rad_s": angular_velocity,
		"inertia_about_toe_kg_m2": inertia_about_toe,
		"restoring_moment_at_rest_nm": restoring_moment,
		"energy_barrier_j": energy_barrier,
		"initial_energy_above_flat_j": initial_energy - potential_at_rest,
		"final_kinetic_energy_j": kinetic_energy,
		"final_gravitational_potential_j": potential_energy,
		"external_work_j": external_work,
		"damping_energy_j": damping_energy,
		"impact_energy_loss_j": impact_energy_loss,
		"energy_balance_residual_j": energy_residual,
		"elapsed_time_s": elapsed,
		"integration_steps": steps,
		"time_step_s": time_step_s,
		"integrator": "symplectic_euler",
		"landing_model": "perfectly_inelastic_fixed_toe",
		"stable": ["resting", "returned_to_base"].has(state),
		"scope": "Single rigid block about one fixed toe; no pivot switching, restitution or repeated rocking cycles."
	}


static func simulate_rigid_block_pivot_switching(
	mass_kg: float,
	width_m: float,
	height_m: float,
	horizontal_force_n: float = 0.0,
	load_height_m: float = -1.0,
	applied_moment_nm: float = 0.0,
	initial_angle_rad: float = 0.0,
	initial_angular_velocity_rad_s: float = 0.0,
	initial_pivot_side: int = 1,
	impact_restitution: float = -1.0,
	damping_nms: float = 0.0,
	angular_velocity_tolerance_rad_s: float = 0.005,
	gravity: float = 9.80665,
	time_step_s: float = 0.001,
	duration_s: float = 5.0
) -> Dictionary:
	var values: Array[float] = [
		mass_kg, width_m, height_m, horizontal_force_n, applied_moment_nm,
		initial_angle_rad, initial_angular_velocity_rad_s, damping_nms,
		angular_velocity_tolerance_rad_s, gravity, time_step_s, duration_s
	]
	for value in values:
		if is_nan(value) or is_inf(value):
			return {"error": "Pivot-switching inputs must be finite."}
	if minf(minf(mass_kg, width_m), minf(height_m, minf(gravity, time_step_s))) <= 0.0:
		return {"error": "Pivot-switching mass, geometry, gravity and time step must be positive."}
	if duration_s < 0.0 or damping_nms < 0.0 or angular_velocity_tolerance_rad_s < 0.0:
		return {"error": "Duration, damping and velocity tolerance must be non-negative."}
	if time_step_s > 0.02:
		return {"error": "Time step must be <= 0.02 seconds."}
	var step_count: int = int(ceil(duration_s / time_step_s)) if duration_s > 0.0 else 0
	if step_count > 250000:
		return {"error": "Pivot-switching simulation exceeds 250000 integration steps."}
	if initial_pivot_side != -1 and initial_pivot_side != 1:
		return {"error": "Initial pivot side must be -1 or 1."}
	if initial_angle_rad < 0.0 or (
		initial_angle_rad == 0.0 and initial_angular_velocity_rad_s < 0.0
	):
		return {"error": "Initial angle or angular velocity is invalid."}
	var load_height: float = height_m * 0.5 if load_height_m < 0.0 else load_height_m
	if load_height < 0.0 or load_height > height_m:
		return {"error": "Load height must lie within the block."}
	if impact_restitution >= 0.0 and impact_restitution > 1.0:
		return {"error": "Impact restitution must lie between zero and one."}

	var half_width: float = width_m * 0.5
	var half_height: float = height_m * 0.5
	var critical_angle: float = atan2(half_width, half_height)
	var sin_alpha_squared: float = half_width * half_width / (
		half_width * half_width + half_height * half_height
	)
	var raw_restitution: float = 1.0 - 1.5 * sin_alpha_squared
	var geometry_restitution: float = clampf(raw_restitution, 0.0, 1.0)
	var restitution: float = geometry_restitution if impact_restitution < 0.0 else impact_restitution
	var inertia_about_toe: float = mass_kg * (
		width_m * width_m + height_m * height_m
	) / 3.0
	var restoring_moment: float = mass_kg * gravity * half_width
	var radius_to_centre: float = sqrt(half_width * half_width + half_height * half_height)
	var potential_at_rest: float = mass_kg * gravity * half_height
	var energy_barrier: float = mass_kg * gravity * (radius_to_centre - half_height)

	var angle: float = initial_angle_rad
	var angular_velocity: float = initial_angular_velocity_rad_s
	var pivot_side: int = initial_pivot_side
	var maximum_angle: float = angle
	var elapsed: float = 0.0
	var external_work: float = 0.0
	var damping_energy: float = 0.0
	var impact_energy_loss: float = 0.0
	var impact_count: int = 0
	var steps: int = 0
	var state: String = "rocking"
	if angle >= critical_angle:
		angle = critical_angle
		state = "overturning"
	elif is_zero_approx(angle) and angular_velocity <= 0.0:
		var initial_torque: float = (
			float(pivot_side) * (
				horizontal_force_n * load_height + applied_moment_nm
			) - restoring_moment
		)
		if initial_torque <= 0.0:
			angular_velocity = 0.0
			state = "resting"

	while steps < step_count and not ["resting", "settled", "overturning"].has(state):
		var dt: float = minf(time_step_s, duration_s - elapsed)
		if dt <= 0.0:
			break
		var external_torque: float = float(pivot_side) * (
			horizontal_force_n * (
				half_width * sin(angle) + load_height * cos(angle)
			) + applied_moment_nm
		)
		var gravity_torque: float = -mass_kg * gravity * (
			half_width * cos(angle) - half_height * sin(angle)
		)
		var damping_torque: float = -damping_nms * angular_velocity
		var angular_acceleration: float = (
			external_torque + gravity_torque + damping_torque
		) / inertia_about_toe
		var previous_velocity: float = angular_velocity
		var next_velocity: float = angular_velocity + angular_acceleration * dt
		var next_angle: float = angle + next_velocity * dt

		if next_angle >= critical_angle and next_velocity > 0.0:
			var hit_time: float = clampf(
				(critical_angle - angle) / next_velocity, 0.0, dt
			)
			var hit_velocity: float = previous_velocity + angular_acceleration * hit_time
			var average_velocity: float = 0.5 * (previous_velocity + hit_velocity)
			external_work += external_torque * average_velocity * hit_time
			damping_energy += damping_nms * average_velocity * average_velocity * hit_time
			elapsed += hit_time
			steps += 1
			angle = critical_angle
			angular_velocity = hit_velocity
			maximum_angle = maxf(maximum_angle, angle)
			state = "overturning"
			break

		if next_angle <= 0.0 and next_velocity < 0.0:
			var denominator: float = angle - next_angle
			var hit_time: float = dt if denominator <= 0.0 else clampf(
				angle / denominator * dt, 0.0, dt
			)
			var hit_velocity: float = previous_velocity + angular_acceleration * hit_time
			var average_velocity: float = 0.5 * (previous_velocity + hit_velocity)
			external_work += external_torque * average_velocity * hit_time
			damping_energy += damping_nms * average_velocity * average_velocity * hit_time
			elapsed += hit_time
			steps += 1
			angle = 0.0

			var energy_before: float = 0.5 * inertia_about_toe * hit_velocity * hit_velocity
			var velocity_after: float = restitution * absf(hit_velocity)
			var energy_after: float = 0.5 * inertia_about_toe * velocity_after * velocity_after
			impact_energy_loss += maxf(0.0, energy_before - energy_after)
			impact_count += 1
			pivot_side *= -1
			angular_velocity = velocity_after

			if velocity_after <= angular_velocity_tolerance_rad_s:
				impact_energy_loss += energy_after
				angular_velocity = 0.0
				state = "settled"
				break
			continue

		var average_step_velocity: float = 0.5 * (previous_velocity + next_velocity)
		external_work += external_torque * average_step_velocity * dt
		damping_energy += damping_nms * average_step_velocity * average_step_velocity * dt
		angle = maxf(0.0, next_angle)
		angular_velocity = next_velocity
		elapsed += dt
		steps += 1
		maximum_angle = maxf(maximum_angle, angle)

	var kinetic_energy: float = 0.5 * inertia_about_toe * angular_velocity * angular_velocity
	var potential_energy: float = mass_kg * gravity * (
		half_width * sin(angle) + half_height * cos(angle)
	)
	var initial_potential: float = mass_kg * gravity * (
		half_width * sin(initial_angle_rad) + half_height * cos(initial_angle_rad)
	)
	var initial_energy: float = (
		0.5 * inertia_about_toe * initial_angular_velocity_rad_s
		* initial_angular_velocity_rad_s + initial_potential
	)
	var energy_residual: float = (
		kinetic_energy + potential_energy - initial_energy
		- external_work + damping_energy + impact_energy_loss
	)
	return {
		"state": state,
		"mass_kg": mass_kg,
		"width_m": width_m,
		"height_m": height_m,
		"load_height_m": load_height,
		"critical_angle_rad": critical_angle,
		"impact_restitution": restitution,
		"raw_geometry_restitution": raw_restitution,
		"initial_pivot_side": initial_pivot_side,
		"final_pivot_side": pivot_side,
		"final_angle_rad": angle,
		"maximum_angle_rad": maximum_angle,
		"final_angular_velocity_rad_s": angular_velocity,
		"inertia_about_toe_kg_m2": inertia_about_toe,
		"restoring_moment_at_rest_nm": restoring_moment,
		"energy_barrier_j": energy_barrier,
		"initial_energy_above_flat_j": initial_energy - potential_at_rest,
		"final_kinetic_energy_j": kinetic_energy,
		"final_gravitational_potential_j": potential_energy,
		"external_work_j": external_work,
		"damping_energy_j": damping_energy,
		"impact_energy_loss_j": impact_energy_loss,
		"energy_balance_residual_j": energy_residual,
		"impact_count": impact_count,
		"pivot_switch_count": impact_count,
		"elapsed_time_s": elapsed,
		"integration_steps": steps,
		"time_step_s": time_step_s,
		"integrator": "symplectic_euler_with_contact_interpolation",
		"impact_model": "rectangular_block_housner_angular_velocity_ratio",
		"landing_model": "alternating_toe_with_restitution",
		"stable": ["resting", "settled"].has(state),
		"scope": "Single rigid rectangular block in 2D with alternating ground pivots; no sliding, deformation, block-block collision or 3D rocking."
	}




static func simulate_bonded_masonry_stack_rocking(
    courses: Array[Dictionary],
    initial_angle_rad: float = 0.0,
    initial_angular_velocity_rad_s: float = 0.0,
    initial_pivot_side: int = 1,
    impact_restitution: float = -1.0,
    damping_nms: float = 0.0,
    angular_velocity_tolerance_rad_s: float = 0.005,
    friction_coefficient: float = 0.60,
    cohesion_pa: float = 0.0,
    compressive_strength_pa: float = 20000000.0,
    gravity: float = 9.80665,
    time_step_s: float = 0.001,
    duration_s: float = 5.0
) -> Dictionary:
    if courses.size() < 2:
        return {"error": "Bonded masonry stack requires at least two courses."}
    var scalars: Array[float] = [initial_angle_rad, initial_angular_velocity_rad_s,
        impact_restitution, damping_nms, angular_velocity_tolerance_rad_s,
        friction_coefficient, cohesion_pa, compressive_strength_pa, gravity, time_step_s, duration_s]
    for value in scalars:
        if is_nan(value) or is_inf(value):
            return {"error": "Bonded masonry rocking inputs must be finite."}
    if minf(compressive_strength_pa, minf(gravity, time_step_s)) <= 0.0:
        return {"error": "Compressive strength, gravity and time step must be positive."}
    if damping_nms < 0.0 or angular_velocity_tolerance_rad_s < 0.0 or duration_s < 0.0:
        return {"error": "Damping, velocity tolerance and duration must be non-negative."}
    if friction_coefficient < 0.0 or cohesion_pa < 0.0 or time_step_s > 0.02:
        return {"error": "Friction/cohesion must be non-negative and time step <= 0.02 seconds."}
    var step_count: int = int(ceil(duration_s / time_step_s)) if duration_s > 0.0 else 0
    if step_count > 250000:
        return {"error": "Bonded masonry simulation exceeds 250000 integration steps."}
    if (initial_pivot_side != -1 and initial_pivot_side != 1) or initial_angle_rad < 0.0:
        return {"error": "Initial pivot side or angle is invalid."}
    if initial_angle_rad == 0.0 and initial_angular_velocity_rad_s < 0.0:
        return {"error": "Negative initial velocity requires a positive initial angle."}
    if impact_restitution >= 0.0 and impact_restitution > 1.0:
        return {"error": "Impact restitution must be between zero and one."}

    var base_width: float = float(courses[0].get("width_m", 0.0))
    var base_depth: float = float(courses[0].get("depth_m", 0.0))
    if base_width <= 0.0 or base_depth <= 0.0:
        return {"error": "Base dimensions must be positive."}
    var total_height: float = 0.0
    var total_mass: float = 0.0
    var weighted_height: float = 0.0
    var data: Array[Dictionary] = []
    for course_value in courses:
        var course: Dictionary = course_value
        var h: float = float(course.get("height_m", 0.0))
        var w: float = float(course.get("width_m", 0.0))
        var d: float = float(course.get("depth_m", 0.0))
        var weight: float = float(course.get("weight_n", 0.0))
        var fx: float = float(course.get("lateral_force_x_n", 0.0))
        var fz: float = float(course.get("lateral_force_z_n", 0.0))
        var mx: float = float(course.get("applied_moment_x_nm", 0.0))
        var mz: float = float(course.get("applied_moment_z_nm", 0.0))
        var vertical: float = float(course.get("vertical_load_n", 0.0))
        var ex: float = float(course.get("vertical_eccentricity_x_m", 0.0))
        var ez: float = float(course.get("vertical_eccentricity_z_m", 0.0))
        var vals: Array[float] = [h, w, d, weight, fx, fz, mx, mz, vertical, ex, ez]
        for value in vals:
            if is_nan(value) or is_inf(value):
                return {"error": "Course has non-finite inputs."}
        if minf(minf(h, w), minf(d, weight)) <= 0.0:
            return {"error": "Course dimensions and weight must be positive."}
        if absf(fz) > 1e-12 or absf(mx) > 1e-12 or absf(vertical) > 1e-12 or absf(ex) > 1e-12 or absf(ez) > 1e-12:
            return {"error": "Out-of-plane and superimposed vertical loads are unsupported."}
        var local_h: float = float(course.get("load_height_m", h * 0.5))
        if local_h < 0.0 or local_h > h:
            return {"error": "Course load height must lie within the course."}
        var mass: float = weight / gravity
        var cy: float = total_height + h * 0.5
        data.append({"course": course, "mass_kg": mass, "centre_height_m": cy,
            "absolute_load_height_m": total_height + local_h})
        total_mass += mass
        weighted_height += mass * cy
        total_height += h

    var centre_height: float = weighted_height / total_mass
    var half_width: float = base_width * 0.5
    var critical: float = atan2(half_width, centre_height)
    var inertia: float = 0.0
    for item in data:
        var course: Dictionary = item["course"]
        var mass: float = float(item["mass_kg"])
        var width: float = float(course["width_m"])
        var height: float = float(course["height_m"])
        var cy: float = float(item["centre_height_m"])
        inertia += mass * ((width * width + height * height) / 12.0 + half_width * half_width + cy * cy)
    var restoring: float = total_mass * gravity * half_width
    var barrier: float = total_mass * gravity * (sqrt(half_width * half_width + centre_height * centre_height) - centre_height)
    var raw_e: float = 1.0 - 2.0 * total_mass * half_width * half_width / inertia
    var restitution: float = clampf(raw_e, 0.0, 1.0) if impact_restitution < 0.0 else impact_restitution

    var joints: Array[Dictionary] = []
    var max_force_error: float = 0.0
    var max_moment_error: float = 0.0
    for lower_index in range(courses.size() - 1):
        var normal: float = 0.0
        var shear: float = 0.0
        var moment: float = 0.0
        var height_above: float = 0.0
        for upper_index in range(lower_index + 1, courses.size()):
            var upper: Dictionary = courses[upper_index]
            var h: float = float(upper["height_m"])
            var force: float = float(upper.get("lateral_force_x_n", 0.0))
            var local_h: float = float(upper.get("load_height_m", h * 0.5))
            normal += float(upper["weight_n"])
            shear += force
            moment += float(upper.get("applied_moment_z_nm", 0.0)) + force * (height_above + local_h)
            height_above += h
        var lower: Dictionary = courses[lower_index]
        var upper_course: Dictionary = courses[lower_index + 1]
        var contact: Dictionary = evaluate_combined_contact(
            normal, shear, 0.0, 0.0, moment,
            minf(float(lower["width_m"]), float(upper_course["width_m"])),
            minf(float(lower["depth_m"]), float(upper_course["depth_m"])),
            friction_coefficient, cohesion_pa, compressive_strength_pa
        )
        var direct_n: float = 0.0
        var direct_v: float = 0.0
        var direct_m: float = 0.0
        var direct_h: float = 0.0
        for upper_index in range(lower_index + 1, courses.size()):
            var upper: Dictionary = courses[upper_index]
            var h: float = float(upper["height_m"])
            var force: float = float(upper.get("lateral_force_x_n", 0.0))
            var local_h: float = float(upper.get("load_height_m", h * 0.5))
            direct_n += float(upper["weight_n"])
            direct_v += force
            direct_m += float(upper.get("applied_moment_z_nm", 0.0)) + force * (direct_h + local_h)
            direct_h += h
        var force_error: float = Vector2(normal - direct_n, shear - direct_v).length()
        var moment_error: float = absf(moment - direct_m)
        max_force_error = maxf(max_force_error, force_error)
        max_moment_error = maxf(max_moment_error, moment_error)
        joints.append({"lower_course_index": lower_index, "upper_course_index": lower_index + 1,
            "normal_force_n": normal, "shear_x_n": shear, "moment_z_nm": moment,
            "contact": contact, "force_balance_residual_n": force_error,
            "moment_balance_residual_nm": moment_error, "stable": bool(contact["stable"])})

    var total_shear: float = 0.0
    var base_moment: float = 0.0
    var base_normal: float = 0.0
    for item in data:
        var course: Dictionary = item["course"]
        var force: float = float(course.get("lateral_force_x_n", 0.0))
        total_shear += force
        base_normal += float(course["weight_n"])
        base_moment += float(course.get("applied_moment_z_nm", 0.0)) + force * float(item["absolute_load_height_m"])
    var footing: Dictionary = evaluate_combined_contact(base_normal, total_shear, 0.0, 0.0, base_moment,
        base_width, base_depth, friction_coefficient, cohesion_pa, compressive_strength_pa)
    var joints_stable: bool = true
    for joint in joints:
        if not bool(joint["stable"]):
            joints_stable = false
    var equilibrium_ok: bool = max_force_error < 1e-8 and max_moment_error < 1e-8

    var angle: float = initial_angle_rad
    var omega: float = initial_angular_velocity_rad_s
    var side: int = initial_pivot_side
    var max_angle: float = angle
    var elapsed: float = 0.0
    var work: float = 0.0
    var damping_energy: float = 0.0
    var impact_loss: float = 0.0
    var impacts: int = 0
    var steps: int = 0
    var state: String = "rocking"
    var start_torque: float = 0.0
    for item in data:
        var course: Dictionary = item["course"]
        start_torque += float(course.get("lateral_force_x_n", 0.0)) * float(item["absolute_load_height_m"])
        start_torque += float(course.get("applied_moment_z_nm", 0.0))
    if angle >= critical:
        angle = critical
        state = "overturning"
    elif is_zero_approx(angle) and omega <= 0.0 and float(side) * start_torque - restoring <= 0.0:
        omega = 0.0
        state = "resting"

    while steps < step_count and not ["resting", "settled", "overturning"].has(state):
        var dt: float = minf(time_step_s, duration_s - elapsed)
        if dt <= 0.0:
            break
        var torque: float = 0.0
        for item in data:
            var course: Dictionary = item["course"]
            var force: float = float(course.get("lateral_force_x_n", 0.0))
            torque += force * (half_width * sin(angle) + float(item["absolute_load_height_m"]) * cos(angle))
            torque += float(course.get("applied_moment_z_nm", 0.0))
        torque *= float(side)
        var gravity_torque: float = -total_mass * gravity * (half_width * cos(angle) - centre_height * sin(angle))
        var acceleration: float = (torque + gravity_torque - damping_nms * omega) / inertia
        var old_omega: float = omega
        var next_omega: float = omega + acceleration * dt
        var next_angle: float = angle + next_omega * dt
        if next_angle >= critical and next_omega > 0.0:
            var hit_time: float = clampf((critical - angle) / next_omega, 0.0, dt)
            var hit_omega: float = old_omega + acceleration * hit_time
            var avg: float = 0.5 * (old_omega + hit_omega)
            work += torque * avg * hit_time
            damping_energy += damping_nms * avg * avg * hit_time
            elapsed += hit_time
            steps += 1
            angle = critical
            omega = hit_omega
            max_angle = maxf(max_angle, angle)
            state = "overturning"
            break
        if next_angle <= 0.0 and next_omega < 0.0:
            var denom: float = angle - next_angle
            var hit_time: float = dt if denom <= 0.0 else clampf(angle / denom * dt, 0.0, dt)
            var hit_omega: float = old_omega + acceleration * hit_time
            var avg: float = 0.5 * (old_omega + hit_omega)
            work += torque * avg * hit_time
            damping_energy += damping_nms * avg * avg * hit_time
            elapsed += hit_time
            steps += 1
            angle = 0.0
            var before: float = 0.5 * inertia * hit_omega * hit_omega
            var new_omega: float = restitution * absf(hit_omega)
            var after: float = 0.5 * inertia * new_omega * new_omega
            impact_loss += maxf(0.0, before - after)
            impacts += 1
            side *= -1
            omega = new_omega
            if new_omega <= angular_velocity_tolerance_rad_s:
                impact_loss += after
                omega = 0.0
                state = "settled"
                break
            continue
        var avg_step: float = 0.5 * (old_omega + next_omega)
        work += torque * avg_step * dt
        damping_energy += damping_nms * avg_step * avg_step * dt
        angle = maxf(0.0, next_angle)
        omega = next_omega
        elapsed += dt
        steps += 1
        max_angle = maxf(max_angle, angle)

    var kinetic: float = 0.5 * inertia * omega * omega
    var potential: float = total_mass * gravity * (half_width * sin(angle) + centre_height * cos(angle))
    var initial_potential: float = total_mass * gravity * (half_width * sin(initial_angle_rad) + centre_height * cos(initial_angle_rad))
    var initial_energy: float = 0.5 * inertia * initial_angular_velocity_rad_s * initial_angular_velocity_rad_s + initial_potential
    var energy_residual: float = kinetic + potential - initial_energy - work + damping_energy + impact_loss
    return {
        "state": state, "course_count": data.size(), "total_mass_kg": total_mass,
        "total_height_m": total_height, "centre_of_mass_height_m": centre_height,
        "base_width_m": base_width, "critical_angle_rad": critical,
        "inertia_about_toe_kg_m2": inertia, "restoring_moment_at_rest_nm": restoring,
        "energy_barrier_j": barrier, "impact_restitution": restitution, "raw_angular_momentum_restitution": raw_e,
        "initial_pivot_side": initial_pivot_side, "final_pivot_side": side,
        "final_angle_rad": angle, "maximum_angle_rad": max_angle,
        "final_angular_velocity_rad_s": omega, "impact_count": impacts, "pivot_switch_count": impacts,
        "integration_steps": steps, "elapsed_time_s": elapsed,
        "final_kinetic_energy_j": kinetic, "final_gravitational_potential_j": potential,
        "external_work_j": work, "damping_energy_j": damping_energy, "impact_energy_loss_j": impact_loss,
        "energy_balance_residual_j": energy_residual, "joint_results": joints, "footing_contact": footing,
        "all_interfaces_stable": joints_stable, "interface_equilibrium_ok": equilibrium_ok,
        "maximum_interface_force_residual_n": max_force_error,
        "maximum_interface_moment_residual_nm": max_moment_error,
        "total_lateral_force_x_n": total_shear, "base_overturning_moment_z_nm": base_moment,
        "structurally_valid_as_masonry_stack": joints_stable and bool(footing["stable"]),
        "stable": (state == "resting" or state == "settled") and joints_stable and bool(footing["stable"]),
        "integrator": "symplectic_euler_with_contact_interpolation",
        "impact_model": "composite_stack_angular_momentum_about_alternate_toe",
        "scope": "Centred courses move as one rigid bonded body. Joint checks use initial static resultants; relative course rocking, dynamic opening/sliding and 3D rocking are not resolved."
    }


static func evaluate_block_impact(
    mass_a_kg: float, mass_b_kg: float,
    velocity_a_m_s: Vector2, velocity_b_m_s: Vector2,
    contact_normal: Vector2, restitution: float = 0.0
) -> Dictionary:
    if (
        is_nan(mass_a_kg) or is_inf(mass_a_kg)
        or is_nan(mass_b_kg) or is_inf(mass_b_kg)
        or is_nan(restitution) or is_inf(restitution)
    ):
        return {"error": "Impact masses and restitution must be finite."}
    if mass_a_kg <= 0.0 or mass_b_kg <= 0.0:
        return {"error": "Impact masses must be positive."}
    if restitution < 0.0 or restitution > 1.0:
        return {"error": "Restitution must be between zero and one."}
    var values: Array[float] = [
        velocity_a_m_s.x, velocity_a_m_s.y, velocity_b_m_s.x,
        velocity_b_m_s.y, contact_normal.x, contact_normal.y
    ]
    for value in values:
        if is_nan(value) or is_inf(value):
            return {"error": "Impact vector components must be finite."}
    if contact_normal.length_squared() <= 1.0e-24:
        return {"error": "Contact normal must be non-zero."}
    var normal: Vector2 = contact_normal.normalized()
    var relative_speed: float = (velocity_b_m_s - velocity_a_m_s).dot(normal)
    var velocity_a_after: Vector2 = velocity_a_m_s
    var velocity_b_after: Vector2 = velocity_b_m_s
    var impulse: float = 0.0
    var state: String = "separating"
    if relative_speed < 0.0:
        impulse = -(1.0 + restitution) * relative_speed / (1.0 / mass_a_kg + 1.0 / mass_b_kg)
        velocity_a_after -= normal * impulse / mass_a_kg
        velocity_b_after += normal * impulse / mass_b_kg
        state = "impact"
    var momentum_before: Vector2 = mass_a_kg * velocity_a_m_s + mass_b_kg * velocity_b_m_s
    var momentum_after: Vector2 = mass_a_kg * velocity_a_after + mass_b_kg * velocity_b_after
    var energy_before: float = 0.5 * mass_a_kg * velocity_a_m_s.length_squared() + 0.5 * mass_b_kg * velocity_b_m_s.length_squared()
    var energy_after: float = 0.5 * mass_a_kg * velocity_a_after.length_squared() + 0.5 * mass_b_kg * velocity_b_after.length_squared()
    return {
        "state": state,
        "normal_impulse_n_s": impulse,
        "relative_normal_speed_before_m_s": relative_speed,
        "velocity_a_after_m_s": velocity_a_after,
        "velocity_b_after_m_s": velocity_b_after,
        "momentum_residual_kg_m_s": (momentum_after - momentum_before).length(),
        "kinetic_energy_before_j": energy_before,
        "kinetic_energy_after_j": energy_after,
        "kinetic_energy_loss_j": maxf(0.0, energy_before - energy_after),
        "restitution": restitution,
        "scope": "Frictionless 2D normal impulse for two translating blocks; no rotation, friction or deformation."
    }


static func evaluate(blocks: Array[Dictionary], gravity: float = 9.80665) -> Dictionary:
	if gravity <= 0.0:
		return {"error": "Gravity must be positive."}

	var by_id: Dictionary = {}
	var support_index: Dictionary = {}
	var occupied: Dictionary = {}
	var loads: Dictionary = {}
	var moment_x: Dictionary = {}
	var moment_z: Dictionary = {}

	for block in blocks:
		var block_id: String = str(block.get("id", ""))
		if block_id.is_empty():
			return {"error": "Block id must not be empty."}
		if by_id.has(block_id):
			return {"error": "Duplicate block id: %s" % block_id}

		var cell: Vector3i = block.get("cell", Vector3i.ZERO)
		var dimensions: Vector3i = block.get("dimensions_cells", Vector3i.ONE)
		if cell.y < 0:
			return {"error": "Block y-cell must be >= 0: %s" % block_id}
		if dimensions.x <= 0 or dimensions.y <= 0 or dimensions.z <= 0:
			return {"error": "Block dimensions must be positive: %s" % block_id}
		var mass: float = float(block.get("mass_kg", 0.0))
		var strength: float = float(block.get("compressive_strength_pa", 0.0))
		var area: float = float(block.get("bearing_area_m2", 0.0))
		var joint: float = float(block.get("joint_efficiency", 0.0))
		if mass <= 0.0 or strength <= 0.0 or area <= 0.0:
			return {"error": "Block mass, strength, and bearing area must be positive: %s" % block_id}
		if joint <= 0.0 or joint > 1.0:
			return {"error": "Joint efficiency must be in (0, 1]: %s" % block_id}

		by_id[block_id] = block
		var weight: float = mass * gravity
		var centre_x: float = float(cell.x) + float(dimensions.x) * 0.5
		var centre_z: float = float(cell.z) + float(dimensions.z) * 0.5
		loads[block_id] = weight
		moment_x[block_id] = weight * centre_x
		moment_z[block_id] = weight * centre_z

		# Prevent intersecting solid block volumes.
		for y in range(cell.y, cell.y + dimensions.y):
			for x in range(cell.x, cell.x + dimensions.x):
				for z in range(cell.z, cell.z + dimensions.z):
					var volume_key := Vector3i(x, y, z)
					if occupied.has(volume_key):
						return {
							"error": "Overlapping block volumes: %s and %s"
								% [str(occupied[volume_key]), block_id]
						}
					occupied[volume_key] = block_id

		var top_y: int = cell.y + dimensions.y
		for x in range(cell.x, cell.x + dimensions.x):
			for z in range(cell.z, cell.z + dimensions.z):
				var face_key := Vector3i(x, top_y, z)
				if support_index.has(face_key):
					return {"error": "Overlapping block top faces: %s and %s"
						% [str(support_index[face_key]), block_id]}
				support_index[face_key] = block_id

	var contacts: Dictionary = {}
	var footprint_cells: Dictionary = {}
	for block in blocks:
		var block_id: String = str(block["id"])
		var cell: Vector3i = block["cell"]
		var dimensions: Vector3i = block.get("dimensions_cells", Vector3i.ONE)
		var footprint: int = dimensions.x * dimensions.z
		var found: Array[Dictionary] = []
		if cell.y > 0:
			for x in range(cell.x, cell.x + dimensions.x):
				for z in range(cell.z, cell.z + dimensions.z):
					var support_key := Vector3i(x, cell.y, z)
					if support_index.has(support_key):
						found.append({
							"support_id": str(support_index[support_key]),
							"x": x,
							"z": z
						})
		contacts[block_id] = found
		footprint_cells[block_id] = footprint

	var bearing: Dictionary = {}
	var top_down: Array = blocks.duplicate()
	top_down.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["cell"].y > b["cell"].y
	)

	# Apply upper-block reactions before evaluating each lower bearing interface.
	for block in top_down:
		var block_id: String = str(block["id"])
		var cell: Vector3i = block["cell"]
		var dimensions: Vector3i = block.get("dimensions_cells", Vector3i.ONE)
		var width: float = float(dimensions.x)
		var depth: float = float(dimensions.z)
		var centre_x: float = float(cell.x) + width * 0.5
		var centre_z: float = float(cell.z) + depth * 0.5
		var force: float = float(loads[block_id])
		var resultant_x: float = float(moment_x[block_id]) / force
		var resultant_z: float = float(moment_z[block_id]) / force
		var found: Array = contacts[block_id]
		var footprint: int = int(footprint_cells[block_id])
		var full_contact: bool = cell.y == 0 or found.size() == footprint

		var bearing_area: float = width * depth
		var mean_pressure: float = force / bearing_area
		var eccentricity_x: float = resultant_x - centre_x
		var eccentricity_z: float = resultant_z - centre_z
		var gradient_x: float = 12.0 * force * eccentricity_x / (bearing_area * width * width)
		var gradient_z: float = 12.0 * force * eccentricity_z / (bearing_area * depth * depth)
		var edge_delta: float = absf(gradient_x) * width * 0.5 + absf(gradient_z) * depth * 0.5
		var minimum_pressure: float = mean_pressure - edge_delta
		var maximum_pressure: float = mean_pressure + edge_delta
		var middle_third_ok: bool = minimum_pressure >= -0.00000001
		var bearing_ok: bool = full_contact and middle_third_ok

		bearing[block_id] = {
			"eccentricity_x_m": eccentricity_x,
			"eccentricity_z_m": eccentricity_z,
			"mean_pressure_pa": mean_pressure,
			"pressure_gradient_x_pa_per_m": gradient_x,
			"pressure_gradient_z_pa_per_m": gradient_z,
			"minimum_pressure_pa": minimum_pressure,
			"maximum_pressure_pa": maximum_pressure,
			"middle_third_ok": middle_third_ok,
			"bearing_ok": bearing_ok,
			"full_contact": full_contact
		}

		if cell.y <= 0 or not bearing_ok:
			continue

		for contact in found:
			var x: int = int(contact["x"])
			var z: int = int(contact["z"])
			var dx: float = float(x) + 0.5 - centre_x
			var dz: float = float(z) + 0.5 - centre_z
			var cell_pressure: float = mean_pressure + gradient_x * dx + gradient_z * dz
			if cell_pressure < -0.00000001:
				bearing[block_id]["bearing_ok"] = false
				break
			if cell_pressure <= 0.0:
				continue

			# Integrate the linear pressure over a 1 m² cell. The local centroid
			# shift preserves both horizontal first moments during load transfer.
			var reaction: float = cell_pressure
			var reaction_x: float = float(x) + 0.5 + gradient_x / (12.0 * cell_pressure)
			var reaction_z: float = float(z) + 0.5 + gradient_z / (12.0 * cell_pressure)
			var support_id: String = str(contact["support_id"])
			loads[support_id] = float(loads[support_id]) + reaction
			moment_x[support_id] = float(moment_x[support_id]) + reaction * reaction_x
			moment_z[support_id] = float(moment_z[support_id]) + reaction * reaction_z

	# Classify from the ground upward, after all load and moment accumulation.
	var bottom_up: Array = blocks.duplicate()
	bottom_up.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["cell"].y < b["cell"].y
	)

	var stable_by_id: Dictionary = {}
	var results: Dictionary = {}
	for block in bottom_up:
		var block_id: String = str(block["id"])
		var cell: Vector3i = block["cell"]
		var dimensions: Vector3i = block.get("dimensions_cells", Vector3i.ONE)
		var found: Array = contacts[block_id]
		var footprint: int = int(footprint_cells[block_id])
		var full_contact: bool = cell.y == 0 or found.size() == footprint
		var support_ids: Array[String] = []
		for contact in found:
			var support_id: String = str(contact["support_id"])
			if not support_ids.has(support_id):
				support_ids.append(support_id)
		support_ids.sort()

		var supports_stable: bool = true
		for support_id in support_ids:
			if not bool(stable_by_id.get(support_id, false)):
				supports_stable = false
				break
		var supported: bool = full_contact and supports_stable

		var applied_load: float = float(loads[block_id])
		var resultant_x: float = float(moment_x[block_id]) / applied_load
		var resultant_z: float = float(moment_z[block_id]) / applied_load
		var contact_area: float = float(footprint if cell.y == 0 else found.size())
		var effective_area: float = minf(float(block["bearing_area_m2"]), contact_area)
		var capacity: float = (
			float(block["compressive_strength_pa"])
			* effective_area
			* float(block["joint_efficiency"])
		)
		var bearing_data: Dictionary = bearing[block_id]
		var bearing_ok: bool = bool(bearing_data["bearing_ok"])
		var is_stable: bool = supported and bearing_ok and applied_load <= capacity
		stable_by_id[block_id] = is_stable

		results[block_id] = {
			"supported": supported,
			"support_count": support_ids.size(),
			"support_ids": support_ids,
			"contact_area_m2": contact_area,
			"footprint_area_m2": float(footprint),
			"applied_load_n": applied_load,
			"applied_resultant_x_m": resultant_x,
			"applied_resultant_z_m": resultant_z,
			"capacity_n": capacity,
			"eccentricity_x_m": bearing_data["eccentricity_x_m"],
			"eccentricity_z_m": bearing_data["eccentricity_z_m"],
			"mean_pressure_pa": bearing_data["mean_pressure_pa"],
			"pressure_gradient_x_pa_per_m": bearing_data["pressure_gradient_x_pa_per_m"],
			"pressure_gradient_z_pa_per_m": bearing_data["pressure_gradient_z_pa_per_m"],
			"minimum_pressure_pa": bearing_data["minimum_pressure_pa"],
			"maximum_pressure_pa": bearing_data["maximum_pressure_pa"],
			"middle_third_ok": bearing_data["middle_third_ok"],
			"bearing_ok": bearing_ok,
			"stable": is_stable
		}

	return {"blocks": results}
