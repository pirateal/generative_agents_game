extends RefCounted
class_name MasonryRepairQueue

var max_entries: int = 100
var _entries: Array[Dictionary] = []


func add(entry: Dictionary) -> bool:
	if not _is_valid_entry(entry):
		return false
	_entries.append(entry.duplicate(true))
	while _entries.size() > maxi(1, max_entries):
		_entries.pop_front()
	return true


func latest() -> Dictionary:
	if _entries.is_empty():
		return {}
	return _entries.back().duplicate(true)


func pop_latest() -> Dictionary:
	if _entries.is_empty():
		return {}
	return _entries.pop_back()


func pop_oldest() -> Dictionary:
	if _entries.is_empty():
		return {}
	return _entries.pop_front()


func is_empty() -> bool:
	return _entries.is_empty()


func size() -> int:
	return _entries.size()


func clear() -> void:
	_entries.clear()


func to_serialized() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _entries:
		var cell: Vector3i = entry["cell"]
		var dimensions: Vector3i = entry["dimensions_cells"]
		result.append({
			"id": str(entry["id"]),
			"cell": [cell.x, cell.y, cell.z],
			"dimensions_cells": [dimensions.x, dimensions.y, dimensions.z],
			"material": str(entry["material"])
		})
	return result


func load_serialized(value: Variant) -> bool:
	if not (value is Array):
		return false
	var restored: Array[Dictionary] = []
	for item in value:
		if not (item is Dictionary):
			return false
		var cell_data: Variant = item.get("cell", [])
		var dimensions_data: Variant = item.get("dimensions_cells", [1, 1, 1])
		if not (cell_data is Array) or cell_data.size() != 3:
			return false
		if not (dimensions_data is Array) or dimensions_data.size() != 3:
			return false
		var entry := {
			"id": str(item.get("id", "")),
			"cell": Vector3i(
				int(cell_data[0]), int(cell_data[1]), int(cell_data[2])
			),
			"dimensions_cells": Vector3i(
				int(dimensions_data[0]),
				int(dimensions_data[1]),
				int(dimensions_data[2])
			),
			"material": str(item.get("material", "sandstone"))
		}
		if not _is_valid_entry(entry):
			return false
		restored.append(entry)
	_entries = restored
	while _entries.size() > maxi(1, max_entries):
		_entries.pop_front()
	return true


func _is_valid_entry(entry: Dictionary) -> bool:
	if str(entry.get("id", "")).is_empty():
		return false
	if not entry.has("cell") or not entry.has("dimensions_cells"):
		return false
	var cell: Variant = entry["cell"]
	var dimensions: Variant = entry["dimensions_cells"]
	if not (cell is Vector3i) or not (dimensions is Vector3i):
		return false
	var grid_cell: Vector3i = cell
	var size_cells: Vector3i = dimensions
	return (
		grid_cell.y >= 0
		and size_cells.x > 0
		and size_cells.y > 0
		and size_cells.z > 0
		and not str(entry.get("material", "")).is_empty()
	)
