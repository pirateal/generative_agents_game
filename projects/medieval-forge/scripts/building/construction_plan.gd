extends RefCounted
class_name ConstructionPlan

var max_entries: int = 256
var _entries: Array[Dictionary] = []


func add(cell: Vector3i, dimensions: Vector3i, material_type: String) -> bool:
	if not _valid_geometry(cell, dimensions, material_type):
		return false
	if _entries.size() >= maxi(1, max_entries):
		return false
	if _overlaps_existing(cell, dimensions):
		return false
	_entries.append({
		"cell": cell,
		"dimensions_cells": dimensions,
		"material": material_type
	})
	return true


func can_add(cell: Vector3i, dimensions: Vector3i, material_type: String) -> bool:
	if not _valid_geometry(cell, dimensions, material_type):
		return false
	if _entries.size() >= maxi(1, max_entries):
		return false
	return not _overlaps_existing(cell, dimensions)


func _valid_geometry(cell: Vector3i, dimensions: Vector3i, material_type: String) -> bool:
	return (
		cell.y >= 0
		and dimensions.x > 0
		and dimensions.y > 0
		and dimensions.z > 0
		and not material_type.is_empty()
	)


func _overlaps_existing(cell: Vector3i, dimensions: Vector3i) -> bool:
	return _overlaps_entries(_entries, cell, dimensions)


func _overlaps_entries(
	entries: Array[Dictionary],
	cell: Vector3i,
	dimensions: Vector3i
) -> bool:
	for entry in entries:
		var other_cell: Vector3i = entry["cell"]
		var other_size: Vector3i = entry["dimensions_cells"]
		var separated := (
			cell.x + dimensions.x <= other_cell.x
			or other_cell.x + other_size.x <= cell.x
			or cell.y + dimensions.y <= other_cell.y
			or other_cell.y + other_size.y <= cell.y
			or cell.z + dimensions.z <= other_cell.z
			or other_cell.z + other_size.z <= cell.z
		)
		if not separated:
			return true
	return false


func clear() -> void:
	_entries.clear()


func is_empty() -> bool:
	return _entries.is_empty()


func size() -> int:
	return _entries.size()


func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _entries:
		result.append(entry.duplicate(true))
	return result


func to_serialized() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _entries:
		var cell: Vector3i = entry["cell"]
		var dimensions: Vector3i = entry["dimensions_cells"]
		result.append({
			"cell": [cell.x, cell.y, cell.z],
			"dimensions_cells": [dimensions.x, dimensions.y, dimensions.z],
			"material": str(entry["material"])
		})
	return result


func load_serialized(value: Variant) -> bool:
	if not (value is Array):
		return false
	var restored_entries: Array[Dictionary] = []
	for item in value:
		if not (item is Dictionary):
			return false
		var cell_data: Variant = item.get("cell", [])
		var dimensions_data: Variant = item.get("dimensions_cells", [1, 1, 1])
		if not (cell_data is Array) or cell_data.size() != 3:
			return false
		if not (dimensions_data is Array) or dimensions_data.size() != 3:
			return false
		var cell := Vector3i(
			int(cell_data[0]), int(cell_data[1]), int(cell_data[2])
		)
		var dimensions := Vector3i(
			int(dimensions_data[0]),
			int(dimensions_data[1]),
			int(dimensions_data[2])
		)
		var material_type: String = str(item.get("material", "sandstone"))
		if not _valid_geometry(cell, dimensions, material_type):
			return false
		if restored_entries.size() >= maxi(1, max_entries):
			return false
		if _overlaps_entries(restored_entries, cell, dimensions):
			return false
		restored_entries.append({
			"cell": cell,
			"dimensions_cells": dimensions,
			"material": material_type
		})
	_entries = restored_entries
	return true
