extends CharacterBody3D
class_name SettlementAgent

const GRAVITY: float = 9.81
const WALK_SPEED: float = 2.8

var agent_id: String = ""
var role: String = "guard"
var building_controller
var settlement_director
var _spawn_position: Vector3 = Vector3.ZERO
var _route: Array = []
var _return_route: Array = []
var _route_index: int = 0
var _state: String = "idle"
var _work_timer: float = 0.0
var _build_index: int = 0
var _build_row: int = 0
var _cargo_stone: int = 0
var _patrol_laps: int = 0
var _skill_xp: Dictionary = {
	"building": 0.0,
	"gathering": 0.0,
	"defence": 0.0
}
var _name_label: Label3D
var _arm_pivots: Array[Node3D] = []
var _leg_pivots: Array[Node3D] = []
var _walk_cycle: float = 0.0
var _work_animation_time: float = 0.0
var _mining_tool_pivot: Node3D
var _carried_stone_visual: MeshInstance3D


func configure(
	new_id: String,
	new_role: String,
	controller,
	director,
	spawn: Vector3,
	outbound_route: Array = [],
	return_route: Array = []
) -> void:
	agent_id = new_id
	role = new_role
	building_controller = controller
	settlement_director = director
	_spawn_position = spawn
	_route = outbound_route.duplicate()
	_return_route = return_route.duplicate()


func _ready() -> void:
	name = "Settler_%s" % agent_id
	position = _spawn_position
	_build_collision()
	_build_visuals()
	match role:
		"builder":
			_state = "walking_to_stockpile"
		"gatherer":
			_state = "travelling_to_resource"
			_route_index = 0
		_:
			_state = "patrolling"
			_route_index = 0
	_update_name_label()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.05

	match role:
		"builder":
			_tick_builder(delta)
		"gatherer":
			_tick_gatherer(delta)
		_:
			_tick_guard(delta)

	move_and_slide()
	_update_locomotion_animation(delta)
	_update_work_visuals(delta)


func award_skill(skill_name: String, experience: float) -> void:
	if not _skill_xp.has(skill_name) or experience <= 0.0:
		return
	var old_level := get_skill_level(skill_name)
	_skill_xp[skill_name] = float(_skill_xp[skill_name]) + experience
	var new_level := get_skill_level(skill_name)
	if new_level > old_level:
		print("%s improved %s to level %d." % [agent_id, skill_name, new_level])
	_update_name_label()


func get_skill_level(skill_name: String) -> int:
	if not _skill_xp.has(skill_name):
		return 1
	return 1 + int(floor(float(_skill_xp[skill_name]) / 100.0))


func get_skill_experience(skill_name: String) -> float:
	return float(_skill_xp.get(skill_name, 0.0))


func status_summary() -> String:
	match role:
		"builder":
			return "%s: mason Lv %d (%s)" % [agent_id, get_skill_level("building"), _state]
		"gatherer":
			return "%s: gatherer Lv %d (%s)" % [agent_id, get_skill_level("gathering"), _state]
		_:
			return "%s: guard Lv %d (%s)" % [agent_id, get_skill_level("defence"), _state]


func _tick_builder(delta: float) -> void:
	if _state == "walking_to_stockpile":
		if _move_toward(Vector3(21.0, 0.0, 4.0)):
			_state = "loading_stone"
			_work_timer = 0.7
		return

	if _state == "loading_stone":
		_stop_horizontal()
		_work_timer -= delta
		if _work_timer <= 0.0:
			if settlement_director != null and settlement_director.try_spend_stone(1):
				_cargo_stone = 1
				_state = "carrying_to_worksite"
			else:
				_state = "waiting_for_stone"
				_work_timer = 2.5
		return

	if _state == "carrying_to_worksite":
		if _move_toward(Vector3(23.0, 0.0, 0.0)):
			_state = "building"
			_work_timer = 0.6
		return

	if _state == "waiting_for_stone":
		_stop_horizontal()
		_work_timer -= delta
		if _work_timer <= 0.0:
			_state = "walking_to_stockpile"
		return

	if _state == "blocked":
		_stop_horizontal()
		_work_timer -= delta
		if _work_timer <= 0.0:
			_state = "walking_to_stockpile"
		return

	if _state == "resting":
		_stop_horizontal()
		_work_timer -= delta
		if _work_timer <= 0.0:
			_build_row = 0
			_build_index = 0
			_state = "walking_to_stockpile"
		return

	if _state != "building":
		_stop_horizontal()
		return

	_stop_horizontal()
	_work_timer -= delta
	if _work_timer > 0.0:
		return
	if _cargo_stone <= 0:
		_state = "walking_to_stockpile"
		return
	if building_controller == null:
		settlement_director.refund_stone(_cargo_stone)
		_cargo_stone = 0
		_state = "blocked"
		_work_timer = 4.0
		return

	var cell := Vector3i(
		26 + (_build_index % 2),
		int(_build_index / 2),
		-3 + _build_row
	)
	var built: bool = building_controller.place_agent_block(
		cell, Vector3i.ONE, "sandstone"
	)
	if not built:
		settlement_director.refund_stone(_cargo_stone)
		_cargo_stone = 0
		_state = "blocked"
		_work_timer = 4.0
		print("%s paused: its masonry placement needs a clearer support layout." % agent_id)
		return

	_cargo_stone = 0
	_build_index += 1
	award_skill("building", 22.0)
	_work_timer = maxf(1.1, 3.4 - float(get_skill_level("building") - 1) * 0.22)
	if _build_index >= 6:
		_build_index = 0
		_build_row += 1
		award_skill("building", 18.0)
		if _build_row >= 4:
			_state = "resting"
			_work_timer = 10.0
			print("%s completed a small masonry wall and is planning the next section.")


