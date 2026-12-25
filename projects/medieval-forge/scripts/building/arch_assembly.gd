extends RefCounted
class_name ArchAssembly

const ArchSolverScript = preload("res://scripts/structural/arch_solver.gd")
const StoneBlockScript = preload("res://scripts/building/stone_block.gd")


static func build_arch(
	span_m: float,
	rise_m: float,
	ring_thickness_m: float,
	voussoir_count: int,
	depth_m: float,
	material_type: String = "sandstone",
	abutment_width_m: float = 3.0,
	abutment_height_m: float = 1.0,
	friction_coefficient: float = 0.60
) -> Dictionary:
	if voussoir_count < 3:
		return {"error": "At least three voussoirs are required."}
	if depth_m <= 0.0:
		return {"error": "Arch depth must be positive."}
	if abutment_width_m <= 0.0 or abutment_height_m <= 0.0:
		return {"error": "Abutment dimensions must be positive."}

	var profile: Dictionary = _material_profile(material_type)
	var segment_length: float = span_m / float(voussoir_count)
	var segment_volume: float = segment_length * ring_thickness_m * depth_m
	var segment_mass: float = float(profile["density_kg_m3"]) * segment_volume
	var weights: Array[float] = []
	for _index in range(voussoir_count):
		weights.append(segment_mass * 9.80665)

	var structural_result: Dictionary = ArchSolverScript.evaluate(
		span_m, rise_m, ring_thickness_m, weights
	)
	if structural_result.has("error"):
		return {"error": str(structural_result["error"])}
	if not bool(structural_result["stable"]):
		return {
			"error": "Arch thrust line leaves the configured masonry ring.",
			"structural_result": structural_result
		}

	var left_abutment := ArchSolverScript.evaluate_abutment(
		float(structural_result["left_vertical_reaction_n"]),
		float(structural_result["horizontal_abutment_thrust_n"]),
		abutment_width_m, depth_m, abutment_height_m,
		float(profile["density_kg_m3"]), friction_coefficient, abutment_height_m
	)
	var right_abutment := ArchSolverScript.evaluate_abutment(
		float(structural_result["right_vertical_reaction_n"]),
		float(structural_result["horizontal_abutment_thrust_n"]),
		abutment_width_m, depth_m, abutment_height_m,
		float(profile["density_kg_m3"]), friction_coefficient, abutment_height_m
	)
	if left_abutment.has("error") or right_abutment.has("error"):
		return {"error": "Abutment stability calculation failed."}
	if not bool(left_abutment["stable"]) or not bool(right_abutment["stable"]):
		return {
			"error": "Arch abutments fail sliding or overturning checks.",
			"structural_result": structural_result,
			"left_abutment": left_abutment,
			"right_abutment": right_abutment
		}

	var assembly := Node3D.new()
	assembly.name = "ParabolicArchAssembly"
	assembly.set_meta("span_m", span_m)
	assembly.set_meta("rise_m", rise_m)
	assembly.set_meta("ring_thickness_m", ring_thickness_m)
	assembly.set_meta("depth_m", depth_m)
	assembly.set_meta("material_type", material_type)
	assembly.set_meta("voussoir_count", voussoir_count)
	assembly.set_meta("abutment_width_m", abutment_width_m)
	assembly.set_meta("abutment_height_m", abutment_height_m)
	assembly.set_meta("friction_coefficient", friction_coefficient)
	assembly.set_meta("horizontal_abutment_thrust_n", structural_result["horizontal_abutment_thrust_n"])
	assembly.set_meta("left_sliding_safety_factor", left_abutment["sliding_safety_factor"])
	assembly.set_meta("right_sliding_safety_factor", right_abutment["sliding_safety_factor"])
	assembly.set_meta("left_overturning_safety_factor", left_abutment["overturning_safety_factor"])
	assembly.set_meta("right_overturning_safety_factor", right_abutment["overturning_safety_factor"])
	assembly.set_meta("thrust_line_overlay_enabled", true)

	_add_abutment_pier(assembly, -abutment_width_m * 0.5, abutment_width_m, abutment_height_m, depth_m, material_type)
	_add_abutment_pier(assembly, span_m + abutment_width_m * 0.5, abutment_width_m, abutment_height_m, depth_m, material_type)

	for index in range(voussoir_count):
		var x0: float = float(index) * segment_length
		var x1: float = float(index + 1) * segment_length
		_add_voussoir(
			assembly, index, x0, x1, span_m, rise_m,
			ring_thickness_m, depth_m, material_type
		)
	_add_thrust_line_overlay(assembly, structural_result["samples"], depth_m)

	return {
		"assembly": assembly,
		"structural_result": structural_result,
		"voussoir_count": voussoir_count,
		"horizontal_abutment_thrust_n": structural_result["horizontal_abutment_thrust_n"],
		"left_abutment": left_abutment,
		"right_abutment": right_abutment,
		"abutment_width_m": abutment_width_m
	}


