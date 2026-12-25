extends RefCounted
class_name StructuralSolver

# First-pass structural model:
# - one-metre grid cells;
# - each block transfers its vertical load to one block directly below;
# - y == 0 is supported by the ground;
# - joints reduce the effective compressive capacity.
# This is a gameplay model, not a general-purpose engineering solver.

static func evaluate(blocks: Array[Dictionary], gravity: float = 9.80665) -> Dictionary:
	var by_cell: Dictionary = {}
	var loads: Dictionary = {}

	for block in blocks:
		var cell: Vector3i = block["cell"]
		if by_cell.has(cell):
			return {"error": "Two blocks occupy the same grid cell: %s" % str(cell)}
		by_cell[cell] = block
		var block_id: String = str(block["id"])
		loads[block_id] = float(block["mass_kg"]) * gravity

	var top_down := blocks.duplicate()
	top_down.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["cell"].y > b["cell"].y
	)

	for block in top_down:
		var cell: Vector3i = block["cell"]
		var support_cell := Vector3i(cell.x, cell.y - 1, cell.z)
		if by_cell.has(support_cell):
			var support: Dictionary = by_cell[support_cell]
			var support_id: String = str(support["id"])
			var block_id: String = str(block["id"])
			loads[support_id] += loads[block_id]

	var bottom_up := blocks.duplicate()
	bottom_up.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["cell"].y < b["cell"].y
	)

	var stable_by_id: Dictionary = {}
	var results: Dictionary = {}
	for block in bottom_up:
		var block_id: String = str(block["id"])
		var cell: Vector3i = block["cell"]
		var supported := cell.y == 0
		if cell.y > 0:
			var support_cell := Vector3i(cell.x, cell.y - 1, cell.z)
			if by_cell.has(support_cell):
				var support: Dictionary = by_cell[support_cell]
				supported = bool(stable_by_id.get(str(support["id"]), false))

		var capacity := (
			float(block["compressive_strength_pa"])
			* float(block["bearing_area_m2"])
			* float(block["joint_efficiency"])
		)
		var applied_load: float = loads[block_id]
		var stable := supported and applied_load <= capacity
		stable_by_id[block_id] = stable
		results[block_id] = {
			"supported": supported,
			"applied_load_n": applied_load,
			"capacity_n": capacity,
			"stable": stable
		}

	return {"blocks": results}
