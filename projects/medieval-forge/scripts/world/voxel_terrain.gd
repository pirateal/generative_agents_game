extends RefCounted
class_name VoxelTerrainData

## CPU-side authoritative voxel data for the first terrain prototype.
## Rendering meshes are derived from this data and can always be rebuilt.

const FORMAT_VERSION := 1
const CHUNK_SIZE := 16
const CHUNK_VOLUME := CHUNK_SIZE * CHUNK_SIZE * CHUNK_SIZE

const FACE_NORMALS := [
	Vector3i(1, 0, 0),
	Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0),
	Vector3i(0, -1, 0),
	Vector3i(0, 0, 1),
	Vector3i(0, 0, -1),
]

const FACE_CORNERS := [
	[Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)],
	[Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)],
	[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)],
	[Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0)],
]

# Keys are Vector3i chunk coordinates; values are 16^3 byte material IDs.
# Material 0 is air. IDs 1..255 are solid material types.
var _chunks: Dictionary = {}


func set_voxel(world_position: Vector3i, material_id: int) -> bool:
	if material_id < 0 or material_id > 255:
		return false

	var chunk_coordinate := _chunk_coordinate(world_position)
	var local_position := world_position - chunk_coordinate * CHUNK_SIZE
	var cell_index := _flat_index(local_position)

	if material_id == 0 and not _chunks.has(chunk_coordinate):
		return true

	if not _chunks.has(chunk_coordinate):
		var new_cells := PackedByteArray()
		new_cells.resize(CHUNK_VOLUME)
		_chunks[chunk_coordinate] = new_cells

	var cells: PackedByteArray = _chunks[chunk_coordinate]
	cells[cell_index] = material_id

	if material_id == 0 and _count_solid_cells(cells) == 0:
		_chunks.erase(chunk_coordinate)
	else:
		_chunks[chunk_coordinate] = cells

	return true


func get_voxel(world_position: Vector3i) -> int:
	var chunk_coordinate := _chunk_coordinate(world_position)
	if not _chunks.has(chunk_coordinate):
		return 0
	var local_position := world_position - chunk_coordinate * CHUNK_SIZE
	var cells: PackedByteArray = _chunks[chunk_coordinate]
	return int(cells[_flat_index(local_position)])


func get_chunk_count() -> int:
	return _chunks.size()


func get_chunk_coordinates() -> Array[Vector3i]:
	## Return occupied chunk coordinates without copying/serializing voxel cells.
	var coordinates: Array[Vector3i] = []
	for coordinate in _chunks.keys():
		coordinates.append(coordinate)
	coordinates.sort_custom(
		func(a: Vector3i, b: Vector3i) -> bool:
			if a.x != b.x:
				return a.x < b.x
			if a.y != b.y:
				return a.y < b.y
			return a.z < b.z
	)
	return coordinates


func get_chunk_solid_voxel_count(chunk_coordinate: Vector3i) -> int:
	if not _chunks.has(chunk_coordinate):
		return 0
	var cells: PackedByteArray = _chunks[chunk_coordinate]
	return _count_solid_cells(cells)


func get_chunk_exposed_face_count(chunk_coordinate: Vector3i) -> int:
	if not _chunks.has(chunk_coordinate):
		return 0

	var face_count := 0
	for z in range(CHUNK_SIZE):
		for y in range(CHUNK_SIZE):
			for x in range(CHUNK_SIZE):
				var local_position := Vector3i(x, y, z)
				var world_position := chunk_coordinate * CHUNK_SIZE + local_position
				if get_voxel(world_position) == 0:
					continue
				for normal in FACE_NORMALS:
					if get_voxel(world_position + normal) == 0:
						face_count += 1
	return face_count


