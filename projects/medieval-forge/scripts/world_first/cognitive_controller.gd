extends RefCounted
class_name WorldCognitiveController


func decide(state_slice: Dictionary) -> Dictionary:
	# This is a small deterministic seed policy, not a language model.
	# It can read only the explicitly supplied Agent State slice.
	var body: Dictionary = state_slice.get("proprioception", {})
	var inventory: Dictionary = state_slice.get("inventory", {})
	var observations: Array = state_slice.get("local_environment_detail", [])
	var hunger := float(body.get("hunger", 0.0))
	var thirst := float(body.get("thirst", 0.0))
	var fatigue := float(body.get("fatigue", 0.0))

	var grain_mass := float(inventory.get("grain_kg", 0.0))
	var timber_mass := float(inventory.get("timber_kg", 0.0))
	if thirst >= 58.0:
		var water := _nearest_resource(observations, "water")
		if not water.is_empty():
			return _decision("drink", water.get("position", Vector3.ZERO), "water")
	if hunger >= 58.0:
		if grain_mass >= 0.25:
			return _decision("eat", body.get("position", Vector3.ZERO), "grain")
		var food := _nearest_resource(observations, "grain")
		if not food.is_empty():
			return _decision("gather", food.get("position", Vector3.ZERO), "grain")
	if fatigue >= 78.0:
		return _decision("rest", body.get("position", Vector3.ZERO), "")

	if timber_mass >= 16.0:
		return _decision("build", body.get("position", Vector3.ZERO), "timber")
	var timber := _nearest_resource(observations, "timber")
	if not timber.is_empty():
		return _decision("gather", timber.get("position", Vector3.ZERO), "timber")
	var stone := _nearest_resource(observations, "stone")
	if not stone.is_empty():
		return _decision("gather", stone.get("position", Vector3.ZERO), "stone")
	return _decision("explore", body.get("position", Vector3.ZERO) + Vector3(6.0, 0.0, 3.0), "")


func _nearest_resource(observations: Array, resource_type: String) -> Dictionary:
	var closest: Dictionary = {}
	var nearest_distance := INF
	for item in observations:
		if String(item.get("resource_type", "")) != resource_type:
			continue
		if float(item.get("available_kg", 0.0)) <= 0.0:
			continue
		var distance := float(item.get("distance", INF))
		if distance < nearest_distance:
			nearest_distance = distance
			closest = item
	return closest


func _decision(action: String, target: Vector3, material: String) -> Dictionary:
	return {
		"action": action,
		"target_position": target,
		"material": material
	}
