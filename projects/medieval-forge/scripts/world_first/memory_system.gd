extends RefCounted
class_name WorldAgentMemory

const WORKING_LIMIT: int = 16
const SHORT_LIMIT: int = 48
const LONG_LIMIT: int = 96


func record_observation(state: WorldAgentState, observation: Dictionary) -> bool:
	# Callers must explicitly identify direct perception or the body's own action.
	if not bool(observation.get("perceived", false)) and not bool(observation.get("performed", false)):
		return false
	var detail := String(observation.get("detail", "")).strip_edges()
	if detail.is_empty():
		return false

	var record := {
		"kind": String(observation.get("kind", "observation")),
		"detail": detail,
		"position": observation.get("position", state.proprioception.get("position", Vector3.ZERO)),
		"observed_at": float(observation.get("observed_at", 0.0)),
		"source": "body_perception_or_action"
	}
	if _is_near_duplicate(state.working_memory, record):
		return false

	state.working_memory.append(record)
	_roll_memories(state)
	return true


func _is_near_duplicate(records: Array[Dictionary], candidate: Dictionary) -> bool:
	for item in records:
		if item.get("kind") == candidate["kind"] and item.get("detail") == candidate["detail"]:
			var old_position: Vector3 = item.get("position", Vector3.ZERO)
			var new_position: Vector3 = candidate["position"]
			if old_position.distance_to(new_position) < 1.0:
				return true
	return false


func _roll_memories(state: WorldAgentState) -> void:
	while state.working_memory.size() > WORKING_LIMIT:
		state.short_memory.append(state.working_memory.pop_front())
	while state.short_memory.size() > SHORT_LIMIT:
		var expired: Array[Dictionary] = []
		for i in range(mini(8, state.short_memory.size())):
			expired.append(state.short_memory.pop_front())
		state.long_memory.append(_summarize_literal_observations(expired))
	while state.long_memory.size() > LONG_LIMIT:
		state.long_memory.pop_front()


func _summarize_literal_observations(records: Array[Dictionary]) -> Dictionary:
	# Compression is extractive: it groups observed strings and invents no new facts.
	var details: Array[String] = []
	var last_position := Vector3.ZERO
	var last_time := 0.0
	for record in records:
		var detail := String(record.get("detail", ""))
		if not details.has(detail):
			details.append(detail)
		last_position = record.get("position", last_position)
		last_time = maxf(last_time, float(record.get("observed_at", 0.0)))
	return {
		"kind": "literal_memory_summary",
		"details": details,
		"position": last_position,
		"observed_at": last_time,
		"source": "body_perception_or_action"
	}
