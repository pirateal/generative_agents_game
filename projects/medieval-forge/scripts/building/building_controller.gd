extends Node

const StoneBlockScript = preload("res://scripts/building/stone_block.gd")
const StructuralSolverScript = preload("res://scripts/structural/structural_solver.gd")
const BLUEPRINT_PATH := "user://blueprints/settlement.json"
const MATERIAL_TYPES := ["sandstone", "limestone", "granite", "brick"]

var _camera: Camera3D
var _blocks: Dictionary = {}
var _next_block_id: int = 1
var _grid_size: float = 1.0
var _selected_dimensions: Vector3i = Vector3i.ONE
var _selected_material: String = "sandstone"
var _preview_dimensions: Vector3i = Vector3i.ZERO
var _preview: MeshInstance3D
var _preview_material: StandardMaterial3D
var _structure_revision: int = 0
var _preview_cache_revision: int = -1
var _preview_cache_cell: Vector3i = Vector3i(-999999, -999999, -999999)
var _preview_cache_dimensions: Vector3i = Vector3i.ZERO
var _preview_cache_material: String = ""
var _preview_cache_value: bool = false


func _ready() -> void:
	_create_preview()


func configure(camera: Camera3D) -> void:
	_camera = camera


func _process(_delta: float) -> void:
	_update_preview()


func _input(event: InputEvent) -> void:
	if _camera == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_set_selected_dimensions(Vector3i.ONE)
			KEY_2:
				_set_selected_dimensions(Vector3i(2, 1, 1))
			KEY_3:
				_set_selected_dimensions(Vector3i(3, 1, 1))
			KEY_4:
				_set_selected_dimensions(Vector3i(1, 2, 1))
			KEY_R:
				_set_selected_dimensions(Vector3i(
					_selected_dimensions.z,
					_selected_dimensions.y,
					_selected_dimensions.x
				))
			KEY_F5:
				_save_blueprint()
			KEY_F9:
				_load_blueprint()
			KEY_T:
				_cycle_material()

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_try_place_block()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_try_remove_block()


func _create_preview() -> void:
	_preview = MeshInstance3D.new()
	_preview.name = "ConstructionPlacementPreview"
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_preview_material = StandardMaterial3D.new()
	_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview_material.albedo_color = Color(0.2, 0.9, 0.35, 0.38)
	_preview.material_override = _preview_material
	get_tree().current_scene.add_child(_preview)
	_preview.visible = false
	_update_preview_mesh()


func _set_selected_dimensions(dimensions: Vector3i) -> void:
	_selected_dimensions = dimensions
	_preview_cache_revision = -1
	_update_preview_mesh()


func _cycle_material() -> void:
	var current_index: int = MATERIAL_TYPES.find(_selected_material)
	_selected_material = MATERIAL_TYPES[(current_index + 1) % MATERIAL_TYPES.size()]
	_preview_cache_revision = -1
	print("Selected building material: %s" % _selected_material)


func _update_preview_mesh() -> void:
	if _preview == null or _preview_dimensions == _selected_dimensions:
		return
	var block_mesh := BoxMesh.new()
	block_mesh.size = Vector3(
		float(_selected_dimensions.x) * 0.98,
		float(_selected_dimensions.y) * 0.98,
		float(_selected_dimensions.z) * 0.98
	)
	_preview.mesh = block_mesh
	_preview_dimensions = _selected_dimensions


func _get_ray_hit() -> Dictionary:
	if _camera == null:
		return {}
	var viewport_size := get_viewport().get_visible_rect().size
	var screen_centre := viewport_size * 0.5
	var ray_origin := _camera.project_ray_origin(screen_centre)
	var ray_end := ray_origin + _camera.project_ray_normal(screen_centre) * 12.0
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [_camera.get_parent().get_rid()]
	return _camera.get_world_3d().direct_space_state.intersect_ray(query)


