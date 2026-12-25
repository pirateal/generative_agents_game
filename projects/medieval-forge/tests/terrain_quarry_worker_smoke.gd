extends SceneTree

const VoxelTerrainRendererScript = preload("res://scripts/world/voxel_terrain_renderer.gd")
const SettlementDirectorScript = preload("res://scripts/settlement/settlement_director.gd")


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var root := Node3D.new()
	get_root().add_child(root)

	var renderer = VoxelTerrainRendererScript.new()
	renderer.name = "EditableVoxelLandscape"
	root.add_child(renderer)
	var terrain = renderer.get_terrain_data()
	terrain.set_voxel(Vector3i(28, 0, 28), 3)
	terrain.set_voxel(Vector3i(28, 1, 28), 2)
	terrain.set_voxel(Vector3i(28, 2, 28), 1)

	var director = SettlementDirectorScript.new()
	root.add_child(director)
	director.configure(null, renderer)

	var gathered: int = director.gather_stone(1)
	if gathered != 1:
		push_error("Quarry worker should collect one actual rock voxel.")
		quit(1)
		return
	if terrain.get_voxel(Vector3i(28, 2, 28)) != 0:
		push_error("Quarry worker did not remove the grass overburden.")
		quit(1)
		return
	if terrain.get_voxel(Vector3i(28, 1, 28)) != 0:
		push_error("Quarry worker did not remove the soil overburden.")
		quit(1)
		return
	if terrain.get_voxel(Vector3i(28, 0, 28)) != 0:
		push_error("Quarry worker did not excavate the rock voxel.")
		quit(1)
		return
	if director.remaining_stone_deposit != 119:
		push_error("Quarry stone deposit accounting did not decrease by one.")
		quit(1)
		return

	print("Terrain quarry worker smoke test passed | overburden removed | rock mined=1.")
	quit(0)
