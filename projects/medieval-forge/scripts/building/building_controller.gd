extends Node

const StoneBlockScript = preload("res://scripts/building/stone_block.gd")
const ArchAssemblyScript = preload("res://scripts/building/arch_assembly.gd")
const StructuralSolverScript = preload("res://scripts/structural/structural_solver.gd")
const BlueprintHistoryScript = preload("res://scripts/building/blueprint_history.gd")
const MasonryRepairQueueScript = preload("res://scripts/building/masonry_repair_queue.gd")
const ConstructionPlanScript = preload("res://scripts/building/construction_plan.gd")
const BLUEPRINT_PATH := "user://blueprints/settlement.json"
const MATERIAL_TYPES := ["sandstone", "limestone", "granite", "brick"]

var _camera: Camera3D
var _blocks: Dictionary = {}
var _arch_assemblies: Array[Node3D] = []
var _repair_queue = MasonryRepairQueueScript.new()
var _construction_plan = ConstructionPlanScript.new()
var _staging_mode: bool = false
var _staged_previews: Array[MeshInstance3D] = []
var _history = BlueprintHistoryScript.new()
var _arch_mode: bool = false
var _arch_span_m: float = 10.0
var _arch_rise_m: float = 3.0
var _arch_ring_thickness_m: float = 0.8
var _arch_depth_m: float = 1.0
var _arch_voussoir_count: int = 20
var _arch_abutment_width_m: float = 3.0
var _arch_abutment_height_m: float = 1.0
var _arch_friction_coefficient: float = 0.60
var _arch_profile: String = "parabolic"
const ARCH_PROFILES := ["parabolic", "pointed", "segmental", "round"]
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
			KEY_5:
				_set_selected_dimensions(Vector3i(4, 1, 4))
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
			KEY_Z:
				_undo_build()
			KEY_Y:
				_redo_build()
			KEY_H:
				_repair_last_failed_block()
			KEY_B:
				_toggle_staging_mode()
			KEY_C:
				_commit_staged_plan()
			KEY_X:
				_cancel_staged_plan()
			KEY_T:
				_cycle_material()
			KEY_P:
				_cycle_arch_profile()
			KEY_A:
				_arch_mode = not _arch_mode
				_preview.visible = not _arch_mode
				print("Arch construction mode: %s" % ("on" if _arch_mode else "off"))
				_print_arch_settings()
			KEY_EQUAL:
				_adjust_arch_span(2.0)
			KEY_MINUS:
				_adjust_arch_span(-2.0)
			KEY_BRACKETRIGHT:
				_adjust_arch_rise(0.5)
			KEY_BRACKETLEFT:
				_adjust_arch_rise(-0.5)
			KEY_PERIOD:
				_adjust_abutment_width(1.0)
			KEY_COMMA:
				_adjust_abutment_width(-1.0)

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
	get_tree().current_scene.call_deferred("add_child", _preview)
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


func _cycle_arch_profile() -> void:
	var current_index: int = ARCH_PROFILES.find(_arch_profile)
	_arch_profile = ARCH_PROFILES[(current_index + 1) % ARCH_PROFILES.size()]
	if _arch_profile == "round":
		_arch_rise_m = _arch_span_m * 0.5
	_print_arch_settings()


func _adjust_arch_span(delta_m: float) -> void:
	_arch_span_m = clampf(_arch_span_m + delta_m, 6.0, 18.0)
	_arch_rise_m = clampf(_arch_rise_m, 1.5, _arch_span_m * 0.45)
	_arch_voussoir_count = int(roundi(_arch_span_m * 2.0))
	_print_arch_settings()


func _adjust_arch_rise(delta_m: float) -> void:
	if _arch_profile == "round":
		print("Round arch rise is fixed at half the span.")
		return
	_arch_rise_m = clampf(_arch_rise_m + delta_m, 1.5, _arch_span_m * 0.45)
	_print_arch_settings()


func _adjust_abutment_width(delta_m: float) -> void:
	_arch_abutment_width_m = clampf(_arch_abutment_width_m + delta_m, 1.0, 6.0)
	_print_arch_settings()


func _print_arch_settings() -> void:
	print(
		"ARCH SETTINGS | profile %s | span %.1f m | rise %.1f m | ring %.2f m | pier %.1f m | voussoirs %d | material %s"
		% [
			_arch_profile, _arch_span_m, _arch_rise_m, _arch_ring_thickness_m,
			_arch_abutment_width_m, _arch_voussoir_count, _selected_material
		]
	)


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
	if _arch_mode:
		_preview.visible = false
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
	var candidate_ok: bool
	if _staging_mode:
		candidate_ok = (
			_volume_is_clear(cell, _selected_dimensions)
			and _construction_plan.can_add(cell, _selected_dimensions, _selected_material)
		)
	else:
		candidate_ok = _candidate_is_stable(cell)
	if candidate_ok:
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
	return _evaluate_candidate_with(cell, _selected_dimensions, _selected_material)


