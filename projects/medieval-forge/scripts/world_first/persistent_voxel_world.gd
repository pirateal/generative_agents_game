extends Node3D
class_name PersistentVoxelWorld

const MaterialCatalog = preload("res://scripts/world_first/material_catalog.gd")
const WORLD_RADIUS: int = 40
const WORLD_WIDTH: int = WORLD_RADIUS * 2
const CELL_SIZE: float = 1.0
const DEFAULT_SAVE_PATH: String = "user://embodied_world_state.json"

var world_seed: int = 1701
var persistence_path: String = DEFAULT_SAVE_PATH
var _heights: PackedInt32Array = PackedInt32Array()
var _resources: Array[Dictionary] = []
var _structure_voxels: Dictionary = {}
var _structure_root: Node3D
var _resource_root: Node3D
var _loaded_from_disk: bool = false


func _ready() -> void:
	_build_natural_landscape()
	_build_natural_resources()
	_structure_root = Node3D.new()
	_structure_root.name = "StandingWork"
	add_child(_structure_root)
	_resource_root = Node3D.new()
	_resource_root.name = "Matter"
	add_child(_resource_root)
	_load_persistent_edits()


func height_at(world_x: float, world_z: float) -> float:
	var gx := clampi(floori(world_x) + WORLD_RADIUS, 0, WORLD_WIDTH - 1)
	var gz := clampi(floori(world_z) + WORLD_RADIUS, 0, WORLD_WIDTH - 1)
	return float(_heights[gz * WORLD_WIDTH + gx] + 1)


func get_local_observations(observer_position: Vector3, radius: float) -> Array[Dictionary]:
	var visible: Array[Dictionary] = []
	for resource in _resources:
		var available := float(resource.get("available_kg", 0.0))
		if available <= 0.0:
			continue
		var resource_position: Vector3 = resource["position"]
		var distance := observer_position.distance_to(resource_position)
		if distance > radius:
			continue
		visible.append({
			"resource_type": String(resource["resource_type"]),
			"position": resource_position,
			"available_kg": available,
			"distance": distance
		})
	visible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["distance"]) < float(b["distance"])
	)
	return visible


func harvest_nearby(resource_type: String, observer_position: Vector3, amount_kg: float) -> float:
	if amount_kg <= 0.0:
		return 0.0
	var chosen_index := -1
	var nearest_distance := 2.4
	for i in range(_resources.size()):
		var resource := _resources[i]
		if String(resource["resource_type"]) != resource_type:
			continue
		if float(resource["available_kg"]) <= 0.0:
			continue
		var distance: float = observer_position.distance_to(resource["position"])
		if distance <= nearest_distance:
			nearest_distance = distance
			chosen_index = i
	if chosen_index < 0:
		return 0.0

	var resource: Dictionary = _resources[chosen_index]
	var gathered := minf(amount_kg, float(resource["available_kg"]))
	resource["available_kg"] = float(resource["available_kg"]) - gathered
	_resources[chosen_index] = resource
	var node: Node3D = resource.get("node")
	if node != null:
		var remaining_fraction := clampf(float(resource["available_kg"]) / maxf(1.0, float(resource["initial_kg"])), 0.0, 1.0)
		node.scale = Vector3.ONE * maxf(0.05, remaining_fraction)
		if remaining_fraction <= 0.01:
			node.visible = false
	return gathered


func drink_nearby(observer_position: Vector3, litres: float) -> float:
	var water_kg := harvest_nearby("water", observer_position, litres)
	return water_kg


func place_voxel(cell: Vector3i, material: String, inventory: Dictionary) -> bool:
	if not MaterialCatalog.is_valid_material(material):
		return false
	if material in ["grass", "soil", "water", "grain"]:
		return false
	if _structure_voxels.has(cell):
		return false
	if not _has_support(cell):
		return false

	var inventory_key := _inventory_key(material)
	var mass := MaterialCatalog.mass_for_block(material)
	if mass <= 0.0 or float(inventory.get(inventory_key, 0.0)) + 0.001 < mass:
		return false

	inventory[inventory_key] = float(inventory.get(inventory_key, 0.0)) - mass
	_create_structure_voxel(cell, material)
	_structure_voxels[cell] = material
	return true


func _has_support(cell: Vector3i) -> bool:
	var below := Vector3i(cell.x, cell.y - 1, cell.z)
	if _structure_voxels.has(below):
		return true
	var block_bottom := float(cell.y) * MaterialCatalog.BLOCK_EDGE_METRES
	var world_x := float(cell.x) * MaterialCatalog.BLOCK_EDGE_METRES
	var world_z := float(cell.z) * MaterialCatalog.BLOCK_EDGE_METRES
	return block_bottom <= height_at(world_x, world_z) + 0.02 and block_bottom >= height_at(world_x, world_z) - 0.02


