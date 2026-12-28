extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const MENU_SCRIPT = preload("res://scripts/menu.gd")
const XR_SETUP_SCRIPT = preload("res://scripts/xr_setup.gd")

func _ready() -> void:
	var xr_setup := Node.new()
	xr_setup.name = "XRSetup"
	xr_setup.set_script(XR_SETUP_SCRIPT)
	add_child(xr_setup)

	_build_world()
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	add_child(player)
	player.position = Vector3(0, 0, 4)

	var menu := CanvasLayer.new()
	menu.name = "IStupidMenu"
	menu.set_script(MENU_SCRIPT)
	add_child(menu)

func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.68, 0.8)
	env.ambient_light_energy = 0.8
	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.2
	add_child(sun)

	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)
	var ground_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(80, 1, 80)
	ground_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.19, 0.38, 0.22)
	ground_mesh.material_override = ground_material
	ground.add_child(ground_mesh)
	ground.position.y = -0.5
	var ground_collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = plane.size
	ground_collision.shape = box
	ground.add_child(ground_collision)

	for i in range(12):
		var angle := TAU * float(i) / 12.0
		var tree := StaticBody3D.new()
		tree.position = Vector3(cos(angle) * 9.0, 1.5, sin(angle) * 9.0)
		add_child(tree)
		var trunk := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.45
		cylinder.bottom_radius = 0.65
		cylinder.height = 3.0
		trunk.mesh = cylinder
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.31, 0.18, 0.1)
		trunk.material_override = bark
		tree.add_child(trunk)
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.height = 3.0
		shape.radius = 0.65
		collision.shape = shape
		tree.add_child(collision)

		var canopy := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 2.0
		sphere.height = 4.0
		canopy.mesh = sphere
		var leaves := StandardMaterial3D.new()
		leaves.albedo_color = Color(0.12, 0.34, 0.16)
		canopy.material_override = leaves
		canopy.position.y = 2.5
		tree.add_child(canopy)