func _tick_gatherer(delta: float) -> void:
	if _state == "collecting":
		_stop_horizontal()
		_work_timer -= delta
		if _work_timer > 0.0:
			return
		_cargo_stone = settlement_director.gather_stone(4)
		if _cargo_stone > 0:
			award_skill("gathering", 24.0 * float(_cargo_stone))
			_state = "returning_to_stockpile"
			_route_index = 0
		else:
			_work_timer = 4.0
		return

	if _state == "travelling_to_resource":
		if _follow_route(_route):
			_state = "collecting"
			_work_timer = 1.8
		return

	if _state == "returning_to_stockpile":
		if _follow_route(_return_route):
			settlement_director.deliver_stone(_cargo_stone)
			print("%s delivered %d stones to the castle stockpile." % [agent_id, _cargo_stone])
			_cargo_stone = 0
			_state = "travelling_to_resource"
			_route_index = 0
		return

	_stop_horizontal()


func _tick_guard(delta: float) -> void:
	if _route.is_empty():
		_stop_horizontal()
		return
	if _state == "pausing_on_patrol":
		_stop_horizontal()
		_work_timer -= delta
		if _work_timer <= 0.0:
			_state = "patrolling"
		return
	if _state != "patrolling":
		_state = "patrolling"
	if _follow_route(_route):
		_patrol_laps += 1
		award_skill("defence", 8.0)
		_state = "pausing_on_patrol"
		_work_timer = 0.55
		if _patrol_laps % 4 == 0:
			print("%s completed a courtyard patrol. Awareness is improving." % agent_id)


func _follow_route(route: Array) -> bool:
	if route.is_empty():
		_stop_horizontal()
		return true
	if _route_index >= route.size():
		_route_index = 0
		return true
	var target: Vector3 = route[_route_index]
	if _move_toward(target):
		_route_index += 1
		if _route_index >= route.size():
			_route_index = 0
			return true
	return false


func _move_toward(target: Vector3) -> bool:
	var offset := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if offset.length() < 0.65:
		_stop_horizontal()
		return true
	var direction := offset.normalized()
	var speed := WALK_SPEED
	if role == "builder":
		speed *= 0.92
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	look_at(global_position + direction, Vector3.UP)
	return false


func _update_locomotion_animation(delta: float) -> void:
	if _arm_pivots.size() != 2 or _leg_pivots.size() != 2:
		return

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if horizontal_speed > 0.12:
		_walk_cycle += delta * horizontal_speed * 3.6
		var stride_strength := clampf(horizontal_speed / WALK_SPEED, 0.25, 1.0)
		var swing := sin(_walk_cycle) * 0.48 * stride_strength
		_arm_pivots[0].rotation.x = -swing
		_arm_pivots[1].rotation.x = swing
		_leg_pivots[0].rotation.x = swing
		_leg_pivots[1].rotation.x = -swing
	else:
		for pivot in _arm_pivots:
			pivot.rotation.x = move_toward(pivot.rotation.x, 0.0, delta * 3.5)
		for pivot in _leg_pivots:
			pivot.rotation.x = move_toward(pivot.rotation.x, 0.0, delta * 3.5)


func _update_work_visuals(delta: float) -> void:
	if role == "gatherer":
		if _state == "collecting":
			_work_animation_time += delta
			if _arm_pivots.size() == 2:
				_arm_pivots[1].rotation.x = -0.85 + sin(_work_animation_time * 8.0) * 0.28
			if _mining_tool_pivot != null:
				_mining_tool_pivot.visible = true
		else:
			if _mining_tool_pivot != null:
				_mining_tool_pivot.visible = false
	if _carried_stone_visual != null:
		var carrying := _state == "returning_to_stockpile" if role == "gatherer" else _state == "carrying_to_worksite"
		_carried_stone_visual.visible = _cargo_stone > 0 and carrying


func _stop_horizontal() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)


