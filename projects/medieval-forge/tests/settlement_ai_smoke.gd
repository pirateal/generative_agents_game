extends SceneTree

const SettlementDirectorScript = preload("res://scripts/settlement/settlement_director.gd")


func _initialize() -> void:
	call_deferred("_run_settlement_ai_test")


func _run_settlement_ai_test() -> void:
	var scene := Node3D.new()
	scene.name = "SettlementAITestRoot"
	get_root().add_child(scene)

	var director = SettlementDirectorScript.new()
	scene.add_child(director)
	director.configure(null)

	if director.get_agent_count() != 3:
		push_error("Settlement director should spawn a mason, gatherer and guard.")
		quit(1)
		return

	var agents: Array = director.get_agents()
	var mason = agents[0]
	var gatherer = agents[1]
	var guard = agents[2]
	if mason.role != "builder" or gatherer.role != "gatherer" or guard.role != "guard":
		push_error("Settlement agents were assigned the wrong roles.")
		quit(1)
		return

	for agent in agents:
		for pivot_name in ["ArmPivotLeft", "ArmPivotRight", "LegPivotLeft", "LegPivotRight"]:
			if agent.get_node_or_null(pivot_name) == null:
				push_error("%s is missing animated limb pivot %s." % [agent.agent_id, pivot_name])
				quit(1)
				return

	mason.velocity = Vector3(2.8, 0.0, 0.0)
	mason._update_locomotion_animation(0.1)
	var left_arm := mason.get_node("ArmPivotLeft") as Node3D
	var stride_angle := absf(left_arm.rotation.x)
	if stride_angle < 0.05:
		push_error("Moving settlers should animate their arms and legs.")
		quit(1)
		return
	mason.velocity = Vector3.ZERO
	mason._update_locomotion_animation(0.1)
	if absf(left_arm.rotation.x) >= stride_angle:
		push_error("Settler limbs should ease back to an idle pose when stopped.")
		quit(1)
		return

	if gatherer.get_node_or_null("ArmPivotRight/MiningTool") == null:
		push_error("Gatherer should visibly carry a mining tool.")
		quit(1)
		return
	if gatherer.get_node_or_null("CarriedStone") == null:
		push_error("Gatherer should have a visible cargo display.")
		quit(1)
		return
	if mason.get_node_or_null("CarriedStone") == null:
		push_error("Mason should have a visible stone-carrying display.")
		quit(1)
		return
	mason._cargo_stone = 1
	mason._state = "carrying_to_worksite"
	mason._update_work_visuals(0.1)
	if not mason.get_node("CarriedStone").visible:
		push_error("Mason should visibly carry a stone from the stockpile to the wall.")
		quit(1)
		return
	mason._cargo_stone = 0
	mason._state = "building"
	mason._update_work_visuals(0.1)
	if mason.get_node("CarriedStone").visible:
		push_error("Mason should clear carried stone after placement.")
		quit(1)
		return
	gatherer._state = "collecting"
	gatherer._update_work_visuals(0.1)
	if not gatherer.get_node("ArmPivotRight/MiningTool").visible:
		push_error("Mining tool should be visible during quarry work.")
		quit(1)
		return
	gatherer._cargo_stone = 2
	gatherer._state = "returning_to_stockpile"
	gatherer._update_work_visuals(0.1)
	if not gatherer.get_node("CarriedStone").visible:
		push_error("Collected stone should be visible while returning to the stockpile.")
		quit(1)
		return
	gatherer._cargo_stone = 0
	gatherer._state = "travelling_to_resource"
	gatherer._update_work_visuals(0.1)
	if gatherer.get_node("CarriedStone").visible:
		push_error("Cargo visual should clear after delivery.")
		quit(1)
		return

	if mason.get_skill_level("building") != 1:
		push_error("New mason should start at building skill level 1.")
		quit(1)
		return
	mason.award_skill("building", 100.0)
	if mason.get_skill_level("building") != 2:
		push_error("Mason skill experience did not advance its level.")
		quit(1)
		return

	var initial_stockpile: int = director.stone_stockpile
	if not director.try_spend_stone(2):
		push_error("Mason should be able to withdraw available stockpile stone.")
		quit(1)
		return
	director.refund_stone(1)
	if director.stone_stockpile != initial_stockpile - 1:
		push_error("Settlement material stockpile accounting is inconsistent.")
		quit(1)
		return

	print("Settlement AI smoke test passed | agents=3 | limb gait, skill progression and stockpile checks passed.")
	quit(0)
