extends SceneTree

const RendererScript = preload("res://scripts/world/voxel_terrain_renderer.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var renderer = RendererScript.new()
	root.add_child(renderer)
	renderer.generate_demo_landscape(18)
	var data = renderer.get_terrain_data()
	assert_true(data.get_chunk_count() > 0, "Demo landscape should allocate voxel chunks.")
	assert_equal(data.get_voxel(Vector3i(0, -1, 0)), 1, "Castle footprint should have a level top surface.")
	assert_true(renderer.get_child_count() > 0, "Voxel chunks should produce visible scene nodes.")

	var found_mesh := false
	var found_collision := false
	for chunk in renderer.get_children():
		for child in chunk.get_children():
			if child is MeshInstance3D:
				found_mesh = child.mesh != null and child.mesh.get_surface_count() > 0
			if child is StaticBody3D:
				for collision in child.get_children():
					if collision is CollisionShape3D:
						found_collision = collision.shape != null
	assert_true(found_mesh, "Rendered chunks must contain a mesh surface.")
	assert_true(found_collision, "Rendered chunks must contain collision shapes.")

	assert_true(renderer.excavate(Vector3i(0, -1, 0)), "Excavation should modify the authoritative voxel data.")
	assert_equal(data.get_voxel(Vector3i(0, -1, 0)), 0, "Excavated voxel should become air.")
	assert_true(renderer.place_voxel(Vector3i(0, -1, 0), 2), "Voxel placement should restore an excavated cell.")
	assert_equal(data.get_voxel(Vector3i(0, -1, 0)), 2, "Placed voxel material should be retained.")

	print("Voxel terrain renderer smoke test passed | chunk meshes, collision and live edits verified.")
	quit(0)


func assert_true(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		quit(1)
		assert(false, message)


func assert_equal(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		push_error("%s | expected=%s actual=%s" % [message, str(expected), str(actual)])
		quit(1)
		assert(false, message)
