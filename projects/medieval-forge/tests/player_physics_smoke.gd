extends SceneTree

const PlayerControllerScript = preload("res://scripts/player/player_controller.gd")


func _initialize() -> void:
	var world := Node3D.new()
	world.name = "PlayerPhysicsTestWorld"
	get_root().add_child(world)
	current_scene = world

	var player := PlayerControllerScript.new()
	player.name = "PhysicsTestPlayer"
	world.add_child(player)

	var launch_event := InputEventKey.new()
	launch_event.keycode = KEY_F
	launch_event.pressed = true
	player._unhandled_input(launch_event)

	var stone := world.get_node_or_null("ThrownPhysicsTestStone") as RigidBody3D
	if stone == null:
		push_error("Pressing F did not spawn the rigid-body physics test stone.")
		quit(1)
		return
	if not is_equal_approx(stone.mass, 80.0):
		push_error("Physics test stone was created with the wrong mass.")
		quit(1)
		return
	if stone.get_node_or_null("CollisionShape3D") == null:
		push_error("Physics test stone is missing its collision shape.")
		quit(1)
		return

	print("Player physics input test passed | F spawned an 80 kg rigid body with collision.")
	quit(0)
