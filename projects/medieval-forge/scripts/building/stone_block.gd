extends StaticBody3D
class_name StoneBlock

var block_id: String = ""
var grid_cell: Vector3i = Vector3i.ZERO
var dimensions_cells: Vector3i = Vector3i.ONE
var material_type: String = "sandstone"
var mass_kg: float = 2200.0
var compressive_strength_pa: float = 30.0e6
var bearing_area_m2: float = 0.92
var joint_efficiency: float = 0.22


static func material_profile(stone_type: String) -> Dictionary:
	# Provisional gameplay defaults only; not sourced quarry measurements.
	match stone_type:
		"limestone":
			return {"density_kg_m3": 2500.0, "compressive_strength_pa": 55.0e6}
		"granite":
			return {"density_kg_m3": 2700.0, "compressive_strength_pa": 120.0e6}
		"brick":
			return {"density_kg_m3": 1800.0, "compressive_strength_pa": 20.0e6}
		_:
			return {"density_kg_m3": 2200.0, "compressive_strength_pa": 30.0e6}


func configure(
	new_id: String,
	cell: Vector3i,
	stone_type: String = "sandstone",
	new_dimensions: Vector3i = Vector3i.ONE
) -> void:
	block_id = new_id
	grid_cell = cell
	dimensions_cells = new_dimensions
	material_type = stone_type
	var profile: Dictionary = material_profile(material_type)
	var volume_m3: float = float(
		dimensions_cells.x * dimensions_cells.y * dimensions_cells.z
	)
	mass_kg = float(profile["density_kg_m3"]) * volume_m3
	compressive_strength_pa = float(profile["compressive_strength_pa"])
	position = Vector3(cell) + Vector3(dimensions_cells) * 0.5


func _ready() -> void:
	name = "StoneBlock_%s" % block_id
	var block_size := Vector3(dimensions_cells) * 0.98
	var block_mesh := BoxMesh.new()
	block_mesh.size = block_size
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = block_mesh

	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = _material_colour(material_type)
	stone_material.roughness = 0.94
	mesh_instance.material_override = stone_material
	add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = block_size
	collision.shape = shape
	add_child(collision)


func solver_record() -> Dictionary:
	return {
		"id": block_id,
		"cell": grid_cell,
		"dimensions_cells": dimensions_cells,
		"mass_kg": mass_kg,
		"compressive_strength_pa": compressive_strength_pa,
		"bearing_area_m2": bearing_area_m2 * float(dimensions_cells.x * dimensions_cells.z),
		"joint_efficiency": joint_efficiency
	}


func spawn_debris() -> void:
	var debris := RigidBody3D.new()
	debris.name = "FallenMasonry_%s" % block_id
	debris.mass = mass_kg

	var block_size := Vector3(dimensions_cells) * 0.98
	var block_mesh := BoxMesh.new()
	block_mesh.size = block_size
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = block_mesh
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = _material_colour(material_type)
	stone_material.roughness = 0.94
	mesh_instance.material_override = stone_material
	debris.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = block_size
	collision.shape = shape
	debris.add_child(collision)

	get_parent().add_child(debris)
	debris.global_transform = global_transform
	var direction_seed: int = absi(block_id.hash())
	var angle: float = float(direction_seed % 6283) / 1000.0
	var sideways := Vector3(cos(angle), 0.0, sin(angle))
	debris.apply_central_impulse(sideways * mass_kg * 0.10 + Vector3(0.0, mass_kg * 0.025, 0.0))
	debris.apply_torque_impulse(Vector3(
		float((direction_seed % 7) - 3),
		float((direction_seed % 5) - 2),
		float((direction_seed % 11) - 5)
	) * mass_kg * 0.08)
	queue_free()


func _material_colour(stone_type: String) -> Color:
	match stone_type:
		"limestone":
			return Color(0.72, 0.68, 0.56)
		"granite":
			return Color(0.43, 0.43, 0.42)
		"brick":
			return Color(0.52, 0.23, 0.16)
		_:
			return Color(0.66, 0.57, 0.43)
