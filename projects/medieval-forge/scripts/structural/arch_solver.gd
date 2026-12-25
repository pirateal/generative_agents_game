extends RefCounted
class_name ArchSolver

# Simplified three-hinged parabolic arch thrust-line solver.
# It checks vertical equilibrium and whether the compression thrust line
# remains within the voussoir ring. It omits shear, sliding, wedge rotation,
# material cracking, lateral loads, and dynamic collapse.

static func evaluate(
	span_m: float,
	rise_m: float,
	ring_thickness_m: float,
	voussoir_weights_n: Array[float],
	point_loads: Array[Dictionary] = [],
	arch_profile: String = "parabolic"
) -> Dictionary:
	if not ["parabolic", "pointed", "segmental", "round"].has(arch_profile):
		return {"error": "Unsupported arch profile: %s" % arch_profile}
	if span_m <= 0.0:
		return {"error": "Arch span must be positive."}
	if rise_m <= 0.0:
		return {"error": "Arch rise must be positive."}
	if ring_thickness_m <= 0.0:
		return {"error": "Arch ring thickness must be positive."}
	if voussoir_weights_n.size() < 3:
		return {"error": "At least three voussoirs are required."}

	var effective_rise: float = span_m * 0.5 if arch_profile == "round" else rise_m
	var n: int = voussoir_weights_n.size()
	var segment_length: float = span_m / float(n)
	var loads: Array[Dictionary] = []
	var total_load: float = 0.0

	for i in range(n):
		var weight: float = voussoir_weights_n[i]
		if weight < 0.0:
			return {"error": "Voussoir weights must be non-negative."}
		if weight > 0.0:
			var load_x := (float(i) + 0.5) * segment_length
			loads.append({"x_m": load_x, "force_n": weight})
			total_load += weight

	for point_load in point_loads:
		var load_x: float = float(point_load.get("x_m", -1.0))
		var force: float = float(point_load.get("force_n", -1.0))
		if load_x < 0.0 or load_x > span_m:
			return {"error": "Point load must lie within the arch span."}
		if force < 0.0:
			return {"error": "Point-load force must be non-negative."}
		if force > 0.0:
			loads.append({"x_m": load_x, "force_n": force})
			total_load += force

	if total_load <= 0.0:
		return {"error": "Total arch load must be positive."}

	var left_reaction: float = 0.0
	for load in loads:
		left_reaction += (
			float(load["force_n"])
			* (span_m - float(load["x_m"]))
			/ span_m
		)
	var right_reaction: float = total_load - left_reaction

	var crown_x: float = span_m * 0.5
	var crown_moment: float = _beam_moment(crown_x, left_reaction, loads)
	if crown_moment <= 0.0:
		return {"error": "Loads produce no positive crown bending moment."}
	var horizontal_thrust: float = crown_moment / effective_rise
	if horizontal_thrust <= 0.0:
		return {"error": "Horizontal abutment thrust must be positive."}

	var half_thickness: float = ring_thickness_m * 0.5
	var maximum_deviation: float = 0.0
	var samples: Array[Dictionary] = []
	var all_inside := true

	for joint_index in range(n + 1):
		var x_position: float = float(joint_index) * segment_length
		var arch_y: float = _profile_height(
			x_position, span_m, effective_rise, arch_profile
		)
		var thrust_y: float = (
			_beam_moment(x_position, left_reaction, loads)
			/ horizontal_thrust
		)
		var deviation: float = thrust_y - arch_y
		var absolute_deviation: float = absf(deviation)
		maximum_deviation = maxf(maximum_deviation, absolute_deviation)
		var inside := absolute_deviation <= half_thickness + 0.000000001
		if not inside:
			all_inside = false

		samples.append({
			"joint_index": joint_index,
			"x_m": x_position,
			"arch_centreline_y_m": arch_y,
			"thrust_line_y_m": thrust_y,
			"deviation_m": deviation,
			"inside_ring": inside
		})

	return {
		"span_m": span_m,
		"rise_m": effective_rise,
		"arch_profile": arch_profile,
		"ring_thickness_m": ring_thickness_m,
		"voussoir_count": n,
		"total_vertical_load_n": total_load,
		"left_vertical_reaction_n": left_reaction,
		"right_vertical_reaction_n": right_reaction,
		"horizontal_abutment_thrust_n": horizontal_thrust,
		"maximum_thrust_line_deviation_m": maximum_deviation,
		"thrust_line_within_ring": all_inside,
		"stable": all_inside,
		"samples": samples
	}


