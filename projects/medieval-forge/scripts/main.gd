extends Node3D

const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player/player_controller.gd")
const SettlementDirectorScript = preload("res://scripts/settlement/settlement_director.gd")


func _ready() -> void:
	WorldBuilderScript.build(self)
	_build_hud()
	_spawn_player()
	_spawn_settlement_ai()


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.modulate = Color(1.0, 1.0, 1.0, 0.92)
	var label := Label.new()
	label.text = "MEDIEVAL FORGE  |  WASD move  |  Shift sprint  |  Mouse look  |  Space jump\n1-5 stone sizes  |  T material  |  R rotate  |  A arch mode  |  P arch profile\nLeft click build  |  Right click remove  |  Q dig terrain  |  E place soil  |  F throw a heavy physics stone\nB stage plan  |  C commit  |  X cancel  |  H repair  |  Z/Y undo/redo  |  F5/F9 save/load"
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86))
	label.add_theme_color_override("font_shadow_color", Color(0.04, 0.035, 0.025, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	panel.add_child(label)
	layer.add_child(panel)
	add_child(layer)


func _spawn_player() -> void:
	var player := PlayerControllerScript.new()
	player.name = "Player"
	player.position = Vector3(0.0, 2.0, 46.0)
	add_child(player)



func _spawn_settlement_ai() -> void:
	var player: Node = get_node("Player")
	var building_controller: Node = player.get_node("BuildingController")
	var director = SettlementDirectorScript.new()
	director.name = "SettlementAIDirector"
	add_child(director)
	director.configure(building_controller, get_node_or_null("EditableVoxelLandscape"))
