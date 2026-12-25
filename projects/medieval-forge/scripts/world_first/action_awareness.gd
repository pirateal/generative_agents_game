extends RefCounted
class_name WorldActionAwareness

const MemoryScript = preload("res://scripts/world_first/memory_system.gd")


func reconcile(
	state: WorldAgentState,
	expected: Dictionary,
	observed: Dictionary,
	now_seconds: float
) -> bool:
	var expected_success := bool(expected.get("should_succeed", true))
	var observed_success := bool(observed.get("succeeded", false))
	var expected_amount := float(expected.get("amount", 0.0))
	var observed_amount := float(observed.get("amount", 0.0))
	var mismatch := expected_success != observed_success
	mismatch = mismatch or not is_equal_approx(expected_amount, observed_amount)
	if not mismatch:
		return true

	var memory = MemoryScript.new()
	memory.record_observation(state, {
		"performed": true,
		"kind": "action_mismatch",
		"detail": "%s expected %s %.2f, observed %s %.2f" % [
			String(expected.get("action", "action")),
			"success" if expected_success else "failure",
			expected_amount,
			"success" if observed_success else "failure",
			observed_amount
		],
		"position": state.proprioception.get("position", Vector3.ZERO),
		"observed_at": now_seconds
	})
	return false
