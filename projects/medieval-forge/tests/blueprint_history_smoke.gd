extends SceneTree

const BlueprintHistoryScript = preload("res://scripts/building/blueprint_history.gd")


func _initialize() -> void:
	var history = BlueprintHistoryScript.new()
	history.record("empty")
	if not history.can_undo() or history.can_redo():
		push_error("Recording a construction snapshot did not initialize undo history.")
		quit(1)
		return

	var undone: String = history.undo("with_block")
	if undone != "empty" or not history.can_redo() or history.can_undo():
		push_error("Undo did not restore the previous construction snapshot.")
		quit(1)
		return

	var redone: String = history.redo("empty")
	if redone != "with_block" or not history.can_undo() or history.can_redo():
		push_error("Redo did not restore the later construction snapshot.")
		quit(1)
		return

	history.record("after_redo")
	if history.can_redo():
		push_error("Recording a new build action should clear the redo stack.")
		quit(1)
		return

	history.max_history = 2
	history.clear()
	history.record("A")
	history.record("B")
	history.record("C")
	if not history.can_undo():
		push_error("History size limit removed all snapshots unexpectedly.")
		quit(1)
		return
	if history.undo("D") != "C" or history.undo("C") != "B":
		push_error("History capacity should retain only the newest snapshots.")
		quit(1)
		return
	if history.can_undo():
		push_error("Oldest snapshot should be evicted at the configured history limit.")
		quit(1)
		return

	print("Medieval Forge blueprint undo/redo tests passed.")
	quit(0)