func _inventory_key(material: String) -> String:
	match material:
		"timber":
			return "timber_kg"
		"stone":
			return "stone_kg"
		"ore":
			return "ore_kg"
		"grain":
			return "grain_kg"
		_:
			return ""


func _create_structure_voxel(cell: Vector3i, material: String) -> void:
	var body := StaticBody3D.new()
	body.name = "Standing_%s_%d_%d_%d" % [material, cell.x, cell.y, cell.z]
	var edge := MaterialCatalog.BLOCK_EDGE_METRES
	body.position = Vector3(cell) * edge + Vector3.ONE * edge * 0.5

	var block_mesh := BoxMesh.new()
	block_mesh.size = Vector3.ONE * edge * 0.98
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = block_mesh
	mesh_instance.material_override = _material(material)
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * edge
	collision.shape = shape
	body.add_child(collision)
	_structure_root.add_child(body)


func export_edits() -> Array[Dictionary]:
	var edits: Array[Dictionary] = []
	for key in _structure_voxels:
		var cell: Vector3i = key
		edits.append({
			"cell": [cell.x, cell.y, cell.z],
			"material": String(_structure_voxels[key])
		})
	return edits


func restore_edits(edits: Array) -> int:
	var restored := 0
	for edit in edits:
		if not edit is Dictionary:
			continue
		var coordinates: Array = edit.get("cell", [])
		if coordinates.size() != 3:
			continue
		var cell := Vector3i(int(coordinates[0]), int(coordinates[1]), int(coordinates[2]))
		var material := String(edit.get("material", ""))
		if not MaterialCatalog.is_valid_material(material) or material in ["grass", "soil", "water", "grain"]:
			continue
		if _structure_voxels.has(cell) or not _has_support(cell):
			continue
		_structure_voxels[cell] = material
		_create_structure_voxel(cell, material)
		restored += 1
	return restored


func save_world(path: String = "") -> bool:
	var destination := path if not path.is_empty() else persistence_path
	var file := FileAccess.open(destination, FileAccess.WRITE)
	if file == null:
		return false
	var snapshot := {
		"world_seed": world_seed,
		"edits": export_edits()
	}
	file.store_string(JSON.stringify(snapshot))
	file.close()
	return true


func load_world(path: String = "") -> int:
	var source := path if not path.is_empty() else persistence_path
	if not FileAccess.file_exists(source):
		return 0
	var file := FileAccess.open(source, FileAccess.READ)
	if file == null:
		return 0
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return 0
	var snapshot: Dictionary = parsed
	if int(snapshot.get("world_seed", world_seed)) != world_seed:
		return 0
	var edits: Array = snapshot.get("edits", [])
	return restore_edits(edits)


func _load_persistent_edits() -> void:
	if _loaded_from_disk:
		return
	_loaded_from_disk = true
	load_world()


