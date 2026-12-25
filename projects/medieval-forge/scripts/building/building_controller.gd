extends Node

const StoneBlockScript = preload("res://scripts/building/stone_block.gd")
const StructuralSolverScript = preload("res://scripts/structural/structural_solver.gd")

var _camera: Camera3D
var _blocks: Dictionary = {}
var _next_block_id: int = 1
var _grid_size: float = 1.0


func configure(camera: Camera3D) -> void:
	_camera = camera


func _input(event: InputEvent) -> void:
	if _camera == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_try_place_block()


func _try_place_block() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var screen_centre := viewport_size * 0.5
	var ray_origin := _camera.project_ray_origin(screen_centre)
	var ray_end := ray_origin + _camera.project_ray_normal(screen_centre) * 12.0
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [_camera.get_parent().get_rid()]
	var hit := _camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return

	var target: Vector3 = hit["position"] + hit["normal"] * 0.51
	var cell := Vector3i(
		floori(target.x / _grid_size),
		maxi(0, floori(target.y / _grid_size)),
		floori(target.z / _grid_size)
	)
	if _cell_is_occupied(cell):
		return

	var block: StoneBlock = StoneBlockScript.new()
	var block_id := str(_next_block_id)
	_next_block_id += 1
	block.configure(block_id, cell)
	get_tree().current_scene.add_child(block)
	_blocks[block_id] = block
	_recalculate_structure()


func _cell_is_occupied(cell: Vector3i) -> bool:
	for block in _blocks.values():
		if block.grid_cell == cell:
			return true
	return false


func _recalculate_structure() -> void:
	# Iterate because removing a failed support can make the blocks above it fail too.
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