static func _add_voussoir(
	parent: Node3D,
	index: int,
	x0: float,
	x1: float,
	span_m: float,
	rise_m: float,
	ring_thickness_m: float,
	depth_m: float,
	material_type: String
) -> void:
	var half_thickness := ring_thickness_m * 0.5
	var p0_curve := Vector2(x0, _arch_height(x0, span_m, rise_m))
	var p1_curve := Vector2(x1, _arch_height(x1, span_m, rise_m))
	var n0 := _arch_normal(x0, span_m, rise_m)
	var n1 := _arch_normal(x1, span_m, rise_m)

	var inner_left := p0_curve - n0 * half_thickness
	var inner_right := p1_curve - n1 * half_thickness
	var outer_right := p1_curve + n1 * half_thickness
	var outer_left := p0_curve + n0 * half_thickness

	var front_z := -depth_m * 0.5
	var back_z := depth_m * 0.5
	var p0 := Vector3(inner_left.x, inner_left.y, front_z)
	var p1 := Vector3(inner_right.x, inner_right.y, front_z)
	var p2 := Vector3(outer_right.x, outer_right.y, front_z)
	var p3 := Vector3(outer_left.x, outer_left.y, front_z)
	var p4 := Vector3(inner_left.x, inner_left.y, back_z)
	var p5 := Vector3(inner_right.x, inner_right.y, back_z)
	var p6 := Vector3(outer_right.x, outer_right.y, back_z)
	var p7 := Vector3(outer_left.x, outer_left.y, back_z)

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	_append_quad(vertices, normals, p3, p2, p1, p0)
	_append_quad(vertices, normals, p4, p5, p6, p7)
	_append_quad(vertices, normals, p0, p1, p5, p4)
	_append_quad(vertices, normals, p3, p7, p6, p2)
	_append_quad(vertices, normals, p0, p4, p7, p3)
	_append_quad(vertices, normals, p1, p2, p6, p5)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var arch_mesh := ArrayMesh.new()
	arch_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var body := StaticBody3D.new()
	body.name = "Voussoir_%02d" % index
	body.set_meta("voussoir_index", index)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = arch_mesh
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = _material_colour(material_type)
	stone_material.roughness = 0.94
	mesh_instance.material_override = stone_material
	body.add_child(mesh_instance)

	var convex := ConvexPolygonShape3D.new()
	convex.points = PackedVector3Array([p0, p1, p2, p3, p4, p5, p6, p7])
	var collision := CollisionShape3D.new()
	collision.shape = convex
	body.add_child(collision)
	parent.add_child(body)


static func _append_quad(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3
) -> void:
	var normal := (b - a).cross(c - a).normalized()
	vertices.append_array(PackedVector3Array([a, b, c, a, c, d]))
	normals.append_array(PackedVector3Array([
		normal, normal, normal, normal, normal, normal
	]))




static func _add_thrust_line_overlay(
	parent: Node3D,
	samples: Array,
	depth_m: float
) -> void:
	var overlay := Node3D.new()
	overlay.name = "ThrustLineOverlay"
	var line_material := StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color(1.0, 0.72, 0.12, 1.0)
	line_material.emission_enabled = true
	line_material.emission = Color(1.0, 0.48, 0.06, 1.0)
	line_material.emission_energy_multiplier = 0.65

	var front_z: float = -depth_m * 0.5 - 0.045
	for index in range(samples.size() - 1):
		var first: Dictionary = samples[index]
		var second: Dictionary = samples[index + 1]
		var point_a := Vector3(
			float(first["x_m"]),
			float(first["thrust_line_y_m"]),
			front_z
		)
		var point_b := Vector3(
			float(second["x_m"]),
			float(second["thrust_line_y_m"]),
			front_z
		)
		var direction: Vector3 = point_b - point_a
		var segment_length: float = direction.length()
		if segment_length <= 0.0001:
			continue

		var line_segment := MeshInstance3D.new()
		line_segment.name = "ThrustSegment_%02d" % index
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.025
		cylinder.bottom_radius = 0.025
		cylinder.height = segment_length
		cylinder.radial_segments = 6
		line_segment.mesh = cylinder
		line_segment.material_override = line_material
		line_segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line_segment.position = (point_a + point_b) * 0.5
		line_segment.quaternion = Quaternion(Vector3.UP, direction.normalized())
		overlay.add_child(line_segment)

	parent.add_child(overlay)


static func _add_abutment_pier(
	parent: Node3D,
	center_x: float,
	width_m: float,
	height_m: float,
	depth_m: float,
	material_type: String
) -> void:
	var body := StaticBody3D.new()
	body.name = "ArchAbutment"
	body.position = Vector3(center_x, -height_m * 0.5, 0.0)
	var pier_size := Vector3(width_m, height_m, depth_m)
	var mesh := BoxMesh.new()
	mesh.size = pier_size
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = _material_colour(material_type)
	stone_material.roughness = 0.94
	mesh_instance.material_override = stone_material
	body.add_child(mesh_instance)
	var shape := BoxShape3D.new()
	shape.size = pier_size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


static func _arch_height(x_position: float, span_m: float, rise_m: float) -> float:
	return 4.0 * rise_m * x_position * (span_m - x_position) / (span_m * span_m)


static func _arch_normal(x_position: float, span_m: float, rise_m: float) -> Vector2:
	var slope: float = 4.0 * rise_m * (span_m - 2.0 * x_position) / (span_m * span_m)
	return Vector2(-slope, 1.0).normalized()


static func _material_profile(material_type: String) -> Dictionary:
	return StoneBlockScript.material_profile(material_type)


static func _material_colour(material_type: String) -> Color:
	match material_type:
		"limestone":
			return Color(0.72, 0.68, 0.56)
		"granite":
			return Color(0.43, 0.43, 0.42)
		"brick":
			return Color(0.52, 0.23, 0.16)
		_:
			return Color(0.66, 0.57, 0.43)