func _build_natural_landscape() -> void:
	_heights.resize(WORLD_WIDTH * WORLD_WIDTH)
	var offsets := float(world_seed % 97) * 0.013
	for z in range(WORLD_WIDTH):
		for x in range(WORLD_WIDTH):
			var wx := float(x - WORLD_RADIUS)
			var wz := float(z - WORLD_RADIUS)
			var broad := sin((wx + offsets) * 0.043) * 4.0
			var rolling := cos((wz - offsets) * 0.051) * 3.2
			var ridge := sin((wx + wz) * 0.073) * 1.8
			var basin := -2.4 * exp(-((wx + 17.0) * (wx + 17.0) + (wz + 11.0) * (wz + 11.0)) / 180.0)
			_heights[z * WORLD_WIDTH + x] = clampi(roundi(7.0 + broad + rolling + ridge + basin), 1, 16)

	var tools: Dictionary = {}
	for material in ["grass", "soil", "stone"]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(_material(material))
		tools[material] = tool
	var collision_tool := SurfaceTool.new()
	collision_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	for z in range(WORLD_WIDTH):
		for x in range(WORLD_WIDTH):
			var h := _heights[z * WORLD_WIDTH + x]
			var wx := float(x - WORLD_RADIUS)
			var wz := float(z - WORLD_RADIUS)
			var variation := 0.93 + float((x * 17 + z * 31) % 13) * 0.012
			var top_material := "grass"
			if h <= 3 or ((x * 11 + z * 7) % 89 == 0):
				top_material = "stone"
			_add_quad(tools[top_material], [
				Vector3(wx, h + 1.0, wz),
				Vector3(wx, h + 1.0, wz + 1.0),
				Vector3(wx + 1.0, h + 1.0, wz + 1.0),
				Vector3(wx + 1.0, h + 1.0, wz)
			], Vector3.UP, Color(variation, variation, variation))
			_add_quad(collision_tool, [
				Vector3(wx, h + 1.0, wz),
				Vector3(wx, h + 1.0, wz + 1.0),
				Vector3(wx + 1.0, h + 1.0, wz + 1.0),
				Vector3(wx + 1.0, h + 1.0, wz)
			], Vector3.UP, Color.WHITE)

			var side_material := "soil" if h > 4 else "stone"
			var neighbour_height := _grid_height(x + 1, z)
			if neighbour_height < h:
				_add_vertical_side(tools[side_material], wx + 1.0, wz, wz + 1.0, neighbour_height + 1.0, h + 1.0, Vector3.RIGHT)
			neighbour_height = _grid_height(x - 1, z)
			if neighbour_height < h:
				_add_vertical_side_x(tools[side_material], wx, wz, wz + 1.0, neighbour_height + 1.0, h + 1.0, Vector3.LEFT)
			neighbour_height = _grid_height(x, z + 1)
			if neighbour_height < h:
				_add_vertical_side_z(tools[side_material], wx, wz + 1.0, wx + 1.0, neighbour_height + 1.0, h + 1.0, Vector3.FORWARD)
			neighbour_height = _grid_height(x, z - 1)
			if neighbour_height < h:
				_add_vertical_side_z(tools[side_material], wx, wz, wx + 1.0, neighbour_height + 1.0, h + 1.0, Vector3.BACK)

	for material in tools:
		var mesh := tools[material].commit()
		if mesh.get_surface_count() == 0:
			continue
		var instance := MeshInstance3D.new()
		instance.name = "VoxelTerrain_%s" % material
		instance.mesh = mesh
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(instance)

	var terrain_mesh := collision_tool.commit()
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "NaturalGroundCollision"
	var terrain_collision := CollisionShape3D.new()
	terrain_collision.shape = terrain_mesh.create_trimesh_shape()
	terrain_body.add_child(terrain_collision)
	add_child(terrain_body)


func _grid_height(x: int, z: int) -> int:
	if x < 0 or z < 0 or x >= WORLD_WIDTH or z >= WORLD_WIDTH:
		return -8
	return _heights[z * WORLD_WIDTH + x]


func _add_vertical_side(
	tool: SurfaceTool,
	x: float,
	z0: float,
	z1: float,
	bottom: float,
	top: float,
	normal: Vector3
) -> void:
	_add_quad(tool, [
		Vector3(x, bottom, z0), Vector3(x, top, z0),
		Vector3(x, top, z1), Vector3(x, bottom, z1)
	], normal, Color(0.86, 0.86, 0.86))


func _add_vertical_side_x(
	tool: SurfaceTool,
	x: float,
	z0: float,
	z1: float,
	bottom: float,
	top: float,
	normal: Vector3
) -> void:
	_add_quad(tool, [
		Vector3(x, bottom, z1), Vector3(x, top, z1),
		Vector3(x, top, z0), Vector3(x, bottom, z0)
	], normal, Color(0.83, 0.83, 0.83))


func _add_vertical_side_z(
	tool: SurfaceTool,
	x0: float,
	z: float,
	x1: float,
	bottom: float,
	top: float,
	normal: Vector3
) -> void:
	var corners: Array[Vector3]
	if normal == Vector3.FORWARD:
		corners = [
			Vector3(x1, bottom, z), Vector3(x1, top, z),
			Vector3(x0, top, z), Vector3(x0, bottom, z)
		]
	else:
		corners = [
			Vector3(x0, bottom, z), Vector3(x0, top, z),
			Vector3(x1, top, z), Vector3(x1, bottom, z)
		]
	_add_quad(tool, corners, normal, Color(0.86, 0.86, 0.86))


func _add_quad(tool: SurfaceTool, corners: Array[Vector3], normal: Vector3, vertex_colour: Color) -> void:
	var triangles := [0, 1, 2, 0, 2, 3]
	for index in triangles:
		tool.set_normal(normal)
		tool.set_color(vertex_colour)
		tool.add_vertex(corners[index])


