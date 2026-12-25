extends SceneTree

const SettlementDirectorScript = preload("res://scripts/settlement/settlement_director.gd")


func _initialize() -> void:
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

	print("Settlement AI smoke test passed | agents=3 | mason skill progression and stockpile checks passed.")
	quit(0)
