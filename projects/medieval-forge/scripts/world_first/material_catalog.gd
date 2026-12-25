extends RefCounted
class_name WorldMaterialCatalog

const PROFILES: Dictionary = {
	"soil": {
		"density_kg_m3": 1550.0,
		"colour": Color(0.35, 0.23, 0.14),
		"hardness": 0.18,
		"blocks_movement": true
	},
	"grass": {
		"density_kg_m3": 1250.0,
		"colour": Color(0.24, 0.34, 0.16),
		"hardness": 0.12,
		"blocks_movement": true
	},
	"stone": {
		"density_kg_m3": 2650.0,
		"colour": Color(0.48, 0.48, 0.45),
		"hardness": 0.82,
		"blocks_movement": true
	},
	"ore": {
		"density_kg_m3": 5100.0,
		"colour": Color(0.29, 0.34, 0.38),
		"hardness": 0.90,
		"blocks_movement": true
	},
	"timber": {
		"density_kg_m3": 560.0,
		"colour": Color(0.32, 0.19, 0.10),
		"hardness": 0.42,
		"blocks_movement": true
	},
	"grain": {
		"density_kg_m3": 720.0,
		"colour": Color(0.68, 0.56, 0.23),
		"hardness": 0.02,
		"blocks_movement": false
	},
	"water": {
		"density_kg_m3": 1000.0,
		"colour": Color(0.12, 0.31, 0.42),
		"hardness": 0.0,
		"blocks_movement": false
	}
}

const BLOCK_EDGE_METRES: float = 0.5
const BLOCK_VOLUME_M3: float = BLOCK_EDGE_METRES * BLOCK_EDGE_METRES * BLOCK_EDGE_METRES


static func profile(material: String) -> Dictionary:
	return PROFILES.get(material, {}).duplicate(true)


static func mass_for_block(material: String) -> float:
	var data: Dictionary = profile(material)
	if data.is_empty():
		return 0.0
	return float(data["density_kg_m3"]) * BLOCK_VOLUME_M3


static func is_valid_material(material: String) -> bool:
	return PROFILES.has(material)
