extends Node3D
class_name VoxelTerrainRenderer

## Converts authoritative voxel data into visible chunk meshes and static
## collision. Meshes are disposable derived data; never save them as world state.

const VoxelTerrainDataScript = preload("res://scripts/world/voxel_terrain.gd")
const CHUNK_SIZE := VoxelTerrainDataScript.CHUNK_SIZE

var terrain = VoxelTerrainDataScript.new()
var _chunk_nodes: Dictionary = {}
var _grass_material: StandardMaterial3D
var _soil_material: StandardMaterial3D
var _rock_material: StandardMaterial3D


func _ready() -> void:
	_create_materials()


func generate_demo_landscape(radius: int = 48) -> void:
	## Deterministic rolling terrain with a level castle footprint and a low
	## surrounding valley. The centre stays flat so existing castle structures
	## and player spawn points remain valid.
	terrain = VoxelTerrainDataScript.new()
	for z in range(-radius, radius):
		for x in range(-radius, radius):
			var height := _surface_height(x, z)
			for y in range(-2, height + 1):
				var material_id := 1
				if y < height - 2:
					material_id = 3
				elif y < height:
					material_id = 2
				terrain.set_voxel(Vector3i(x, y, z), material_id)
	rebuild_all()


func get_terrain_data():
	return terrain


func excavate(world_cell: Vector3i) -> bool:
	if terrain.get_voxel(world_cell) == 0:
		return false
	terrain.set_voxel(world_cell, 0)
	_rebuild_affected_chunks(world_cell)
	return true


func place_voxel(world_cell: Vector3i, material_id: int = 2) -> bool:
	if material_id <= 0 or material_id > 255:
		return false
	if not terrain.set_voxel(world_cell, material_id):
		return false
	_rebuild_affected_chunks(world_cell)
	return true


func rebuild_all() -> void:
	for child in get_children():
		child.queue_free()
	_chunk_nodes.clear()
	var snapshot: Dictionary = terrain.to_snapshot()
	for record in snapshot.get("chunks", []):
		var values: Array = record.get("coord", [0, 0, 0])
		_rebuild_chunk(Vector3i(int(values[0]), int(values[1]), int(values[2])))


func _rebuild_affected_chunks(world_cell: Vector3i) -> void:
	var chunk := _chunk_coordinate(world_cell)
	var affected: Array[Vector3i] = [chunk]
	var local := world_cell - chunk * CHUNK_SIZE
	if local.x == 0:
		affected.append(chunk + Vector3i(-1, 0, 0))
	elif local.x == CHUNK_SIZE - 1:
		affected.append(chunk + Vector3i(1, 0, 0))
	if local.y == 0:
		affected.append(chunk + Vector3i(0, -1, 0))
	elif local.y == CHUNK_SIZE - 1:
		affected.append(chunk + Vector3i(0, 1, 0))
	if local.z == 0:
		affected.append(chunk + Vector3i(0, 0, -1))
	elif local.z == CHUNK_SIZE - 1:
		affected.append(chunk + Vector3i(0, 0, 1))
	for coordinate in affected:
		_rebuild_chunk(coordinate)


func _rebuild_chunk(coordinate: Vector3i) -> void:
	if _chunk_nodes.has(coordinate):
		var old_node: Node = _chunk_nodes[coordinate]
		_chunk_nodes.erase(coordinate)
		old_node.queue_free()
	if terrain.get_chunk_solid_voxel_count(coordinate) == 0:
		return
	var mesh: ArrayMesh = terrain.build_chunk_mesh(coordinate)
	if mesh.get_surface_count() == 0:
		return
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "VoxelChunk_%d_%d_%d" % [coordinate.x, coordinate.y, coordinate.z]
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _grass_material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var body := StaticBody3D.new()
	body.name = "TerrainCollision"
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	var chunk_root := Node3D.new()
	chunk_root.name = mesh_instance.name
	chunk_root.add_child(mesh_instance)
	chunk_root.add_child(body)
	add_child(chunk_root)
	_chunk_nodes[coordinate] = chunk_root


func _surface_height(x: int, z: int) -> int:
	var distance := Vector2(float(x), float(z)).length()
	if distance < 42.0:
		return -1
	var broad := sin(float(x) * 0.047) * 3.0 + cos(float(z) * 0.061) * 2.5
	var ridge := sin(float(x + z) * 0.025) * 2.0
	var radial := clampf((distance - 25.0) / 55.0, 0.0, 1.0)
	return clampi(roundi((broad + ridge) * radial + radial * 2.0), -1, 9)


func _chunk_coordinate(position: Vector3i) -> Vector3i:
	return Vector3i(
		floori(float(position.x) / CHUNK_SIZE),
		floori(float(position.y) / CHUNK_SIZE),
		floori(float(position.z) / CHUNK_SIZE)
	)


func _create_materials() -> void:
	if _grass_material != null:
		return
	_grass_material = StandardMaterial3D.new()
	_grass_material.albedo_color = Color(0.25, 0.34, 0.17)
	_grass_material.roughness = 1.0
	_soil_material = StandardMaterial3D.new()
	_soil_material.albedo_color = Color(0.34, 0.24, 0.15)
	_soil_material.roughness = 1.0
	_rock_material = StandardMaterial3D.new()
	_rock_material.albedo_color = Color(0.39, 0.40, 0.38)
	_rock_material.roughness = 0.96
