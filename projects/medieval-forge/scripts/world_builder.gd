extends RefCounted
class_name MedievalWorldBuilder

const WORLD_SIZE: float = 240.0
const VoxelTerrainRendererScript = preload("res://scripts/world/voxel_terrain_renderer.gd")


static func build(world_root: Node3D) -> void:
	_build_environment(world_root)
	_build_terrain(world_root)
	_build_castle(world_root)
	_build_landscape(world_root)


static func _build_environment(world_root: Node3D) -> void:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ssao_enabled = true
	environment.ssao_radius = 1.4
	environment.ssao_intensity = 1.15
	environment.glow_enabled = true
	environment.glow_intensity = 0.18
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.67, 0.73, 0.78)
	environment.fog_density = 0.0012
	environment.fog_sky_affect = 0.12

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.16, 0.29, 0.47)
	sky_material.sky_horizon_color = Color(0.68, 0.76, 0.82)
	sky_material.ground_bottom_color = Color(0.18, 0.23, 0.18)
	sky_material.ground_horizon_color = Color(0.53, 0.59, 0.49)
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	world_environment.environment = environment
	world_root.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-43.0, -34.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.76)
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	sun.shadow_bias = 0.035
	world_root.add_child(sun)


static func _build_terrain(world_root: Node3D) -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"

	var ground_mesh := MeshInstance3D.new()
	ground_mesh.name = "ProceduralGrassTerrain"
	var plane := PlaneMesh.new()
	plane.size = Vector2(WORLD_SIZE, WORLD_SIZE)
	ground_mesh.mesh = plane

	var grass_shader := Shader.new()
	grass_shader.code = """
shader_type spatial;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 5; i++) {
		value += noise2d(p) * amplitude;
		p *= 2.03;
		amplitude *= 0.5;
	}
	return value;
}

void fragment() {
	vec2 world_uv = UV * 240.0;
	float broad = fbm(world_uv * 0.045);
	float detail = fbm(world_uv * 0.24);
	float fleck = noise2d(world_uv * 1.7);
	vec3 dark_grass = vec3(0.105, 0.17, 0.085);
	vec3 light_grass = vec3(0.26, 0.32, 0.16);
	vec3 colour = mix(dark_grass, light_grass, smoothstep(0.20, 0.78, broad));
	colour *= mix(0.82, 1.12, detail);
	colour += vec3(0.035, 0.045, 0.018) * fleck;
	ALBEDO = colour;
	ROUGHNESS = 0.98;
}
"""
	var terrain_material := ShaderMaterial.new()
	terrain_material.shader = grass_shader
	ground_mesh.material_override = terrain_material
	ground.add_child(ground_mesh)

	var collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(WORLD_SIZE, 0.5, WORLD_SIZE)
	collision.shape = ground_shape
	collision.position.y = -0.25
	ground.add_child(collision)
	world_root.add_child(ground)

	# Voxel chunks are the editable surface; the original plane remains a safe
	# fallback beyond the generated demo region and beneath the terrain volume.
	var voxel_terrain := VoxelTerrainRendererScript.new()
	voxel_terrain.name = "EditableVoxelLandscape"
	world_root.add_child(voxel_terrain)
	voxel_terrain.generate_demo_landscape(64)

	var courtyard := MeshInstance3D.new()
	courtyard.name = "CastleCourtyard"
	var courtyard_mesh := PlaneMesh.new()
	courtyard_mesh.size = Vector2(34.0, 34.0)
	courtyard.mesh = courtyard_mesh
	courtyard.position = Vector3(0.0, 0.018, 0.0)
	var gravel := _make_material(Color(0.40, 0.37, 0.30), 0.96)
	courtyard.material_override = gravel
	world_root.add_child(courtyard)

	var road := MeshInstance3D.new()
	road.name = "CastleApproachRoad"
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(5.5, 34.0)
	road.mesh = road_mesh
	road.position = Vector3(0.0, 0.026, 35.0)
	road.material_override = _make_material(Color(0.37, 0.31, 0.23), 0.98)
	world_root.add_child(road)


