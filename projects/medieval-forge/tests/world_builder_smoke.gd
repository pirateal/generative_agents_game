extends SceneTree

const WorldBuilderScript = preload("res://scripts/world_builder.gd")


func _initialize() -> void:
	var world := Node3D.new()
	world.name = "WorldBuilderTestRoot"
	get_root().add_child(world)
	WorldBuilderScript.build(world)

	var ground := world.get_node_or_null("Ground")
	var castle := world.get_node_or_null("CastleSettlement")
	var environment := world.get_node_or_null("WorldEnvironment")
	if ground == null or castle == null or environment == null:
		push_error("Procedural world is missing its ground, castle, or environment root.")
		quit(1)
		return
	if castle.get_child_count() < 80:
		push_error("Procedural castle did not create the expected visible architecture.")
		quit(1)
		return
	if _count_static_bodies(world) < 12:
		push_error("Procedural world is missing static collision bodies for its architecture.")
		quit(1)
		return

	print(
		"Procedural world smoke test passed | castle nodes=%d | static bodies=%d"
		% [castle.get_child_count(), _count_static_bodies(world)]
	)
	quit(0)


func _count_static_bodies(node: Node) -> int:
	var count := 1 if node is StaticBody3D else 0
	for child in node.get_children():
		count += _count_static_bodies(child)
	return count