static func _profile_height(
	x_position: float,
	span_m: float,
	rise_m: float,
	arch_profile: String
) -> float:
	var u: float = x_position / span_m
	match arch_profile:
		"pointed":
			return rise_m * (1.0 - pow(absf(2.0 * u - 1.0), 0.8))
		"segmental", "round":
			var radius: float = (span_m * span_m + 4.0 * rise_m * rise_m) / (8.0 * rise_m)
			var horizontal_offset: float = x_position - span_m * 0.5
			return rise_m - radius + sqrt(maxf(
				0.0, radius * radius - horizontal_offset * horizontal_offset
			))
		_:
			return 4.0 * rise_m * u * (1.0 - u)


static func _beam_moment(
	x_position: float,
	left_reaction: float,
	loads: Array[Dictionary]
) -> float:
	var moment: float = left_reaction * x_position
	for load in loads:
		var distance: float = x_position - float(load["x_m"])
		if distance > 0.0:
			moment -= float(load["force_n"]) * distance
	return moment


static func evaluate_foundation_bearing(
	vertical_load_n: float,
	moment_nm: float,
	width_m: float,
	depth_m: float,
	allowable_bearing_pressure_pa: float = 250000.0,
	subgrade_modulus_n_m3: float = 50000000.0
) -> Dictionary:
	if vertical_load_n <= 0.0:
		return {"error": "Foundation vertical load must be positive."}
	if width_m <= 0.0 or depth_m <= 0.0:
		return {"error": "Foundation dimensions must be positive."}
	if allowable_bearing_pressure_pa <= 0.0 or subgrade_modulus_n_m3 <= 0.0:
		return {"error": "Foundation soil parameters must be positive."}

	var eccentricity: float = absf(moment_nm) / vertical_load_n
	var average_pressure: float = vertical_load_n / (width_m * depth_m)
	var middle_third_limit: float = width_m / 6.0
	var half_width: float = width_m * 0.5
	var contact_width: float = 0.0
	var minimum_pressure: Variant = null
	var maximum_pressure: Variant = null
	var contact_state: String = "no_static_contact"
	if eccentricity >= half_width:
		contact_state = "no_static_contact"
	elif eccentricity <= middle_third_limit:
		contact_state = "full_compression"
		contact_width = width_m
		minimum_pressure = average_pressure * (1.0 - 6.0 * eccentricity / width_m)
		maximum_pressure = average_pressure * (1.0 + 6.0 * eccentricity / width_m)
	else:
		contact_state = "partial_compression"
		contact_width = 3.0 * (half_width - eccentricity)
		minimum_pressure = 0.0
		maximum_pressure = 2.0 * vertical_load_n / (contact_width * depth_m)

	var contact_exists: bool = contact_width > 0.0
	var bearing_capacity_ok: bool = (
		contact_exists and float(maximum_pressure) <= allowable_bearing_pressure_pa
	)
	return {
		"vertical_load_n": vertical_load_n,
		"moment_nm": moment_nm,
		"eccentricity_m": eccentricity,
		"middle_third_limit_m": middle_third_limit,
		"middle_third_ok": eccentricity <= middle_third_limit,
		"contact_state": contact_state,
		"contact_width_m": contact_width,
		"contact_area_m2": contact_width * depth_m,
		"average_pressure_pa": average_pressure,
		"minimum_pressure_pa": minimum_pressure,
		"maximum_pressure_pa": maximum_pressure,
		"allowable_bearing_pressure_pa": allowable_bearing_pressure_pa,
		"bearing_capacity_ok": bearing_capacity_ok,
		"estimated_settlement_m": average_pressure / subgrade_modulus_n_m3,
		"stable": contact_exists and bearing_capacity_ok
	}


