extends SceneTree

const RepairQueueScript = preload("res://scripts/building/masonry_repair_queue.gd")


func _entry(block_id: String, x: int, material: String = "sandstone") -> Dictionary:
	return {
		"id": block_id,
		"cell": Vector3i(x, 2, 0),
		"dimensions_cells": Vector3i(2, 1, 1),
		"material": material
	}


func _initialize() -> void:
	var queue = RepairQueueScript.new()
	if not queue.is_empty() or queue.size() != 0:
		push_error("Repair queue should initialize empty.")
		quit(1)
		return

	if not queue.add(_entry("1", 0)) or not queue.add(_entry("2", 2, "granite")):
		push_error("Valid repair entries should be accepted.")
		quit(1)
		return
	if queue.size() != 2 or str(queue.latest()["id"]) != "2":
		push_error("Repair queue should preserve insertion order and expose the newest item.")
		quit(1)
		return

	var latest: Dictionary = queue.latest()
	latest["id"] = "mutated"
	if str(queue.latest()["id"]) != "2":
		push_error("Reading the latest repair entry should not mutate stored state.")
		quit(1)
		return

	var serialized: Array[Dictionary] = queue.to_serialized()
	if serialized.size() != 2 or not (serialized[0]["cell"] is Array):
		push_error("Repair queue serialization should use blueprint-compatible arrays.")
		quit(1)
		return

	var restored = RepairQueueScript.new()
	if not restored.load_serialized(serialized):
		push_error("Valid serialized repair queue should restore.")
		quit(1)
		return
	if restored.size() != 2 or restored.pop_latest()["material"] != "granite":
		push_error("Repair queue round-trip lost its newest entry.")
		quit(1)
		return
	if restored.pop_oldest()["id"] != "1" or not restored.is_empty():
		push_error("Repair queue pop order should be newest-first and oldest-first as requested.")
		quit(1)
		return

	var bounded = RepairQueueScript.new()
	bounded.max_entries = 2
	bounded.add(_entry("A", 0))
	bounded.add(_entry("B", 1))
	bounded.add(_entry("C", 2))
	if bounded.size() != 2 or bounded.pop_oldest()["id"] != "B":
		push_error("Repair queue should evict the oldest item at its size limit.")
		quit(1)
		return

	var invalid = RepairQueueScript.new()
	if invalid.add({"id": "", "cell": Vector3i.ZERO, "dimensions_cells": Vector3i.ONE, "material": "sandstone"}):
		push_error("Repair queue should reject entries without a stable identifier.")
		quit(1)
		return
	if invalid.load_serialized([{"id": "bad", "cell": [0, 2], "dimensions_cells": [1, 1, 1], "material": "sandstone"}]):
		push_error("Repair queue should reject malformed saved coordinates.")
		quit(1)
		return

	print("Medieval Forge masonry repair queue tests passed.")
	quit(0)