func build_chunk_mesh(chunk_coordinate: Vector3i) -> ArrayMesh:
	## Simple reference mesher: emits only faces adjacent to air, including
	## neighbour checks across chunk boundaries. Greedy meshing is a later
	## optimisation and must preserve this reference output.
	if not _chunks.has(chunk_coordinate):
		return ArrayMesh.new()

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var emitted_faces := 0

	for z in range(CHUNK_SIZE):
		for y in range(CHUNK_SIZE):
			for x in range(CHUNK_SIZE):
				var local_position := Vector3i(x, y, z)
				var world_position := chunk_coordinate * CHUNK_SIZE + local_position
				var material_id := get_voxel(world_position)
				if material_id == 0:
					continue

				for face_index in range(FACE_NORMALS.size()):
					var normal_i: Vector3i = FACE_NORMALS[face_index]
					if get_voxel(world_position + normal_i) != 0:
						continue
					_emit_face(
						surface,
						Vector3(world_position),
						face_index,
						Vector3(normal_i)
					)
					emitted_faces += 1

	if emitted_faces == 0:
		return ArrayMesh.new()
	return surface.commit()


func _emit_face(
	surface: SurfaceTool,
	base_position: Vector3,
	face_index: int,
	normal: Vector3
) -> void:
	var corners: Array = FACE_CORNERS[face_index]
	var triangle_order := [0, 1, 2, 0, 2, 3]
	for corner_index in triangle_order:
		surface.set_normal(normal)
		surface.add_vertex(base_position + corners[corner_index])


func to_snapshot() -> Dictionary:
	## JSON-compatible and deterministic: chunk records are coordinate-sorted.
	var ordered_coordinates: Array = _chunks.keys()
	ordered_coordinates.sort_custom(
		func(a: Vector3i, b: Vector3i) -> bool:
			if a.x != b.x:
				return a.x < b.x
			if a.y != b.y:
				return a.y < b.y
			return a.z < b.z
	)

	var chunk_records: Array = []
	for coordinate in ordered_coordinates:
		var cells: PackedByteArray = _chunks[coordinate]
		var cell_values: Array[int] = []
		for cell in cells:
			cell_values.append(int(cell))
		chunk_records.append({
			"coord": [coordinate.x, coordinate.y, coordinate.z],
			"cells": cell_values,
		})

	return {
		"format_version": FORMAT_VERSION,
		"chunk_size": CHUNK_SIZE,
		"chunks": chunk_records,
	}


static func from_snapshot(snapshot: Dictionary) -> VoxelTerrainData:
	if int(snapshot.get("format_version", -1)) != FORMAT_VERSION:
		return null
	if int(snapshot.get("chunk_size", -1)) != CHUNK_SIZE:
		return null

	var chunk_records: Variant = snapshot.get("chunks", null)
	if typeof(chunk_records) != TYPE_ARRAY:
		return null

	var terrain := VoxelTerrainData.new()
	for record in chunk_records:
		if typeof(record) != TYPE_DICTIONARY:
			return null
		var coordinate_values: Variant = record.get("coord", null)
		var cell_values: Variant = record.get("cells", null)
		if typeof(coordinate_values) != TYPE_ARRAY or coordinate_values.size() != 3:
			return null
		if typeof(cell_values) != TYPE_ARRAY or cell_values.size() != CHUNK_VOLUME:
			return null

		var coordinate := Vector3i(
			int(coordinate_values[0]),
			int(coordinate_values[1]),
			int(coordinate_values[2])
		)
		if terrain._chunks.has(coordinate):
			return null

		var cells := PackedByteArray()
		cells.resize(CHUNK_VOLUME)
		for index in range(CHUNK_VOLUME):
			var value := int(cell_values[index])
			if value < 0 or value > 255:
				return null
			cells[index] = value
		if terrain._count_solid_cells(cells) > 0:
			terrain._chunks[coordinate] = cells

	return terrain


func save_json(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_snapshot()))
	file.flush()
	var success := file.get_error() == OK
	file.close()
	return success


static func load_json(path: String) -> VoxelTerrainData:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return from_snapshot(parsed)


func _chunk_coordinate(world_position: Vector3i) -> Vector3i:
	return Vector3i(
		floori(float(world_position.x) / float(CHUNK_SIZE)),
		floori(float(world_position.y) / float(CHUNK_SIZE)),
		floori(float(world_position.z) / float(CHUNK_SIZE))
	)


func _flat_index(local_position: Vector3i) -> int:
	return local_position.x + CHUNK_SIZE * (
		local_position.y + CHUNK_SIZE * local_position.z
	)


func _count_solid_cells(cells: PackedByteArray) -> int:
	var solid_count := 0
	for cell in cells:
		if cell != 0:
			solid_count += 1
	return solid_count
