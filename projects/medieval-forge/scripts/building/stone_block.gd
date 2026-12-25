extends StaticBody3D
class_name StoneBlock

var block_id: String = ""
var grid_cell: Vector3i = Vector3i.ZERO
var material_type: String = "sandstone"
var mass_kg: float = 2200.0
var compressive_strength_pa: float = 30.0e6
var bearing_area_m2: float = 0.92
var joint_efficiency: float = 0.22


func configure(new_id: String, cell: Vector3i, stone_type: String = "sandstone") -> void:
	block_id = new_id
	grid_cell = cell
	material_type = stone_type
	global_position = Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)


func _ready() -> void:
	name = "StoneBlock_%s" % block_id
	var block_mesh := BoxMesh.new()
	block_mesh.size = Vector3.ONE * 0.98
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = block_mesh

	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = _material_colour(material_type)
	stone_material.roughness = 0.94
	mesh_instance.material_override = stone_material
	add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * 0.98
	collision.shape = shape
	add_child(collision)


func solver_record() -> Dictionary:
	return {
		"id": block_id,
		"cell": grid_cell,
		"mass_kg": mass_kg,
		"compressive_strength_pa": compressive_strength_pa,
		"bearing_area_m2": bearing_area_m2,
		"joint_efficiency": joint_efficiency
	}


func spawn_debris() -> void:
	var debris := RigidBody3D.new()
	debris.name = "FallenMasonry_%s" % block_id
	debris.mass = mass_kg

	var block_mesh := BoxMesh.new()
	block_mesh.size = Vector3.ONE * 0.98
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = block_mesh
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = _material_colour(material_type)
	stone_material.roughness = 0.94
	mesh_instance.material_override = stone_material
	debris.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * 0.98
	collision.shape = shape
	debris.add_child(collision)

	get_parent().add_child(debris)
	debris.global_transform = global_transform
	debris.apply_central_impulse(Vector3(0.0, -0.2, 0.0))
	queue_free()


func _material_colour(stone_type: String) -> Color:
	match stone_type:
		"limestone":
			return Color(0.72, 0.68, 0.56)
		"granite":
			return Color(0.43, 0.43, 0.42)
		_:
			return Color(0.66, 0.57, 0.43)
