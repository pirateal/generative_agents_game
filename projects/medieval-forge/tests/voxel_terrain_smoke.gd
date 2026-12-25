extends SceneTree

const VoxelTerrain = preload("res://scripts/world/voxel_terrain.gd")


func _initialize() -> void:
	call_deferred("_run_voxel_terrain_test")


func _run_voxel_terrain_test() -> void:
	_test_single_voxel()
	_test_solid_cube_and_excavation()
	_test_chunk_boundary_neighbours()
	_test_negative_world_coordinates()
	_test_snapshot_validation()
	_test_file_save_load()
	print("Voxel terrain smoke test passed | edits, chunk seams, exposed faces, mesh generation and persistence verified.")
	quit(0)


func _test_single_voxel() -> void:
	var terrain = VoxelTerrain.new()
	assert_true(terrain.set_voxel(Vector3i(1, 2, 3), 2), "A valid material edit should succeed.")
	assert_equal(terrain.get_voxel(Vector3i(1, 2, 3)), 2, "Voxel material was not stored.")
	assert_equal(terrain.get_voxel(Vector3i(1, 2, 4)), 0, "Unedited cells should be air.")
	assert_equal(terrain.get_chunk_exposed_face_count(Vector3i.ZERO), 6, "An isolated voxel must expose six faces.")
	assert_true(terrain.set_voxel(Vector3i(1, 2, 3), 0), "Excavation should succeed.")
	assert_equal(terrain.get_chunk_count(), 0, "An empty chunk should be released.")
	assert_false(terrain.set_voxel(Vector3i.ZERO, 256), "Material IDs must fit in one byte.")


func _test_solid_cube_and_excavation() -> void:
	var terrain = VoxelTerrain.new()
	for z in range(2):
		for y in range(2):
			for x in range(2):
				assert_true(terrain.set_voxel(Vector3i(x, y, z), 1), "Cube cell write failed.")

	assert_equal(terrain.get_chunk_solid_voxel_count(Vector3i.ZERO), 8, "A 2x2x2 cube should contain eight cells.")
	assert_equal(terrain.get_chunk_exposed_face_count(Vector3i.ZERO), 24, "A solid 2x2x2 cube should expose 24 unit faces.")

	var mesh: ArrayMesh = terrain.build_chunk_mesh(Vector3i.ZERO)
	assert_equal(mesh.get_surface_count(), 1, "A non-empty chunk should produce one mesh surface.")
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	assert_equal(vertices.size(), 24 * 6, "The reference mesher should emit six vertices per exposed face.")

	assert_true(terrain.set_voxel(Vector3i.ZERO, 0), "Removing a corner voxel should succeed.")
	assert_equal(terrain.get_chunk_solid_voxel_count(Vector3i.ZERO), 7, "Excavation should remove exactly one cell.")
	assert_equal(terrain.get_chunk_exposed_face_count(Vector3i.ZERO), 24, "Removing a corner should replace three outside faces with three cavity faces.")


func _test_chunk_boundary_neighbours() -> void:
	var terrain = VoxelTerrain.new()
	assert_true(terrain.set_voxel(Vector3i(15, 0, 0), 1), "Last cell of first chunk write failed.")
	assert_true(terrain.set_voxel(Vector3i(16, 0, 0), 1), "First cell of second chunk write failed.")

	assert_equal(terrain.get_chunk_count(), 2, "Adjacent boundary cells should occupy two chunks.")
	assert_equal(terrain.get_chunk_exposed_face_count(Vector3i.ZERO), 5, "First chunk should hide the shared boundary face.")
	assert_equal(terrain.get_chunk_exposed_face_count(Vector3i(1, 0, 0)), 5, "Second chunk should hide the shared boundary face.")

	var first_mesh: ArrayMesh = terrain.build_chunk_mesh(Vector3i.ZERO)
	var second_mesh: ArrayMesh = terrain.build_chunk_mesh(Vector3i(1, 0, 0))
	var first_vertices: PackedVector3Array = first_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var second_vertices: PackedVector3Array = second_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_equal(first_vertices.size(), 30, "First chunk should emit five faces, not six.")
	assert_equal(second_vertices.size(), 30, "Second chunk should emit five faces, not six.")


func _test_negative_world_coordinates() -> void:
	var terrain = VoxelTerrain.new()
	assert_true(terrain.set_voxel(Vector3i(-1, 0, 0), 3), "Negative coordinate write failed.")
	assert_equal(terrain.get_voxel(Vector3i(-1, 0, 0)), 3, "Negative world coordinate read failed.")
	assert_equal(terrain.get_chunk_solid_voxel_count(Vector3i(-1, 0, 0)), 1, "Negative coordinates should map to chunk -1.")
	assert_equal(terrain.get_chunk_solid_voxel_count(Vector3i.ZERO), 0, "Negative coordinates must not truncate into chunk zero.")


func _test_snapshot_validation() -> void:
	var terrain = VoxelTerrain.new()
	terrain.set_voxel(Vector3i(-17, 4, 33), 5)
	terrain.set_voxel(Vector3i(16, 0, 0), 2)
	var snapshot: Dictionary = terrain.to_snapshot()
	var restored = VoxelTerrain.from_snapshot(snapshot)
	assert_true(restored != null, "A valid snapshot should load.")
	assert_equal(restored.get_voxel(Vector3i(-17, 4, 33)), 5, "Snapshot lost a negative-coordinate voxel.")
	assert_equal(restored.get_voxel(Vector3i(16, 0, 0)), 2, "Snapshot lost a boundary voxel.")
	assert_equal(JSON.stringify(restored.to_snapshot()), JSON.stringify(snapshot), "Snapshot serialization should be deterministic.")

	var invalid_snapshot: Dictionary = {
		"format_version": VoxelTerrain.FORMAT_VERSION,
		"chunk_size": VoxelTerrain.CHUNK_SIZE,
		"chunks": [{"coord": [0, 0, 0], "cells": [1]}],
	}
	assert_true(VoxelTerrain.from_snapshot(invalid_snapshot) == null, "Truncated chunk data must be rejected.")


func _test_file_save_load() -> void:
	var terrain = VoxelTerrain.new()
	terrain.set_voxel(Vector3i(2, 3, 4), 7)
	terrain.set_voxel(Vector3i(18, 3, 4), 8)
	var path := "user://voxel_terrain_smoke.json"
	assert_true(terrain.save_json(path), "Saving voxel terrain JSON failed.")

	var loaded = VoxelTerrain.load_json(path)
	assert_true(loaded != null, "Loading saved voxel terrain JSON failed.")
	assert_equal(loaded.get_voxel(Vector3i(2, 3, 4)), 7, "Saved terrain lost its first material.")
	assert_equal(loaded.get_voxel(Vector3i(18, 3, 4)), 8, "Saved terrain lost its second chunk.")
	assert_equal(loaded.get_chunk_count(), 2, "Save/load did not preserve chunk count.")


func assert_true(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		quit(1)
		assert(false, message)


func assert_false(condition: bool, message: String) -> void:
	assert_true(not condition, message)


func assert_equal(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		push_error("%s | expected=%s actual=%s" % [message, str(expected), str(actual)])
		quit(1)
		assert(false, message)