static func evaluate_masonry_joint_contact(
	normal_force_n: float,
	shear_force_n: float,
	moment_nm: float,
	joint_length_m: float,
	joint_depth_m: float,
	friction_coefficient: float = 0.60,
	cohesion_pa: float = 0.0,
	compressive_strength_pa: float = 20000000.0
) -> Dictionary:
	if joint_length_m <= 0.0 or joint_depth_m <= 0.0:
		return {"error": "Joint dimensions must be positive."}
	if friction_coefficient < 0.0 or cohesion_pa < 0.0:
		return {"error": "Joint friction and cohesion must be non-negative."}
	if compressive_strength_pa <= 0.0:
		return {"error": "Joint compressive strength must be positive."}

	if normal_force_n <= 0.0:
		return {
			"normal_force_n": normal_force_n,
			"shear_force_n": absf(shear_force_n),
			"moment_nm": moment_nm,
			"contact_state": "open",
			"contact_width_m": 0.0,
			"contact_area_m2": 0.0,
			"maximum_pressure_pa": null,
			"compression_ok": false,
			"friction_capacity_n": 0.0,
			"cohesion_capacity_n": 0.0,
			"shear_capacity_n": 0.0,
			"sliding_safety_factor": 0.0 if not is_zero_approx(shear_force_n) else null,
			"sliding_ok": is_zero_approx(shear_force_n),
			"stable": false
		}

	var bearing: Dictionary = evaluate_foundation_bearing(
		normal_force_n, moment_nm, joint_length_m, joint_depth_m,
		compressive_strength_pa, 50000000.0
	)
	if bearing.has("error"):
		return bearing
	var contact_area: float = float(bearing["contact_area_m2"])
	var friction_capacity: float = friction_coefficient * normal_force_n
	var cohesion_capacity: float = cohesion_pa * contact_area
	var shear_capacity: float = friction_capacity + cohesion_capacity
	var shear_demand: float = absf(shear_force_n)
	var sliding_sf: Variant = null if is_zero_approx(shear_demand) else shear_capacity / shear_demand
	var sliding_ok: bool = (
		true if is_zero_approx(shear_demand) else float(sliding_sf) >= 1.0
	)
	var compression_ok: bool = bool(bearing["bearing_capacity_ok"])
	var contact_ok: bool = str(bearing["contact_state"]) != "no_static_contact"
	return {
		"normal_force_n": normal_force_n,
		"shear_force_n": shear_demand,
		"moment_nm": moment_nm,
		"contact_state": bearing["contact_state"],
		"contact_width_m": bearing["contact_width_m"],
		"contact_area_m2": contact_area,
		"eccentricity_m": bearing["eccentricity_m"],
		"maximum_pressure_pa": bearing["maximum_pressure_pa"],
		"compressive_strength_pa": compressive_strength_pa,
		"compression_ok": compression_ok,
		"friction_coefficient": friction_coefficient,
		"friction_capacity_n": friction_capacity,
		"cohesion_pa": cohesion_pa,
		"cohesion_capacity_n": cohesion_capacity,
		"shear_capacity_n": shear_capacity,
		"sliding_safety_factor": sliding_sf,
		"sliding_ok": sliding_ok,
		"stable": contact_ok and compression_ok and sliding_ok
	}


static func evaluate_masonry_stack(
	courses: Array[Dictionary],
	friction_coefficient: float = 0.60,
	cohesion_pa: float = 0.0,
	compressive_strength_pa: float = 20000000.0
) -> Dictionary:
	if courses.size() < 2:
		return {"error": "Masonry stack must contain at least two courses."}
	if friction_coefficient < 0.0 or cohesion_pa < 0.0 or compressive_strength_pa <= 0.0:
		return {"error": "Masonry joint material parameters are invalid."}

	for course_index in range(courses.size()):
		var course: Dictionary = courses[course_index]
		var height_m: float = float(course.get("height_m", 0.0))
		var width_m: float = float(course.get("width_m", 0.0))
		var depth_m: float = float(course.get("depth_m", 0.0))
		var weight_n: float = float(course.get("weight_n", 0.0))
		var vertical_load_n: float = float(course.get("vertical_load_n", 0.0))
		if height_m <= 0.0 or width_m <= 0.0 or depth_m <= 0.0:
			return {"error": "Course %d dimensions must be positive." % course_index}
		if weight_n < 0.0 or vertical_load_n < 0.0:
			return {"error": "Course %d vertical loads must be non-negative." % course_index}
		if course.has("lateral_load_height_m"):
			var lateral_height: float = float(course["lateral_load_height_m"])
			if lateral_height < 0.0 or lateral_height > height_m:
				return {"error": "Course %d lateral load height is outside the course." % course_index}

	var joint_results: Array[Dictionary] = []
	for joint_index in range(courses.size() - 1):
		var normal_force_n: float = 0.0
		var shear_force_n: float = 0.0
		var moment_nm: float = 0.0
		var height_above_joint_m: float = 0.0
		for upper_index in range(joint_index + 1, courses.size()):
			var upper_course: Dictionary = courses[upper_index]
			var course_height: float = float(upper_course["height_m"])
			var vertical_load: float = float(upper_course.get("vertical_load_n", 0.0))
			var lateral_load: float = float(upper_course.get("lateral_load_n", 0.0))
			var lateral_height: float = float(
				upper_course.get("lateral_load_height_m", course_height * 0.5)
			)
			normal_force_n += float(upper_course.get("weight_n", 0.0)) + vertical_load
			shear_force_n += lateral_load
			moment_nm += (
				float(upper_course.get("applied_moment_nm", 0.0))
				+ lateral_load * (height_above_joint_m + lateral_height)
				+ vertical_load * float(upper_course.get("vertical_load_eccentricity_m", 0.0))
			)
			height_above_joint_m += course_height

		var lower_course: Dictionary = courses[joint_index]
		var upper_course: Dictionary = courses[joint_index + 1]
		var joint_length_m: float = minf(
			float(lower_course["width_m"]), float(upper_course["width_m"])
		)
		var joint_depth_m: float = minf(
			float(lower_course["depth_m"]), float(upper_course["depth_m"])
		)
		var contact: Dictionary = evaluate_masonry_joint_contact(
			normal_force_n, shear_force_n, moment_nm,
			joint_length_m, joint_depth_m,
			friction_coefficient, cohesion_pa, compressive_strength_pa
		)
		if contact.has("error"):
			return contact
		joint_results.append({
			"lower_course_index": joint_index,
			"upper_course_index": joint_index + 1,
			"normal_force_n": normal_force_n,
			"shear_force_n": shear_force_n,
			"moment_nm": moment_nm,
			"joint_length_m": joint_length_m,
			"joint_depth_m": joint_depth_m,
			"contact": contact,
			"stable": bool(contact["stable"])
		})

	var stable_joint_count: int = 0
	for joint in joint_results:
		if bool(joint["stable"]):
			stable_joint_count += 1
	return {
		"course_count": courses.size(),
		"joint_count": joint_results.size(),
		"stable_joint_count": stable_joint_count,
		"failed_joint_count": joint_results.size() - stable_joint_count,
		"stable": stable_joint_count == joint_results.size(),
		"joints": joint_results,
		"equilibrium_note": "Each joint resultant is accumulated from all applied loads above that interface; the stack is a centred planar free-body model."
	}