static func _build_castle(world_root: Node3D) -> void:
	var castle := Node3D.new()
	castle.name = "CastleSettlement"
	world_root.add_child(castle)

	var stone := _make_material(Color(0.57, 0.55, 0.49), 0.91)
	var light_stone := _make_material(Color(0.70, 0.67, 0.58), 0.88)
	var dark_stone := _make_material(Color(0.34, 0.35, 0.33), 0.95)
	var roof := _make_material(Color(0.20, 0.25, 0.28), 0.79)
	var timber := _make_material(Color(0.19, 0.105, 0.055), 0.88)
	var iron := _make_material(Color(0.12, 0.14, 0.15), 0.58)
	var banner_red := _make_material(Color(0.48, 0.075, 0.055), 0.86)

	# Four curtain walls, with a deliberately open gate in the southern wall.
	_add_box_body(castle, "West Curtain Wall", Vector3(-20.0, 4.0, 0.0), Vector3(2.0, 8.0, 40.0), stone)
	_add_box_body(castle, "East Curtain Wall", Vector3(20.0, 4.0, 0.0), Vector3(2.0, 8.0, 40.0), stone)
	_add_box_body(castle, "North Curtain Wall", Vector3(0.0, 4.0, -20.0), Vector3(40.0, 8.0, 2.0), stone)
	_add_box_body(castle, "South Curtain Wall West", Vector3(-11.0, 4.0, 20.0), Vector3(18.0, 8.0, 2.0), stone)
	_add_box_body(castle, "South Curtain Wall East", Vector3(11.0, 4.0, 20.0), Vector3(18.0, 8.0, 2.0), stone)

	# Corner towers and the two heavier gatehouse towers.
	for point in [
		Vector2(-20.0, -20.0), Vector2(20.0, -20.0),
		Vector2(-20.0, 20.0), Vector2(20.0, 20.0)
	]:
		_add_tower(castle, "Corner Tower", point, 14.0, 3.0, stone, roof, light_stone)
	_add_tower(castle, "Gatehouse West Tower", Vector2(-5.0, 20.0), 12.0, 2.8, stone, roof, light_stone)
	_add_tower(castle, "Gatehouse East Tower", Vector2(5.0, 20.0), 12.0, 2.8, stone, roof, light_stone)

	_add_box_body(castle, "Gatehouse Upper Bridge", Vector3(0.0, 9.0, 20.0), Vector3(7.2, 2.0, 2.5), light_stone)
	_add_box_visual(castle, "Portcullis Header", Vector3(0.0, 7.7, 18.9), Vector3(5.0, 0.45, 0.6), timber)
	for x in range(-2, 3):
		_add_box_visual(castle, "Portcullis Iron Bar", Vector3(float(x), 4.0, 18.9), Vector3(0.12, 7.0, 0.14), iron)

	# Crenellations give the walls a readable medieval silhouette.
	for x in range(-17, 18, 3):
		_add_box_visual(castle, "North Wall Merlon", Vector3(float(x), 8.75, -20.0), Vector3(1.1, 1.5, 1.25), light_stone)
		_add_box_visual(castle, "South Wall Merlon", Vector3(float(x), 8.75, 20.0), Vector3(1.1, 1.5, 1.25), light_stone)
	for z in range(-17, 18, 3):
		_add_box_visual(castle, "West Wall Merlon", Vector3(-20.0, 8.75, float(z)), Vector3(1.25, 1.5, 1.1), light_stone)
		_add_box_visual(castle, "East Wall Merlon", Vector3(20.0, 8.75, float(z)), Vector3(1.25, 1.5, 1.1), light_stone)

	# The keep is built as separate walls so its entrance remains open.
	_add_box_body(castle, "Keep West Wall", Vector3(-6.0, 6.0, -4.0), Vector3(2.0, 12.0, 12.0), light_stone)
	_add_box_body(castle, "Keep East Wall", Vector3(6.0, 6.0, -4.0), Vector3(2.0, 12.0, 12.0), light_stone)
	_add_box_body(castle, "Keep North Wall", Vector3(0.0, 6.0, -10.0), Vector3(14.0, 12.0, 2.0), light_stone)
	_add_box_body(castle, "Keep South Wall West", Vector3(-4.5, 6.0, 2.0), Vector3(5.0, 12.0, 2.0), light_stone)
	_add_box_body(castle, "Keep South Wall East", Vector3(4.5, 6.0, 2.0), Vector3(5.0, 12.0, 2.0), light_stone)
	_add_box_visual(castle, "Keep Main Door", Vector3(0.0, 2.7, 3.08), Vector3(3.7, 5.4, 0.28), timber)
	_add_box_visual(castle, "Keep Door Lintel", Vector3(0.0, 5.65, 2.9), Vector3(4.4, 0.7, 0.55), dark_stone)

	for x in [-3.6, 3.6]:
		for y in [7.6, 10.0]:
			_add_box_visual(castle, "Keep Arrow Window", Vector3(x, y, 3.04), Vector3(0.42, 1.55, 0.18), iron)
	for z in [-7.5, -1.0]:
		for x in [-7.04, 7.04]:
			_add_box_visual(castle, "Keep Side Window", Vector3(x, 8.5, z), Vector3(0.18, 1.5, 0.55), iron)

	_add_box_visual(castle, "Keep Parapet", Vector3(0.0, 12.25, -4.0), Vector3(14.5, 0.6, 14.5), dark_stone)
	for x in range(-6, 7, 2):
		_add_box_visual(castle, "Keep Battlement", Vector3(float(x), 13.0, -11.0), Vector3(0.9, 1.2, 0.9), light_stone)
		_add_box_visual(castle, "Keep Battlement", Vector3(float(x), 13.0, 3.0), Vector3(0.9, 1.2, 0.9), light_stone)
	for z in range(-10, 3, 2):
		_add_box_visual(castle, "Keep Battlement", Vector3(-7.0, 13.0, float(z)), Vector3(0.9, 1.2, 0.9), light_stone)
		_add_box_visual(castle, "Keep Battlement", Vector3(7.0, 13.0, float(z)), Vector3(0.9, 1.2, 0.9), light_stone)
	_add_pyramid_roof(castle, "Keep Slate Roof", Vector3(0.0, 15.2, -4.0), 8.0, 16.0, roof)

	# Small roofed corner turrets make the keep stand out above the curtain wall.
	for point in [Vector2(-6.0, -10.0), Vector2(6.0, -10.0), Vector2(-6.0, 2.0), Vector2(6.0, 2.0)]:
		_add_tower(castle, "Keep Turret", point, 15.0, 1.4, light_stone, roof, light_stone)

	# Yard details: well, storehouse, workshop, and lanterns.
	_add_cylinder_visual(castle, "Courtyard Well", Vector3(-10.0, 0.65, -5.0), 1.5, 1.3, dark_stone)
	_add_cylinder_visual(castle, "Well Water", Vector3(-10.0, 1.32, -5.0), 1.0, 0.08, _make_material(Color(0.12, 0.23, 0.29), 0.24))
	_add_box_body(castle, "Storehouse", Vector3(10.0, 2.2, -8.0), Vector3(7.0, 4.4, 8.0), timber)
	_add_pyramid_roof(castle, "Storehouse Roof", Vector3(10.0, 5.1, -8.0), 3.0, 9.0, roof)
	_add_box_body(castle, "Workshop", Vector3(10.0, 2.0, 6.0), Vector3(7.0, 4.0, 7.0), timber)
	_add_pyramid_roof(castle, "Workshop Roof", Vector3(10.0, 4.9, 6.0), 2.7, 9.0, roof)

	_add_flag(castle, "Gatehouse Banner", Vector3(0.0, 11.8, 20.0), banner_red, light_stone)
	_add_flag(castle, "Keep Banner", Vector3(0.0, 19.4, -4.0), banner_red, light_stone)


