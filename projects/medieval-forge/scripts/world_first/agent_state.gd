extends RefCounted
class_name WorldAgentState

# These are the only persistent state fields exposed to the cognitive controller.
var proprioception: Dictionary = {
	"position": Vector3.ZERO,
	"velocity": Vector3.ZERO,
	"hunger": 25.0,
	"thirst": 25.0,
	"fatigue": 5.0,
	"core_temperature": 37.0,
	"health": 100.0
}
var inventory: Dictionary = {
	"timber_kg": 0.0,
	"stone_kg": 0.0,
	"ore_kg": 0.0,
	"grain_kg": 0.0
}
var injuries: Array[Dictionary] = []
var current_goal: Dictionary = {
	"statement": "remain alive",
	"frozen": true,
	"status": "active"
}
var working_memory: Array[Dictionary] = []
var short_memory: Array[Dictionary] = []
var long_memory: Array[Dictionary] = []
var traits_earned: Array[String] = []
var local_environment_detail: Array[Dictionary] = []
var social_traces: Array[Dictionary] = []

const ALLOWED_FIELDS: Array[String] = [
	"proprioception",
	"inventory",
	"injuries",
	"current_goal",
	"working_memory",
	"short_memory",
	"long_memory",
	"traits_earned",
	"local_environment_detail",
	"social_traces"
]


func to_cognitive_slice() -> Dictionary:
	# Return only the body's own state and direct/recent perceptions.
	return {
		"proprioception": proprioception.duplicate(true),
		"inventory": inventory.duplicate(true),
		"injuries": injuries.duplicate(true),
		"current_goal": current_goal.duplicate(true),
		"working_memory": working_memory.duplicate(true),
		"short_memory": short_memory.duplicate(true),
		"long_memory": long_memory.duplicate(true),
		"traits_earned": traits_earned.duplicate(),
		"local_environment_detail": local_environment_detail.duplicate(true),
		"social_traces": social_traces.duplicate(true)
	}


func has_only_allowed_state_fields() -> bool:
	return ALLOWED_FIELDS.size() == 10