func _get_target_cell() -> Dictionary:
	var hit := _get_ray_hit()
	if hit.is_empty():
		return {}

	var target: Vector3 = hit["position"] + hit["normal"] * 0.51
	var cell := Vector3i(
		floori(target.x / _grid_size),
		maxi(0, floori(target.y / _grid_size)),
		floori(target.z / _grid_size)
	)
	return {"cell": cell}


func _update_preview() -> void:
	if _preview == null:
		return
	if _camera == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_preview.visible = false
		return

	var target := _get_target_cell()
	if target.is_empty():
		_preview.visible = false
		return

	var cell: Vector3i = target["cell"]
	_preview.position = Vector3(
		float(cell.x) + float(_selected_dimensions.x) * 0.5,
		float(cell.y) + float(_selected_dimensions.y) * 0.5,
		float(cell.z) + float(_selected_dimensions.z) * 0.5
	)
	_preview.visible = true
	if _candidate_is_stable(cell):
		_preview_material.albedo_color = Color(0.2, 0.9, 0.35, 0.38)
	else:
		_preview_material.albedo_color = Color(0.95, 0.18, 0.12, 0.38)


func _candidate_is_stable(cell: Vector3i) -> bool:
	if (
		_preview_cache_revision == _structure_revision
		and _preview_cache_cell == cell
		and _preview_cache_dimensions == _selected_dimensions
		and _preview_cache_material == _selected_material
	):
		return _preview_cache_value

	var valid := _evaluate_candidate(cell)
	_preview_cache_revision = _structure_revision
	_preview_cache_cell = cell
	_preview_cache_dimensions = _selected_dimensions
	_preview_cache_material = _selected_material
	_preview_cache_value = valid
	return valid


func _evaluate_candidate(cell: Vector3i) -> bool:
	if not _volume_is_clear(cell, _selected_dimensions):
		return false

	var records: Array[Dictionary] = []
	for block in _blocks.values():
		records.append(block.solver_record())

	var candidate_id := "__placement_preview__"
	var profile: Dictionary = StoneBlockScript.material_profile(_selected_material)
	var candidate_volume: float = float(
		_selected_dimensions.x * _selected_dimensions.y * _selected_dimensions.z
	)
	records.append({
		"id": candidate_id,
		"cell": cell,
		"dimensions_cells": _selected_dimensions,
		"mass_kg": float(profile["density_kg_m3"]) * candidate_volume,
		"compressive_strength_pa": float(profile["compressive_strength_pa"]),
		"bearing_area_m2": 0.92 * float(
			_selected_dimensions.x * _selected_dimensions.z
		),
		"joint_efficiency": 0.22
	})
	var evaluation: Dictionary = StructuralSolverScript.evaluate(records)
	if evaluation.has("error"):
		return false
	var candidate_result: Dictionary = evaluation.get("blocks", {}).get(candidate_id, {})
	return bool(candidate_result.get("stable", false))


func _volume_is_clear(cell: Vector3i, dimensions: Vector3i) -> bool:
	for y in range(cell.y, cell.y + dimensions.y):
		for x in range(cell.x, cell.x + dimensions.x):
			for z in range(cell.z, cell.z + dimensions.z):
				for block in _blocks.values():
					var origin: Vector3i = block.grid_cell
					var size: Vector3i = block.dimensions_cells
					if (
						x >= origin.x and x < origin.x + size.x
						and y >= origin.y and y < origin.y + size.y
						and z >= origin.z and z < origin.z + size.z
					):
						return false
	return true


func _try_place_block() -> void:
	var target := _get_target_cell()
	if target.is_empty():
		return
	var cell: Vector3i = target["cell"]
	if not _candidate_is_stable(cell):
		return

	var block: StoneBlock = StoneBlockScript.new()
	var block_id := str(_next_block_id)
	_next_block_id += 1
	block.configure(block_id, cell, _selected_material, _selected_dimensions)
	get_tree().current_scene.add_child(block)
	_blocks[block_id] = block
	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()