static func evaluate_abutment(
	vertical_reaction_n: float,
	horizontal_thrust_n: float,
	width_m: float,
	depth_m: float,
	height_m: float,
	density_kg_m3: float = 2200.0,
	friction_coefficient: float = 0.60,
	load_height_m: float = -1.0,
	allowable_bearing_pressure_pa: float = 250000.0,
	subgrade_modulus_n_m3: float = 50000000.0
) -> Dictionary:
	# Rigid-pier gameplay approximation. It checks sliding and overturning
	# under vertical reaction plus pier self-weight. It does not model soil,
	# eccentric contact pressure, masonry joints, or structural safety factors.
	if vertical_reaction_n < 0.0 or horizontal_thrust_n < 0.0:
		return {"error": "Abutment reactions must be non-negative."}
	if width_m <= 0.0 or depth_m <= 0.0 or height_m <= 0.0:
		return {"error": "Abutment dimensions must be positive."}
	if density_kg_m3 <= 0.0:
		return {"error": "Abutment density must be positive."}
	if friction_coefficient <= 0.0 or friction_coefficient > 1.0:
		return {"error": "Friction coefficient must be in (0, 1]."}
	var application_height: float = height_m if load_height_m < 0.0 else load_height_m
	if application_height < 0.0:
		return {"error": "Load height must be non-negative."}

	var pier_weight: float = width_m * depth_m * height_m * density_kg_m3 * 9.80665
	var normal_force: float = vertical_reaction_n + pier_weight
	var sliding_capacity: float = friction_coefficient * normal_force
	var sliding_sf: float = INF if horizontal_thrust_n <= 0.0 else sliding_capacity / horizontal_thrust_n
	var overturning_resistance: float = normal_force * width_m * 0.5
	var overturning_demand: float = horizontal_thrust_n * application_height
	var overturning_sf: float = INF if overturning_demand <= 0.0 else overturning_resistance / overturning_demand
	var sliding_ok: bool = sliding_sf >= 1.0
	var overturning_ok: bool = overturning_sf >= 1.0
	var foundation_bearing: Dictionary = evaluate_foundation_bearing(
		normal_force, overturning_demand, width_m, depth_m,
		allowable_bearing_pressure_pa, subgrade_modulus_n_m3
	)
	if foundation_bearing.has("error"):
		return foundation_bearing
	return {
		"vertical_reaction_n": vertical_reaction_n,
		"horizontal_thrust_n": horizontal_thrust_n,
		"pier_weight_n": pier_weight,
		"normal_force_n": normal_force,
		"sliding_capacity_n": sliding_capacity,
		"sliding_safety_factor": sliding_sf,
		"overturning_resistance_nm": overturning_resistance,
		"overturning_demand_nm": overturning_demand,
		"overturning_safety_factor": overturning_sf,
		"sliding_ok": sliding_ok,
		"overturning_ok": overturning_ok,
		"foundation_bearing": foundation_bearing,
		"stable": sliding_ok and overturning_ok and bool(foundation_bearing["stable"])
	}
