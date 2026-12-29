extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const MENU_SCRIPT = preload("res://scripts/menu.gd")
const XR_SETUP_SCRIPT = preload("res://scripts/xr_setup.gd")

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 73421
	var xr_setup := Node.new()
	xr_setup.name = "XRSetup"
	xr_setup.set_script(XR_SETUP_SCRIPT)
	add_child(xr_setup)

	_build_world()
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	add_child(player)
	player.position = Vector3(0, 0, 7)

	var menu := CanvasLayer.new()
	menu.name = "IStupidMenu"
	menu.set_script(MENU_SCRIPT)
	add_child(menu)


func _build_world() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.10, 0.25, 0.42)
	sky_material.sky_horizon_color = Color(0.55, 0.72, 0.78)
	sky_material.ground_bottom_color = Color(0.10, 0.16, 0.12)
	sky_material.ground_horizon_color = Color(0.35, 0.48, 0.35)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.67, 0.72)
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.48, 0.63, 0.58)
	environment.fog_density = 0.006
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	_add_box_body("Meadow", Vector3(0, -0.5, 0), Vector3(90, 1, 90), Color(0.20, 0.38, 0.20))

	# A broad, walkable central clearing surrounded by a varied forest.
	for i in range(22):
		var angle := TAU * float(i) / 22.0
		var radius := rng.randf_range(14.0, 25.0)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		_create_tree(Vector3(x, 0, z), rng.randf_range(0.82, 1.3), i)

	# Large climbing stumps and fallen logs create a readable movement route.
	_create_stump(Vector3(-5.5, 0, -2.0), 1.35, 2.4)
	_create_stump(Vector3(5.0, 0, -6.0), 1.05, 1.8)
	_create_log(Vector3(-8.0, 0.8, 5.0), Vector3(3.8, 0.65, 0.8), -0.22)
	_create_log(Vector3(7.5, 1.0, 3.0), Vector3(4.5, 0.8, 0.9), 0.55)

	# Low boulders and stepping stones around the clearing.
	for i in range(18):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(7.5, 13.0)
		var size := rng.randf_range(0.55, 1.25)
		_create_rock(Vector3(cos(angle) * radius, size * 0.38, sin(angle) * radius), size)

	# A few colored mushrooms are visual landmarks, not gameplay obstacles.
	for i in range(10):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(10.0, 19.0)
		_create_mushroom(Vector3(cos(angle) * radius, 0, sin(angle) * radius), rng.randf_range(0.65, 1.1))


func _material(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _add_box_body(node_name: String, at: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(color)
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	return body


func _create_tree(at: Vector3, scale_factor: float, index: int) -> void:
	var tree := StaticBody3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * scale_factor
	add_child(tree)

	var trunk_mesh := MeshInstance3D.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.34
	trunk.bottom_radius = 0.58
	trunk.height = 4.2
	trunk_mesh.mesh = trunk
	trunk_mesh.position.y = 2.1
	trunk_mesh.material_override = _material(Color(0.28, 0.16, 0.09))
	tree.add_child(trunk_mesh)

	var trunk_collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.height = 4.2
	trunk_shape.radius = 0.58
	trunk_collision.shape = trunk_shape
	trunk_collision.position.y = 2.1
	tree.add_child(trunk_collision)

	var leaf_colors := [Color(0.10, 0.31, 0.15), Color(0.13, 0.38, 0.18), Color(0.18, 0.42, 0.20), Color(0.09, 0.27, 0.17)]
	var leaf_material := _material(leaf_colors[index % leaf_colors.size()])
	for j in range(3):
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = rng.randf_range(1.35, 1.85)
		sphere.height = sphere.radius * 2.0
		crown.mesh = sphere
		crown.position = Vector3(rng.randf_range(-0.65, 0.65), 4.0 + j * 0.65, rng.randf_range(-0.6, 0.6))
		crown.material_override = leaf_material
		tree.add_child(crown)


func _create_stump(at: Vector3, radius: float, height: float) -> void:
	var stump := _add_box_body("ClimbingStump", at + Vector3(0, height * 0.5, 0), Vector3(radius * 1.6, height, radius * 1.6), Color(0.34, 0.22, 0.12))
	var top := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = radius
	disk.bottom_radius = radius
	disk.height = 0.18
	top.mesh = disk
	top.position.y = height * 0.5 + 0.08
	top.material_override = _material(Color(0.48, 0.34, 0.20))
	stump.add_child(top)


func _create_log(at: Vector3, dimensions: Vector3, yaw: float) -> void:
	var log := StaticBody3D.new()
	log.position = at
	log.rotation.y = yaw
	add_child(log)
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = dimensions.y * 0.5
	mesh.bottom_radius = dimensions.y * 0.5
	mesh.height = dimensions.x
	mesh_instance.mesh = mesh
	mesh_instance.rotation.z = PI * 0.5
	mesh_instance.material_override = _material(Color(0.30, 0.18, 0.10))
	log.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(dimensions.x, dimensions.y, dimensions.z)
	collision.shape = shape
	log.add_child(collision)


func _create_rock(at: Vector3, size: float) -> void:
	var rock := StaticBody3D.new()
	rock.position = at
	rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0, TAU), rng.randf_range(-0.2, 0.2))
	add_child(rock)
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 1.35
	mesh_instance.mesh = mesh
	mesh_instance.scale = Vector3(1.2, 0.8, 1.0)
	mesh_instance.material_override = _material(Color(0.31, 0.36, 0.34))
	rock.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = size * 0.9
	collision.shape = shape
	collision.scale = Vector3(1.2, 0.8, 1.0)
	rock.add_child(collision)


func _create_mushroom(at: Vector3, size: float) -> void:
	var mushroom := Node3D.new()
	mushroom.position = at
	add_child(mushroom)
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.10 * size
	stem_mesh.bottom_radius = 0.15 * size
	stem_mesh.height = 0.55 * size
	stem.mesh = stem_mesh
	stem.position.y = 0.27 * size
	stem.material_override = _material(Color(0.88, 0.83, 0.66))
	mushroom.add_child(stem)
	var cap := MeshInstance3D.new()
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.38 * size
	cap_mesh.height = 0.32 * size
	cap.mesh = cap_mesh
	cap.scale.y = 0.65
	cap.position.y = 0.55 * size
	cap.material_override = _material(Color(0.78, 0.22, 0.16))
	mushroom.add_child(cap)
