extends SceneTree

const ConstructionPlanScript = preload("res://scripts/building/construction_plan.gd")


func _initialize() -> void:
	var plan = ConstructionPlanScript.new()
	if not plan.is_empty() or plan.size() != 0:
		push_error("Construction plan should initialize empty.")
		quit(1)
		return

	if not plan.add(Vector3i(0, 0, 0), Vector3i(2, 1, 1), "sandstone"):
		push_error("Valid staged block was rejected.")
		quit(1)
		return
	if not plan.can_add(Vector3i(2, 0, 0), Vector3i.ONE, "granite"):
		push_error("Adjacent non-overlapping plan item should be accepted.")
		quit(1)
		return
	if plan.add(Vector3i(1, 0, 0), Vector3i.ONE, "brick"):
		push_error("Overlapping staged block should be rejected.")
		quit(1)
		return
	if plan.add(Vector3i(2, -1, 0), Vector3i.ONE, "brick"):
		push_error("Negative-height staged block should be rejected.")
		quit(1)
		return

	var entries: Array[Dictionary] = plan.entries()
	entries[0]["material"] = "corrupt"
	if str(plan.entries()[0]["material"]) != "sandstone":
		push_error("Reading plan entries should return an isolated copy.")
		quit(1)
		return

	var serialized: Array[Dictionary] = plan.to_serialized()
	if serialized.size() != 1 or not (serialized[0]["cell"] is Array):
		push_error("Construction plan should serialize as blueprint-friendly data.")
		quit(1)
		return
	var restored = ConstructionPlanScript.new()
	if not restored.load_serialized(serialized):
		push_error("Valid serialized construction plan should restore.")
		quit(1)
		return
	if restored.size() != 1 or str(restored.entries()[0]["material"]) != "sandstone":
		push_error("Construction plan round-trip did not retain its item.")
		quit(1)
		return

	plan.max_entries = 2
	if not plan.add(Vector3i(2, 0, 0), Vector3i.ONE, "granite"):
		push_error("Second plan item should fit the configured size limit.")
		quit(1)
		return
	if plan.add(Vector3i(3, 0, 0), Vector3i.ONE, "brick"):
		push_error("Construction plan should reject entries beyond its size limit.")
		quit(1)
		return

	var invalid = ConstructionPlanScript.new()
	if invalid.load_serialized([
		{"cell": [0, 0], "dimensions_cells": [1, 1, 1], "material": "sandstone"}
	]):
		push_error("Malformed construction plan should be rejected.")
		quit(1)
		return

	print("Medieval Forge construction plan tests passed.")
	quit(0)