static func _build_landscape(world_root: Node3D) -> void:
	var tree_positions := [
		Vector3(-42, 0, -34), Vector3(-50, 0, -10), Vector3(-44, 0, 22),
		Vector3(-34, 0, 45), Vector3(-22, 0, 53), Vector3(24, 0, 52),
		Vector3(38, 0, 40), Vector3(48, 0, 18), Vector3(45, 0, -12),
		Vector3(35, 0, -42), Vector3(15, 0, -52), Vector3(-18, 0, -50),
		Vector3(-55, 0, 38), Vector3(58, 0, 30), Vector3(58, 0, -30)
	]
	for i in range(tree_positions.size()):
		_add_tree(world_root, "Oak %02d" % i, tree_positions[i], 0.85 + float(i % 4) * 0.12)

	var hill_material := _make_material(Color(0.17, 0.24, 0.17), 1.0)
	for i in range(12):
		var angle := TAU * float(i) / 12.0
		var hill := MeshInstance3D.new()
		hill.name = "Distant Hill %02d" % i
		var hill_mesh := SphereMesh.new()
		hill_mesh.radius = 15.0 + float(i % 3) * 3.0
		hill_mesh.height = hill_mesh.radius * 2.0
		hill.mesh = hill_mesh
		hill.position = Vector3(cos(angle) * 100.0, -5.0, sin(angle) * 100.0)
		hill.scale = Vector3(1.6, 0.72, 1.2)
		hill.material_override = hill_material
		world_root.add_child(hill)

	var rock_material := _make_material(Color(0.36, 0.37, 0.33), 0.98)
	for i in range(14):
		var rock := MeshInstance3D.new()
		rock.name = "Field Boulder %02d" % i
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 1.0
		rock_mesh.height = 2.0
		rock.mesh = rock_mesh
		var x := float((i * 17) % 83) - 41.0
		var z := float((i * 29) % 97) - 48.0
		if absf(x) < 25.0 and z > 14.0:
			x += 32.0
		rock.position = Vector3(x, 0.55, z)
		rock.scale = Vector3(1.2 + float(i % 3) * 0.4, 0.65, 0.9 + float(i % 2) * 0.3)
		rock.material_override = rock_material
		world_root.add_child(rock)


