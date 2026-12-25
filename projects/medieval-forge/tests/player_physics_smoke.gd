extends SceneTree

const PlayerControllerScript = preload("res://scripts/player/player_controller.gd")


func _initialize() -> void:
	call_deferred("_run_player_physics_test")


func _run_player_physics_test() -> void:
	var world := Node3D.new()
	world.name = "PlayerPhysicsTestWorld"
	get_root().add_child(world)
	current_scene = world

	var player := PlayerControllerScript.new()
	player.name = "PhysicsTestPlayer"
	world.add_child(player)
	await process_frame

	var launch_event := InputEventKey.new()
	launch_event.keycode = KEY_F
	launch_event.pressed = true
	player._unhandled_input(launch_event)
	await process_frame

	var stone := world.get_node_or_null("ThrownPhysicsTestStone") as RigidBody3D
	if stone == null:
		push_error("Pressing F did not spawn the rigid-body physics test stone.")
		quit(1)
		return
	if not is_equal_approx(stone.mass, 80.0):
		push_error("Physics test stone was created with the wrong mass.")
		quit(1)
		return
	var stone_collision := stone.get_node_or_null("StoneCollisionShape") as CollisionShape3D
	if stone_collision == null or stone_collision.shape == null:
		push_error("Physics test stone is missing its configured collision shape.")
		quit(1)
		return
	if not stone_collision.shape is SphereShape3D:
		push_error("Physics test stone collision is not spherical.")
		quit(1)
		return

	print("Player physics input test passed | F spawned an 80 kg rigid body with a spherical collision shape.")
	quit(0)