func _evaluate_candidate_with(
	cell: Vector3i,
	dimensions: Vector3i,
	material_type: String
) -> bool:
	if not _volume_is_clear(cell, dimensions):
		return false

	var records: Array[Dictionary] = []
	for block in _blocks.values():
		records.append(block.solver_record())

	var candidate_id := "__placement_preview__"
	var profile: Dictionary = StoneBlockScript.material_profile(material_type)
	var candidate_volume: float = float(dimensions.x * dimensions.y * dimensions.z)
	records.append({
		"id": candidate_id,
		"cell": cell,
		"dimensions_cells": dimensions,
		"mass_kg": float(profile["density_kg_m3"]) * candidate_volume,
		"compressive_strength_pa": float(profile["compressive_strength_pa"]),
		"bearing_area_m2": 0.92 * float(dimensions.x * dimensions.z),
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
	if _arch_mode:
		_try_place_arch()
		return
	if _staging_mode:
		_stage_block()
		return
	var target := _get_target_cell()
	if target.is_empty():
		return
	var cell: Vector3i = target["cell"]
	if not _candidate_is_stable(cell):
		return

	_record_build_history()
	var block: StoneBlock = StoneBlockScript.new()
	var block_id := str(_next_block_id)
	_next_block_id += 1
	block.configure(block_id, cell, _selected_material, _selected_dimensions)
	get_tree().current_scene.add_child(block)
	_blocks[block_id] = block
	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()


func place_agent_block(
	cell: Vector3i,
	dimensions: Vector3i = Vector3i.ONE,
	material_type: String = "sandstone"
) -> bool:
	if dimensions.x <= 0 or dimensions.y <= 0 or dimensions.z <= 0:
		return false
	if not MATERIAL_TYPES.has(material_type):
		return false
	if not _evaluate_candidate_with(cell, dimensions, material_type):
		return false

	var block_id := "settler-%d" % _next_block_id
	_next_block_id += 1
	var block: StoneBlock = StoneBlockScript.new()
	block.configure(block_id, cell, material_type, dimensions)
	get_tree().current_scene.add_child(block)
	_blocks[block_id] = block
	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()
	return _blocks.has(block_id)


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
				var queued: bool = _repair_queue.add({
					"id": failed_block.block_id,
					"cell": failed_block.grid_cell,
					"dimensions_cells": failed_block.dimensions_cells,
					"material": failed_block.material_type
				})
				if not queued:
					push_warning("Failed block %s could not be added to the repair queue." % block_id)
				_blocks.erase(block_id)
				failed_block.spawn_debris()
				_structure_revision += 1
				_preview_cache_revision = -1


func _toggle_staging_mode() -> void:
	if _arch_mode:
		print("Turn off arch mode before entering construction staging.")
		return
	_staging_mode = not _staging_mode
	print(
		"Construction staging %s | %d blocks staged | C: commit | X: cancel"
		% ["enabled" if _staging_mode else "paused", _construction_plan.size()]
	)


func _stage_block() -> void:
	var target := _get_target_cell()
	if target.is_empty():
		return
	var cell: Vector3i = target["cell"]
	if not _volume_is_clear(cell, _selected_dimensions):
		print("Staged block overlaps an existing block.")
		return
	if not _construction_plan.can_add(cell, _selected_dimensions, _selected_material):
		print("Staged block overlaps another planned block or exceeds the plan limit.")
		return
	_record_build_history()
	if not _construction_plan.add(cell, _selected_dimensions, _selected_material):
		push_warning("Could not add the staged block to the construction plan.")
		return
	_refresh_staged_previews()
	print("Staged block %d at %s." % [_construction_plan.size(), str(cell)])


func _commit_staged_plan() -> void:
	if _construction_plan.is_empty():
		print("There are no staged blocks to commit.")
		return

	var records: Array[Dictionary] = []
	for block in _blocks.values():
		records.append(block.solver_record())
	var planned_ids: Array[String] = []
	var entries: Array[Dictionary] = _construction_plan.entries()
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		var dimensions: Vector3i = entry["dimensions_cells"]
		var profile: Dictionary = StoneBlockScript.material_profile(str(entry["material"]))
		var volume: float = float(dimensions.x * dimensions.y * dimensions.z)
		var planned_id := "__staged_%d" % index
		planned_ids.append(planned_id)
		records.append({
			"id": planned_id,
			"cell": entry["cell"],
			"dimensions_cells": dimensions,
			"mass_kg": float(profile["density_kg_m3"]) * volume,
			"compressive_strength_pa": float(profile["compressive_strength_pa"]),
			"bearing_area_m2": 0.92 * float(dimensions.x * dimensions.z),
			"joint_efficiency": 0.22
		})

	var evaluation: Dictionary = StructuralSolverScript.evaluate(records)
	if evaluation.has("error"):
		print("Construction plan rejected: %s" % str(evaluation["error"]))
		return
	var results: Dictionary = evaluation.get("blocks", {})
	for block_id in results:
		if not bool(results[block_id].get("stable", false)):
			print(
				"Construction plan rejected: block %s would be unstable. Adjust the staged layout before committing."
				% str(block_id)
			)
			return
	for planned_id in planned_ids:
		if not results.has(planned_id) or not bool(results[planned_id].get("stable", false)):
			print("Construction plan rejected: one or more planned blocks are unstable.")
			return

	_record_build_history()
	for entry in entries:
		var block: StoneBlock = StoneBlockScript.new()
		var block_id := str(_next_block_id)
		_next_block_id += 1
		block.configure(
			block_id,
			entry["cell"],
			str(entry["material"]),
			entry["dimensions_cells"]
		)
		get_tree().current_scene.add_child(block)
		_blocks[block_id] = block

	var committed_count: int = entries.size()
	_construction_plan.clear()
	_staging_mode = false
	_refresh_staged_previews()
	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()
	print("Committed %d staged blocks as one construction action." % committed_count)


func _cancel_staged_plan() -> void:
	if _construction_plan.is_empty():
		_staging_mode = false
		_refresh_staged_previews()
		print("Construction staging cleared.")
		return
	_record_build_history()
	var cancelled_count: int = _construction_plan.size()
	_construction_plan.clear()
	_staging_mode = false
	_refresh_staged_previews()
	print("Cancelled %d staged blocks." % cancelled_count)


func _refresh_staged_previews() -> void:
	for preview in _staged_previews:
		if is_instance_valid(preview):
			preview.queue_free()
	_staged_previews.clear()
	if get_tree() == null or get_tree().current_scene == null:
		return

	for entry in _construction_plan.entries():
		var dimensions: Vector3i = entry["dimensions_cells"]
		var cell: Vector3i = entry["cell"]
		var mesh := BoxMesh.new()
		mesh.size = Vector3(dimensions) * 0.96
		var preview := MeshInstance3D.new()
		preview.name = "StagedConstructionPreview"
		preview.mesh = mesh
		preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.18, 0.48, 1.0, 0.30)
		preview.material_override = material
		preview.position = Vector3(cell) + Vector3(dimensions) * 0.5
		get_tree().current_scene.add_child(preview)
		_staged_previews.append(preview)


func _try_place_arch() -> void:
	var target := _get_target_cell()
	if target.is_empty():
		return
	var cell: Vector3i = target["cell"]
	var pier_cells: int = int(ceil(_arch_abutment_width_m))
	var pier_height_cells: int = int(ceil(_arch_abutment_height_m))
	var arch_span_cells: int = int(roundi(_arch_span_m))
	var abutment_size := Vector3i(pier_cells, pier_height_cells, 1)
	var left_pier := Vector3i(cell.x - pier_cells, cell.y, cell.z)
	var right_pier := Vector3i(cell.x + arch_span_cells, cell.y, cell.z)
	if not _volume_is_clear(left_pier, abutment_size):
		print("Arch placement blocked at the left abutment footprint.")
		return
	if not _volume_is_clear(right_pier, abutment_size):
		print("Arch placement blocked at the right abutment footprint.")
		return

	var build_result: Dictionary = ArchAssemblyScript.build_arch(
		_arch_span_m,
		_arch_rise_m,
		_arch_ring_thickness_m,
		_arch_voussoir_count,
		_arch_depth_m,
		_selected_material,
		_arch_abutment_width_m,
		_arch_abutment_height_m,
		_arch_friction_coefficient,
		_arch_profile
	)
	if build_result.has("error"):
		print("Arch rejected: %s" % str(build_result["error"]))
		return
	_record_build_history()
	var assembly: Node3D = build_result["assembly"]
	assembly.position = Vector3(float(cell.x), float(cell.y + 1), float(cell.z) + 0.5)
	get_tree().current_scene.add_child(assembly)
	_arch_assemblies.append(assembly)
	print(
		"Placed %.1f m parabolic arch | thrust %.1f N | pier %.1f m | sliding SF %.2f | overturning SF %.2f"
		% [
			_arch_span_m,
			float(build_result["horizontal_abutment_thrust_n"]),
			float(build_result["abutment_width_m"]),
			float(assembly.get_meta("left_sliding_safety_factor", 0.0)),
			float(assembly.get_meta("left_overturning_safety_factor", 0.0))
		]
	)


func _try_remove_block() -> void:
	var hit := _get_ray_hit()
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider is Node:
		for arch in _arch_assemblies.duplicate():
			if arch.is_ancestor_of(collider):
				_record_build_history()
				_arch_assemblies.erase(arch)
				arch.queue_free()
				print("Removed arch assembly.")
				return
	if not (collider is StoneBlock):
		return
	var block := collider as StoneBlock
	if not _blocks.has(block.block_id):
		return
	_record_build_history()
	_blocks.erase(block.block_id)
	block.queue_free()
	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()


func _repair_last_failed_block() -> void:
	if _repair_queue.is_empty():
		print("Repair queue is empty.")
		return

	var entry: Dictionary = _repair_queue.latest()
	var cell: Vector3i = entry["cell"]
	var dimensions: Vector3i = entry["dimensions_cells"]
	var material_type: String = str(entry["material"])
	if not _evaluate_candidate_with(cell, dimensions, material_type):
		print("Repair blocked: add support or reduce the load before repairing this block.")
		return

	_record_build_history()
	var repair_entry: Dictionary = _repair_queue.pop_latest()
	var block_id: String = str(repair_entry["id"])
	var repaired: StoneBlock = StoneBlockScript.new()
	repaired.configure(block_id, cell, material_type, dimensions)
	get_tree().current_scene.add_child(repaired)
	_blocks[block_id] = repaired
	if block_id.is_valid_int():
		_next_block_id = maxi(_next_block_id, int(block_id) + 1)
	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()
	print("Repaired masonry block %s." % block_id)


func _blueprint_payload() -> Dictionary:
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

	var arch_entries: Array[Dictionary] = []
	for arch in _arch_assemblies:
		arch_entries.append({
			"origin": [arch.position.x, arch.position.y, arch.position.z],
			"span_m": float(arch.get_meta("span_m", 10.0)),
			"rise_m": float(arch.get_meta("rise_m", 3.0)),
			"ring_thickness_m": float(arch.get_meta("ring_thickness_m", 0.8)),
			"depth_m": float(arch.get_meta("depth_m", 1.0)),
			"voussoir_count": int(arch.get_meta("voussoir_count", 20)),
			"material_type": str(arch.get_meta("material_type", "sandstone")),
			"abutment_width_m": float(arch.get_meta("abutment_width_m", 3.0)),
			"abutment_height_m": float(arch.get_meta("abutment_height_m", 1.0)),
			"friction_coefficient": float(arch.get_meta("friction_coefficient", 0.60)),
			"arch_profile": str(arch.get_meta("arch_profile", "parabolic"))
		})
	var repair_entries: Array[Dictionary] = _repair_queue.to_serialized()
	var staged_entries: Array[Dictionary] = _construction_plan.to_serialized()
	return {
		"version": 4,
		"blocks": entries,
		"arches": arch_entries,
		"repair_queue": repair_entries,
		"staged_plan": staged_entries
	}


func _blueprint_snapshot() -> String:
	return JSON.stringify(_blueprint_payload())


func _record_build_history() -> void:
	_history.record(_blueprint_snapshot())


func _undo_build() -> void:
	var previous_snapshot: String = _history.undo(_blueprint_snapshot())
	if previous_snapshot.is_empty():
		print("Nothing to undo.")
		return
	if not _restore_blueprint_snapshot(previous_snapshot):
		push_error("Undo snapshot could not be restored.")
		return
	print("Construction action undone.")


func _redo_build() -> void:
	var next_snapshot: String = _history.redo(_blueprint_snapshot())
	if next_snapshot.is_empty():
		print("Nothing to redo.")
		return
	if not _restore_blueprint_snapshot(next_snapshot):
		push_error("Redo snapshot could not be restored.")
		return
	print("Construction action redone.")


func _restore_blueprint_snapshot(snapshot: String) -> bool:
	var payload: Variant = JSON.parse_string(snapshot)
	if not (payload is Dictionary):
		return false
	return _restore_blueprint_payload(payload)


func _blueprint_payload_is_valid(payload: Dictionary) -> bool:
	var version: int = int(payload.get("version", 1))
	if version < 1 or version > 4:
		return false
	var entries: Variant = payload.get("blocks", [])
	if not (entries is Array):
		return false
	var arches: Variant = payload.get("arches", [])
	if not (arches is Array):
		return false
	var repairs: Variant = payload.get("repair_queue", [])
	if not (repairs is Array):
		return false
	var staged: Variant = payload.get("staged_plan", [])
	return staged is Array


func _restore_blueprint_payload(payload: Dictionary) -> bool:
	if not _blueprint_payload_is_valid(payload):
		push_error("Blueprint data is invalid or uses an unsupported version.")
		return false

	var entries: Array = payload.get("blocks", [])
	for existing in _blocks.values():
		existing.queue_free()
	_blocks.clear()
	for old_arch in _arch_assemblies:
		old_arch.queue_free()
	_arch_assemblies.clear()
	_repair_queue.clear()
	_construction_plan.clear()
	_staging_mode = false
	_refresh_staged_previews()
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
			int(dimensions_data[0]), int(dimensions_data[1]), int(dimensions_data[2])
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

	var saved_arches: Array = payload.get("arches", [])
	for arch_data in saved_arches:
		if not (arch_data is Dictionary):
			continue
		var origin_data: Variant = arch_data.get("origin", [0.0, 1.0, 0.0])
		if not (origin_data is Array) or origin_data.size() != 3:
			continue
		var build_result: Dictionary = ArchAssemblyScript.build_arch(
			float(arch_data.get("span_m", 10.0)),
			float(arch_data.get("rise_m", 3.0)),
			float(arch_data.get("ring_thickness_m", 0.8)),
			int(arch_data.get("voussoir_count", 20)),
			float(arch_data.get("depth_m", 1.0)),
			str(arch_data.get("material_type", "sandstone")),
			float(arch_data.get("abutment_width_m", 3.0)),
			float(arch_data.get("abutment_height_m", 1.0)),
			float(arch_data.get("friction_coefficient", 0.60)),
			str(arch_data.get("arch_profile", "parabolic"))
		)
		if build_result.has("error"):
			push_warning("Skipped invalid saved arch: %s" % str(build_result["error"]))
			continue
		var arch: Node3D = build_result["assembly"]
		arch.position = Vector3(
			float(origin_data[0]), float(origin_data[1]), float(origin_data[2])
		)
		get_tree().current_scene.add_child(arch)
		_arch_assemblies.append(arch)

	var saved_repairs: Variant = payload.get("repair_queue", [])
	if not _repair_queue.load_serialized(saved_repairs):
		push_warning("Invalid saved repair queue; it was cleared.")
		_repair_queue.clear()
	var saved_plan: Variant = payload.get("staged_plan", [])
	if not _construction_plan.load_serialized(saved_plan):
		push_warning("Invalid saved construction plan; it was cleared.")
		_construction_plan.clear()
	_staging_mode = not _construction_plan.is_empty()
	_refresh_staged_previews()

	_structure_revision += 1
	_preview_cache_revision = -1
	_recalculate_structure()
	print(
		"Restored Medieval Forge blueprint: %s stone blocks, %s arches, %s repairs queued, %s staged blocks"
		% [
			_blocks.size(), _arch_assemblies.size(),
			_repair_queue.size(), _construction_plan.size()
		]
	)
	return true


func _save_blueprint() -> void:
	var root := DirAccess.open("user://")
	if root == null:
		push_error("Cannot access the user data directory.")
		return
	var directory_error = root.make_dir_recursive("blueprints")
	if directory_error != OK:
		push_error("Cannot create blueprint directory: %s" % error_string(directory_error))
		return
	var file := FileAccess.open(BLUEPRINT_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write blueprint: %s" % error_string(FileAccess.get_open_error()))
		return
	var payload := _blueprint_payload()
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	print("Saved Medieval Forge blueprint: %s blocks and %s arches" % [
		payload["blocks"].size(), payload["arches"].size()
	])


func _load_blueprint() -> void:
	if not FileAccess.file_exists(BLUEPRINT_PATH):
		push_warning("No saved Medieval Forge blueprint was found.")
		return
	var payload: Variant = JSON.parse_string(FileAccess.get_file_as_string(BLUEPRINT_PATH))
	if not (payload is Dictionary) or not _blueprint_payload_is_valid(payload):
		push_error("Blueprint JSON is invalid or unsupported.")
		return
	_record_build_history()
	if _restore_blueprint_payload(payload):
		print("Blueprint loaded. Press Z to undo the load if required.")