func _build_visuals() -> void:
	var tunic_colour := Color(0.37, 0.25, 0.16)
	match role:
		"builder":
			tunic_colour = Color(0.48, 0.29, 0.13)
		"gatherer":
			tunic_colour = Color(0.22, 0.38, 0.23)
		"guard":
			tunic_colour = Color(0.24, 0.30, 0.43)

	var tunic := _make_material(tunic_colour)
	var leather := _make_material(Color(0.20, 0.12, 0.075))
	var skin := _make_material(Color(0.72, 0.53, 0.39))
	var cap := _make_material(Color(0.16, 0.18, 0.16))

	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.34
	torso_mesh.height = 1.15
	_add_mesh("Tunic", torso_mesh, Vector3(0.0, 1.13, 0.0), tunic)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	_add_mesh("Head", head_mesh, Vector3(0.0, 1.93, 0.0), skin)

	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.22
	cap_mesh.bottom_radius = 0.28
	cap_mesh.height = 0.16
	_add_mesh("Cap", cap_mesh, Vector3(0.0, 2.17, 0.0), cap)

	for side in [-1.0, 1.0]:
		var side_name := "Left" if side < 0.0 else "Right"

		var arm_pivot := Node3D.new()
		arm_pivot.name = "ArmPivot%s" % side_name
		arm_pivot.position = Vector3(side * 0.42, 1.55, 0.0)
		add_child(arm_pivot)
		_arm_pivots.append(arm_pivot)

		var arm_mesh := CylinderMesh.new()
		arm_mesh.top_radius = 0.085
		arm_mesh.bottom_radius = 0.105
		arm_mesh.height = 0.82
		var arm := MeshInstance3D.new()
		arm.name = "Arm"
		arm.mesh = arm_mesh
		arm.position = Vector3(0.0, -0.41, 0.0)
		arm.rotation.z = side * deg_to_rad(-12.0)
		arm.material_override = tunic
		arm_pivot.add_child(arm)

		var leg_pivot := Node3D.new()
		leg_pivot.name = "LegPivot%s" % side_name
		leg_pivot.position = Vector3(side * 0.15, 0.77, 0.0)
		add_child(leg_pivot)
		_leg_pivots.append(leg_pivot)

		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.10
		leg_mesh.bottom_radius = 0.12
		leg_mesh.height = 0.74
		var leg := MeshInstance3D.new()
		leg.name = "Leg"
		leg.mesh = leg_mesh
		leg.position = Vector3(0.0, -0.37, 0.0)
		leg.material_override = leather
		leg_pivot.add_child(leg)

	if role == "gatherer" and _arm_pivots.size() == 2:
		_mining_tool_pivot = Node3D.new()
		_mining_tool_pivot.name = "MiningTool"
		_mining_tool_pivot.position = Vector3(0.0, -0.62, 0.02)
		_arm_pivots[1].add_child(_mining_tool_pivot)
		var handle_mesh := CylinderMesh.new()
		handle_mesh.top_radius = 0.035
		handle_mesh.bottom_radius = 0.045
		handle_mesh.height = 0.9
		var handle := MeshInstance3D.new()
		handle.name = "PickaxeHandle"
		handle.mesh = handle_mesh
		handle.position.y = -0.38
		handle.material_override = _make_material(Color(0.31, 0.19, 0.10))
		_mining_tool_pivot.add_child(handle)
		var pickaxe_head_mesh := BoxMesh.new()
		pickaxe_head_mesh.size = Vector3(0.62, 0.12, 0.14)
		var head := MeshInstance3D.new()
		head.name = "PickaxeHead"
		head.mesh = pickaxe_head_mesh
		head.position = Vector3(0.0, -0.82, 0.0)
		head.material_override = _make_material(Color(0.34, 0.36, 0.37))
		_mining_tool_pivot.add_child(head)

	if role == "builder" or role == "gatherer":
		_carried_stone_visual = MeshInstance3D.new()
		_carried_stone_visual.name = "CarriedStone"
		var cargo_mesh := BoxMesh.new()
		cargo_mesh.size = Vector3(0.48, 0.42, 0.38)
		_carried_stone_visual.mesh = cargo_mesh
		_carried_stone_visual.position = Vector3(0.0, 1.25, 0.30)
		_carried_stone_visual.material_override = _make_material(Color(0.48, 0.47, 0.43))
		_carried_stone_visual.visible = false
		add_child(_carried_stone_visual)

	_name_label = Label3D.new()
	_name_label.name = "AgentName"
	_name_label.position = Vector3(0.0, 2.55, 0.0)
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.font_size = 30
	_name_label.outline_size = 5
	_name_label.modulate = Color(0.98, 0.93, 0.80)
	add_child(_name_label)
	_update_name_label()


func _add_mesh(node_name: String, mesh: Mesh, mesh_position: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = mesh_position
	instance.material_override = material
	add_child(instance)


func _make_material(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.88
	return material


func _update_name_label() -> void:
	if _name_label == null:
		return
	var skill_name := "defence"
	if role == "builder":
		skill_name = "building"
	elif role == "gatherer":
		skill_name = "gathering"
	_name_label.text = "%s  Lv %d" % [agent_id, get_skill_level(skill_name)]
