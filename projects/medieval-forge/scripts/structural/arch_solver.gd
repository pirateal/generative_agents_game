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
	point_loads: Array[Dictionary] = []
) -> Dictionary:
	if span_m <= 0.0:
		return {"error": "Arch span must be positive."}
	if rise_m <= 0.0:
		return {"error": "Arch rise must be positive."}
	if ring_thickness_m <= 0.0:
		return {"error": "Arch ring thickness must be positive."}
	if voussoir_weights_n.size() < 3:
		return {"error": "At least three voussoirs are required."}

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
	var horizontal_thrust: float = crown_moment / rise_m
	if horizontal_thrust <= 0.0:
		return {"error": "Horizontal abutment thrust must be positive."}

	var half_thickness: float = ring_thickness_m * 0.5
	var maximum_deviation: float = 0.0
	var samples: Array[Dictionary] = []
	var all_inside := true

	for joint_index in range(n + 1):
		var x_position: float = float(joint_index) * segment_length
		var arch_y: float = (
			4.0 * rise_m * x_position * (span_m - x_position)
			/ (span_m * span_m)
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
		"rise_m": rise_m,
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