func _recalculate_structure() -> void:
	# Re-evaluate after each placement; remove unstable elements and repeat so
	# support loss propagates through the connected masonry assembly.
	for _pass in range(8):
		var records: Array[Dictionary] = []
		for block in _blocks.values():
			records.append(block.solver_record())

		var evaluation: Dictionary = StructuralSolverScript.evaluate(records)
		if evaluation.has("error"):
			push_error(str(evaluation["error"]))
			return

		var failed_ids: Array[String] = []
		var block_results: Dictionary = evaluation.get("blocks", {})
		for block_id in block_results:
			if not bool(block_results[block_id]["stable"]):
				failed_ids.append(str(block_id))

		if failed_ids.is_empty():
			return

		for block_id in failed_ids:
			if _blocks.has(block_id):
				var failed_block: StoneBlock = _blocks[block_id]
				_blocks.erase(block_id)
				failed_block.spawn_debris()
				_structure_revision += 1
				_preview_cache_revision = -1


func _try_remove_block() -> void:
	var hit := _get_ray_hit()
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if not (collider is StoneBlock):
		return
	var block := collider as StoneBlock
	if not _blocks.has(block.block_id):
		return
	_blocks.erase(block.block_id)
	block.queue_free()
	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()


func _save_blueprint() -> void:
	var root := DirAccess.open("user://")
	if root == null:
		push_error("Cannot access the user data directory.")
		return
	var directory_error = root.make_dir_recursive("blueprints")
	if directory_error != OK:
		push_error("Cannot create blueprint directory: %s" % error_string(directory_error))
		return

	var entries: Array[Dictionary] = []
	for block in _blocks.values():
		entries.append({
			"id": block.block_id,
			"cell": [block.grid_cell.x, block.grid_cell.y, block.grid_cell.z],
			"dimensions_cells": [
				block.dimensions_cells.x,
				block.dimensions_cells.y,
				block.dimensions_cells.z
			],
			"material": block.material_type
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["id"]) < str(b["id"])
	)

	var payload := {"version": 1, "blocks": entries}
	var file := FileAccess.open(BLUEPRINT_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write blueprint: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	print("Saved Medieval Forge blueprint: %s blocks" % entries.size())


func _load_blueprint() -> void:
	if not FileAccess.file_exists(BLUEPRINT_PATH):
		push_warning("No saved Medieval Forge blueprint was found.")
		return

	var raw_text: String = FileAccess.get_file_as_string(BLUEPRINT_PATH)
	var payload: Variant = JSON.parse_string(raw_text)
	if not (payload is Dictionary):
		push_error("Blueprint JSON is invalid.")
		return
	if int(payload.get("version", 0)) != 1:
		push_error("Unsupported blueprint version.")
		return
	var entries: Variant = payload.get("blocks", [])
	if not (entries is Array):
		push_error("Blueprint block list is invalid.")
		return

	for existing in _blocks.values():
		existing.queue_free()
	_blocks.clear()
	_next_block_id = 1

	for entry in entries:
		if not (entry is Dictionary):
			continue
		var cell_data: Variant = entry.get("cell", [])
		var dimensions_data: Variant = entry.get("dimensions_cells", [1, 1, 1])
		if not (cell_data is Array) or cell_data.size() != 3:
			continue
		if not (dimensions_data is Array) or dimensions_data.size() != 3:
			continue
		var cell := Vector3i(
			int(cell_data[0]), int(cell_data[1]), int(cell_data[2])
		)
		var dimensions := Vector3i(
			int(dimensions_data[0]),
			int(dimensions_data[1]),
			int(dimensions_data[2])
		)
		if cell.y < 0 or dimensions.x <= 0 or dimensions.y <= 0 or dimensions.z <= 0:
			continue

		var block_id: String = str(entry.get("id", _next_block_id))
		if _blocks.has(block_id):
			continue
		var material: String = str(entry.get("material", "sandstone"))
		var block: StoneBlock = StoneBlockScript.new()
		block.configure(block_id, cell, material, dimensions)
		get_tree().current_scene.add_child(block)
		_blocks[block_id] = block
		if block_id.is_valid_int():
			_next_block_id = maxi(_next_block_id, int(block_id) + 1)

	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()
	print("Loaded Medieval Forge blueprint: %s blocks" % _blocks.size())
