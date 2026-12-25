extends SceneTree

const RendererScript = preload("res://scripts/world/voxel_terrain_renderer.gd")
const PlayerControllerScript = preload("res://scripts/player/player_controller.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var renderer = RendererScript.new()
	renderer.name = "EditableVoxelLandscape"
	root.add_child(renderer)
	renderer.generate_demo_landscape(18)
	var cell := Vector3i(0, -1, 0)
	assert_true(PlayerControllerScript.edit_terrain_cell(renderer, cell, false), "Player adapter should excavate the targeted voxel.")
	assert_equal(renderer.get_terrain_data().get_voxel(cell), 0, "Excavation should write air to voxel data.")
	assert_true(PlayerControllerScript.edit_terrain_cell(renderer, cell, true), "Player adapter should place a soil voxel.")
	assert_equal(renderer.get_terrain_data().get_voxel(cell), 2, "Placement should retain soil material ID.")
	assert_false(PlayerControllerScript.edit_terrain_cell(null, cell, true), "Editing should reject a missing renderer safely.")
	print("Player terrain editing smoke test passed | excavation and placement adapter verified.")
	quit(0)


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