static func _add_tower(
	parent: Node3D,
	tower_name: String,
	point: Vector2,
	height: float,
	radius: float,
	stone_material: Material,
	roof_material: Material,
	trim_material: Material
) -> void:
	var body := StaticBody3D.new()
	body.name = tower_name
	body.position = Vector3(point.x, height * 0.5, point.y)
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius * 0.86
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 20
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = cylinder
	mesh_instance.material_override = stone_material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var cylinder_shape := CylinderShape3D.new()
	cylinder_shape.radius = radius
	cylinder_shape.height = height
	collision.shape = cylinder_shape
	body.add_child(collision)
	parent.add_child(body)

	_add_cylinder_visual(parent, "%s Crown" % tower_name, Vector3(point.x, height - 0.25, point.y), radius * 1.03, 0.5, trim_material)
	var roof_mesh := CylinderMesh.new()
	roof_mesh.top_radius = 0.05
	roof_mesh.bottom_radius = radius * 1.18
	roof_mesh.height = radius * 1.65
	roof_mesh.radial_segments = 12
	var roof_instance := MeshInstance3D.new()
	roof_instance.name = "%s Roof" % tower_name
	roof_instance.mesh = roof_mesh
	roof_instance.material_override = roof_material
	roof_instance.position = Vector3(point.x, height + radius * 0.78, point.y)
	parent.add_child(roof_instance)


static func _add_tree(parent: Node3D, tree_name: String, position: Vector3, scale_factor: float) -> void:
	var tree := Node3D.new()
	tree.name = tree_name
	tree.position = position
	tree.scale = Vector3.ONE * scale_factor
	parent.add_child(tree)

	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.28
	trunk_mesh.bottom_radius = 0.42
	trunk_mesh.height = 4.2
	trunk.mesh = trunk_mesh
	trunk.position.y = 2.1
	trunk.material_override = _make_material(Color(0.25, 0.15, 0.08), 1.0)
	tree.add_child(trunk)

	var leaves := MeshInstance3D.new()
	var leaves_mesh := SphereMesh.new()
	leaves_mesh.radius = 2.4
	leaves_mesh.height = 4.6
	leaves.mesh = leaves_mesh
	leaves.position.y = 5.0
	leaves.material_override = _make_material(Color(0.14, 0.27, 0.13), 1.0)
	tree.add_child(leaves)

	var upper_leaves := MeshInstance3D.new()
	var upper_mesh := SphereMesh.new()
	upper_mesh.radius = 1.65
	upper_mesh.height = 3.2
	upper_leaves.mesh = upper_mesh
	upper_leaves.position = Vector3(0.55, 6.1, 0.15)
	upper_leaves.material_override = leaves.material_override
	tree.add_child(upper_leaves)


static func _add_flag(parent: Node3D, flag_name: String, position: Vector3, cloth: Material, pole: Material) -> void:
	_add_cylinder_visual(parent, "%s Pole" % flag_name, position + Vector3(0.0, 2.0, 0.0), 0.07, 4.0, pole)
	_add_box_visual(parent, "%s Cloth" % flag_name, position + Vector3(0.75, 2.8, 0.0), Vector3(1.5, 2.0, 0.08), cloth)


static func _add_pyramid_roof(parent: Node3D, roof_name: String, position: Vector3, height: float, width: float, material: Material) -> void:
	var roof_mesh := CylinderMesh.new()
	roof_mesh.top_radius = 0.05
	roof_mesh.bottom_radius = width * 0.72
	roof_mesh.height = height
	roof_mesh.radial_segments = 4
	var roof_instance := MeshInstance3D.new()
	roof_instance.name = roof_name
	roof_instance.mesh = roof_mesh
	roof_instance.position = position
	roof_instance.rotation.y = PI * 0.25
	roof_instance.material_override = material
	parent.add_child(roof_instance)


static func _add_cylinder_visual(parent: Node3D, node_name: String, position: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	parent.add_child(instance)


static func _add_box_visual(parent: Node3D, node_name: String, position: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	parent.add_child(instance)


static func _add_box_body(parent: Node3D, node_name: String, position: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	body.add_child(instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


static func _make_material(colour: Color, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness_value
	return material