func _build_natural_resources() -> void:
	var pond := MeshInstance3D.new()
	pond.name = "FreshWater"
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(12.0, 10.0)
	pond.mesh = water_mesh
	pond.position = Vector3(-17.0, height_at(-17.0, -11.0) + 0.05, -11.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.10, 0.32, 0.43, 0.80)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.12
	water_material.metallic = 0.05
	pond.material_override = water_material
	add_child(pond)
	_add_resource("water", pond.position, 600.0, pond)

	for position in [
		Vector3(10.0, height_at(10.0, 12.0), 12.0),
		Vector3(15.0, height_at(15.0, 8.0), 8.0),
		Vector3(5.0, height_at(5.0, 20.0), 20.0),
		Vector3(-4.0, height_at(-4.0, 23.0), 23.0),
		Vector3(23.0, height_at(23.0, -8.0), -8.0)
	]:
		_add_tree_resource(position)

	for position in [
		Vector3(-10.0, height_at(-10.0, 13.0), 13.0),
		Vector3(-23.0, height_at(-23.0, 9.0), 9.0),
		Vector3(26.0, height_at(26.0, 16.0), 16.0)
	]:
		_add_rock_resource(position, "stone", 520.0)

	_add_rock_resource(Vector3(-28.0, height_at(-28.0, 0.0), 0.0), "ore", 180.0)

	for position in [
		Vector3(15.0, height_at(15.0, -12.0), -12.0),
		Vector3(20.0, height_at(20.0, -15.0), -15.0)
	]:
		_add_grain_resource(position)


func _add_tree_resource(position: Vector3) -> void:
	var tree := StaticBody3D.new()
	tree.name = "WildTimber"
	tree.position = position
	var trunk_material := _material("timber")
	for y in range(4):
		_add_cube_mesh(tree, Vector3(0.0, 0.25 + float(y) * 0.5, 0.0), Vector3(0.48, 0.5, 0.48), trunk_material)
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.15, 0.29, 0.12)
	for offset in [Vector3(0.0, 2.6, 0.0), Vector3(0.55, 2.3, 0.0), Vector3(-0.5, 2.35, 0.2), Vector3(0.0, 2.35, -0.55)]:
		_add_cube_mesh(tree, offset, Vector3.ONE * 1.25, leaf_material)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 2.4
	shape.shape = capsule
	shape.position.y = 0.85
	tree.add_child(shape)
	_resource_root.add_child(tree)
	_add_resource("timber", position + Vector3(0.0, 1.0, 0.0), 210.0, tree)


func _add_rock_resource(position: Vector3, material: String, mass_kg: float) -> void:
	var rock := StaticBody3D.new()
	rock.name = "Natural_%s" % material
	rock.position = position
	var base_material := _material(material)
	for offset in [
		Vector3.ZERO,
		Vector3(0.42, 0.22, 0.0),
		Vector3(-0.38, 0.15, 0.24),
		Vector3(0.1, 0.35, -0.38)
	]:
		_add_cube_mesh(rock, offset, Vector3(0.78, 0.62, 0.72), base_material)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 0.8, 1.1)
	collision.shape = shape
	collision.position.y = 0.25
	rock.add_child(collision)
	_resource_root.add_child(rock)
	_add_resource(material, position + Vector3(0.0, 0.4, 0.0), mass_kg, rock)


func _add_grain_resource(position: Vector3) -> void:
	var patch := Node3D.new()
	patch.name = "WildGrain"
	patch.position = position
	var grain_material := _material("grain")
	var random := RandomNumberGenerator.new()
	random.seed = int((position.x * 97.0 + position.z * 31.0) * 1000.0) + world_seed
	for i in range(22):
		var stalk := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.025
		mesh.bottom_radius = 0.04
		mesh.height = random.randf_range(0.55, 0.9)
		stalk.mesh = mesh
		stalk.position = Vector3(random.randf_range(-1.0, 1.0), mesh.height * 0.5, random.randf_range(-1.0, 1.0))
		stalk.material_override = grain_material
		patch.add_child(stalk)
	_resource_root.add_child(patch)
	_add_resource("grain", position, 54.0, patch)


func _add_resource(resource_type: String, position: Vector3, mass_kg: float, node: Node3D) -> void:
	_resources.append({
		"resource_type": resource_type,
		"position": position,
		"available_kg": mass_kg,
		"initial_kg": mass_kg,
		"node": node
	})


func _add_cube_mesh(parent: Node3D, position: Vector3, size: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	instance.mesh = cube
	instance.position = position
	instance.material_override = material
	parent.add_child(instance)


func _material(material: String) -> StandardMaterial3D:
	var profile: Dictionary = MaterialCatalog.profile(material)
	var result := StandardMaterial3D.new()
	result.albedo_color = profile.get("colour", Color.MAGENTA)
	result.roughness = 0.92
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	result.vertex_color_use_as_albedo = true
	return result
