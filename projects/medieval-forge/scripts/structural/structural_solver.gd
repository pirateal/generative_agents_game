extends RefCounted
class_name StructuralSolver

# Grid-aligned vertical load solver with multiple supports.
# Each integer x/z grid tile represents 1 m² of bearing footprint.
# This remains a bounded gameplay model; lateral forces, eccentricity,
# friction, shear, bending, and arch thrust are not yet modelled.

static func evaluate(blocks: Array[Dictionary], gravity: float = 9.80665) -> Dictionary:
	if gravity <= 0.0:
		return {"error": "Gravity must be positive."}

	var by_id: Dictionary = {}
	var support_index: Dictionary = {}
	var loads: Dictionary = {}

	# Index every block's top face by its x/z footprint tiles.
	for block in blocks:
		var block_id: String = str(block.get("id", ""))
		if block_id.is_empty():
			return {"error": "Block id must not be empty."}
		if by_id.has(block_id):
			return {"error": "Duplicate block id: %s" % block_id}

		var cell: Vector3i = block.get("cell", Vector3i.ZERO)
		var dimensions: Vector3i = block.get("dimensions_cells", Vector3i.ONE)
		if cell.y < 0:
			return {"error": "Block y-cell must be >= 0: %s" % block_id}
		if dimensions.x <= 0 or dimensions.y <= 0 or dimensions.z <= 0:
			return {"error": "Block dimensions must be positive: %s" % block_id}
		if float(block.get("mass_kg", 0.0)) <= 0.0:
			return {"error": "Block mass must be positive: %s" % block_id}
		if float(block.get("compressive_strength_pa", 0.0)) <= 0.0:
			return {"error": "Block compressive strength must be positive: %s" % block_id}
		if float(block.get("bearing_area_m2", 0.0)) <= 0.0:
			return {"error": "Block bearing area must be positive: %s" % block_id}
		var joint: float = float(block.get("joint_efficiency", 0.0))
		if joint <= 0.0 or joint > 1.0:
			return {"error": "Joint efficiency must be in (0, 1]: %s" % block_id}

		by_id[block_id] = block
		loads[block_id] = float(block["mass_kg"]) * gravity
		var top_y: int = cell.y + dimensions.y
		for x in range(cell.x, cell.x + dimensions.x):
			for z in range(cell.z, cell.z + dimensions.z):
				var key := Vector3i(x, top_y, z)
				if support_index.has(key):
					return {
						"error": "Overlapping block footprints at support plane: %s and %s"
							% [str(support_index[key]), block_id]
					}
				support_index[key] = block_id

	# Determine each block's contacting supports and supported footprint area.
	var contacts: Dictionary = {}
	var contact_cells: Dictionary = {}
	var footprint_cells: Dictionary = {}

	for block in blocks:
		var block_id: String = str(block["id"])
		var cell: Vector3i = block["cell"]
		var dimensions: Vector3i = block.get("dimensions_cells", Vector3i.ONE)
		var footprint: int = dimensions.x * dimensions.z
		var found: Dictionary = {}

		if cell.y > 0:
			for x in range(cell.x, cell.x + dimensions.x):
				for z in range(cell.z, cell.z + dimensions.z):
					var support_key := Vector3i(x, cell.y, z)
					if support_index.has(support_key):
						var support_id: String = str(support_index[support_key])
						found[support_id] = int(found.get(support_id, 0)) + 1

		contacts[block_id] = found
		var covered: int = footprint if cell.y == 0 else 0
		if cell.y > 0:
			for count in found.values():
				covered += int(count)
		contact_cells[block_id] = covered
		footprint_cells[block_id] = footprint

	# Accumulate load from upper blocks to all direct supports, top-down.
	var top_down: Array = blocks.duplicate()
	top_down.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["cell"].y > b["cell"].y
	)

	for block in top_down:
		var block_id: String = str(block["id"])
		var found: Dictionary = contacts[block_id]
		var total_contacts: int = 0
		for count in found.values():
			total_contacts += int(count)
		if total_contacts <= 0:
			continue

		for support_variant in found.keys():
			var support_id: String = str(support_variant)
			var share: float = (
				float(loads[block_id])
				* float(found[support_id])
				/ float(total_contacts)
			)
			loads[support_id] = float(loads[support_id]) + share

	# Classify bottom-up so support stability is known before dependent blocks.
	var bottom_up: Array = blocks.duplicate()
	bottom_up.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["cell"].y < b["cell"].y
	)

	var stable_by_id: Dictionary = {}
	var results: Dictionary = {}
	for block in bottom_up:
		var block_id: String = str(block["id"])
		var cell: Vector3i = block["cell"]
		var dimensions: Vector3i = block.get("dimensions_cells", Vector3i.ONE)
		var found: Dictionary = contacts[block_id]
		var footprint: int = int(footprint_cells[block_id])
		var covered: int = int(contact_cells[block_id])

		var fully_supported := cell.y == 0 or covered == footprint
		var supports_stable := true
		for support_variant in found.keys():
			var support_id: String = str(support_variant)
			if not bool(stable_by_id.get(support_id, false)):
				supports_stable = false
				break
		var supported: bool = fully_supported and supports_stable

		var contact_area_m2 := float(covered)
		var effective_bearing_area: float = minf(
			float(block["bearing_area_m2"]), contact_area_m2
		)
		var capacity: float = (
			float(block["compressive_strength_pa"])
			* effective_bearing_area
			* float(block["joint_efficiency"])
		)
		var applied_load: float = float(loads[block_id])
		var is_stable: bool = supported and applied_load <= capacity
		stable_by_id[block_id] = is_stable

		var support_ids: Array[String] = []
		for support_variant in found.keys():
			support_ids.append(str(support_variant))
		support_ids.sort()

		results[block_id] = {
			"supported": supported,
			"support_count": support_ids.size(),
			"support_ids": support_ids,
			"contact_area_m2": contact_area_m2,
			"footprint_area_m2": float(footprint),
			"applied_load_n": applied_load,
			"capacity_n": capacity,
			"stable": is_stable
		}

	return {"blocks": results}
