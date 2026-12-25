extends CharacterBody3D

const BuildingControllerScript = preload("res://scripts/building/building_controller.gd")

const WALK_SPEED: float = 5.0
const SPRINT_SPEED: float = 8.0
const JUMP_VELOCITY: float = 4.5
const MOUSE_SENSITIVITY: float = 0.0022
const GRAVITY: float = 9.81

var camera: Camera3D


func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0.0, 1.62, 0.0)
	camera.current = true
	add_child(camera)

	var builder = BuildingControllerScript.new()
	builder.name = "BuildingController"
	add_child(builder)
	builder.configure(camera)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_F:
				_throw_physics_test_stone()
			KEY_Q:
				_edit_voxel_from_camera(false)
			KEY_E:
				_edit_voxel_from_camera(true)
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_key_pressed(KEY_SPACE):
		velocity.y = JUMP_VELOCITY

	var input_vector := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_vector.y += 1.0
	input_vector = input_vector.normalized()

	var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
	var world_direction := (global_transform.basis * local_direction).normalized()
	var move_speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
	velocity.x = world_direction.x * move_speed
	velocity.z = world_direction.z * move_speed
	move_and_slide()



static func edit_terrain_cell(terrain_renderer: Node, world_cell: Vector3i, placing: bool) -> bool:
	if terrain_renderer == null:
		return false
	if placing:
		return terrain_renderer.place_voxel(world_cell, 2)
	return terrain_renderer.excavate(world_cell)


func _edit_voxel_from_camera(placing: bool) -> void:
	if camera == null:
		return
	var ray_origin := camera.global_position
	var ray_direction := -camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * 9.0)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if not (collider is Node) or collider.name != "TerrainCollision":
		return
	var surface_position: Vector3 = hit["position"]
	var surface_normal: Vector3 = hit["normal"]
	var target_position := surface_position + surface_normal * (0.51 if placing else -0.02)
	var world_cell := Vector3i(floori(target_position.x), floori(target_position.y), floori(target_position.z))
	var terrain_renderer := get_tree().root.find_child("EditableVoxelLandscape", true, false)
	if edit_terrain_cell(terrain_renderer, world_cell, placing):
		print("Terrain voxel %s at %s." % ["placed" if placing else "excavated", str(world_cell)])


func _throw_physics_test_stone() -> void:
	if camera == null:
		return
	var stone := RigidBody3D.new()
	stone.name = "ThrownPhysicsTestStone"
	stone.mass = 80.0
	stone.continuous_cd = true

	var sphere := SphereMesh.new()
	sphere.radius = 0.42
	sphere.height = 0.84
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = sphere
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.30, 0.34, 0.36)
	stone_material.roughness = 0.88
	mesh_instance.material_override = stone_material
	stone.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	collision.name = "StoneCollisionShape"
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 0.42
	collision.shape = sphere_shape
	stone.add_child(collision)

	get_tree().current_scene.add_child(stone)
	var forward: Vector3 = -camera.global_basis.z
	stone.global_position = camera.global_position + forward * 1.8
	stone.apply_central_impulse(forward * stone.mass * 16.0)
	var lifetime := get_tree().create_timer(20.0)
	lifetime.timeout.connect(stone.queue_free)
