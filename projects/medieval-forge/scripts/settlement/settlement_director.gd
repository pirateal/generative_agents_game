extends Node
class_name SettlementDirector

const SettlerAgentScript = preload("res://scripts/settlement/settler_agent.gd")

var stone_stockpile: int = 14
var remaining_stone_deposit: int = 120
var _building_controller: Node
var _terrain_renderer: Node
var _quarry_column_index: int = 0
var _quarry_scan_y: int = 12
var _agents: Array[SettlementAgent] = []
var _status_label: Label
var _hud_timer: float = 0.0


func configure(building_controller: Node, terrain_renderer: Node = null) -> void:
	_building_controller = building_controller
	_terrain_renderer = terrain_renderer
	_create_resource_pile()
	_spawn_agents()
	_create_status_hud()


func _process(delta: float) -> void:
	_hud_timer -= delta
	if _hud_timer <= 0.0:
		_hud_timer = 0.5
		_update_status_hud()


func try_spend_stone(amount: int) -> bool:
	if amount <= 0 or stone_stockpile < amount:
		return false
	stone_stockpile -= amount
	return true


func refund_stone(amount: int) -> void:
	stone_stockpile += maxi(0, amount)


func gather_stone(amount: int) -> int:
	if amount <= 0 or remaining_stone_deposit <= 0:
		return 0
	if _terrain_renderer != null:
		return _gather_stone_from_voxel_quarry(amount)
	var collected: int = mini(amount, remaining_stone_deposit)
	remaining_stone_deposit -= collected
	return collected


func _gather_stone_from_voxel_quarry(amount: int) -> int:
	## The gatherer strips surface soil and mines actual rock voxels in a
	## deterministic 8x8 quarry. Only material 3 becomes stockpile stone.
	var terrain_data = _terrain_renderer.get_terrain_data()
	var collected := 0
	var safety_budget := 2048
	while collected < amount and remaining_stone_deposit > 0:
		if _quarry_column_index >= 64 or safety_budget <= 0:
			break
		safety_budget -= 1
		var quarry_x := 28 + (_quarry_column_index % 8)
		var quarry_z := 28 + int(_quarry_column_index / 8)
		if _quarry_scan_y < -2:
			_quarry_column_index += 1
			_quarry_scan_y = 12
			continue
		var cell := Vector3i(quarry_x, _quarry_scan_y, quarry_z)
		var material_id: int = terrain_data.get_voxel(cell)
		_quarry_scan_y -= 1
		if material_id == 0:
			continue
		if not _terrain_renderer.excavate(cell):
			continue
		if material_id == 3:
			collected += 1
			remaining_stone_deposit -= 1
	return collected


func deliver_stone(amount: int) -> void:
	stone_stockpile += maxi(0, amount)


func get_agent_count() -> int:
	return _agents.size()


func get_agents() -> Array[SettlementAgent]:
	return _agents.duplicate()


func _spawn_agents() -> void:
	var mason := SettlerAgentScript.new()
	mason.configure(
		"Mason", "builder", _building_controller, self,
		Vector3(23.0, 0.0, 4.0)
	)
	add_child(mason)
	_agents.append(mason)

	var gatherer_route: Array[Vector3] = [
		Vector3(10.0, 0.0, 6.0),
		Vector3(0.0, 0.0, 14.0),
		Vector3(0.0, 0.0, 24.0),
		Vector3(20.0, 0.0, 26.0),
		Vector3(32.0, 0.0, 32.0)
	]
	var return_route: Array[Vector3] = [
		Vector3(20.0, 0.0, 26.0),
		Vector3(0.0, 0.0, 24.0),
		Vector3(0.0, 0.0, 14.0),
		Vector3(10.0, 0.0, 6.0),
		Vector3(8.0, 0.0, -8.0)
	]
	var gatherer := SettlerAgentScript.new()
	gatherer.configure(
		"Forester", "gatherer", _building_controller, self,
		Vector3(8.0, 0.0, -8.0), gatherer_route, return_route
	)
	add_child(gatherer)
	_agents.append(gatherer)

	var patrol_route: Array[Vector3] = [
		Vector3(-14.0, 0.0, 12.0),
		Vector3(14.0, 0.0, 12.0),
		Vector3(14.0, 0.0, -14.0),
		Vector3(-14.0, 0.0, -14.0)
	]
	var guard := SettlerAgentScript.new()
	guard.configure(
		"Watchman", "guard", _building_controller, self,
		Vector3(-14.0, 0.0, 12.0), patrol_route
	)
	add_child(guard)
	_agents.append(guard)


func _create_resource_pile() -> void:
	var pile := Node3D.new()
	pile.name = "StoneResourceDeposit"
	pile.position = Vector3(32.0, 0.0, 32.0)
	add_child(pile)

	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.43, 0.45, 0.44)
	stone_material.roughness = 0.96
	for i in range(7):
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 0.7
		rock_mesh.height = 1.2
		var rock := MeshInstance3D.new()
		rock.name = "QuarriedStone_%02d" % i
		rock.mesh = rock_mesh
		rock.position = Vector3(
			float((i % 3) - 1) * 0.9,
			0.55 + float(i % 2) * 0.25,
			float(int(i / 3) - 1) * 0.8
		)
		rock.scale = Vector3(1.0 + float(i % 2) * 0.25, 0.8, 0.9)
		rock.material_override = stone_material
		pile.add_child(rock)


func _create_status_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "SettlementAgentHUD"
	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 158.0)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.84))
	margin.add_child(_status_label)
	panel.add_child(margin)
	layer.add_child(panel)
	add_child(layer)
	_update_status_hud()


func _update_status_hud() -> void:
	if _status_label == null:
		return
	var lines: Array[String] = []
	for agent in _agents:
		lines.append(agent.status_summary())
	_status_label.text = "SETTLEMENT AI  |  stone stockpile: %d\n%s" % [
		stone_stockpile, "\n".join(lines)
	]
