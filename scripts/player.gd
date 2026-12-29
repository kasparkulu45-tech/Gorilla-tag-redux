extends CharacterBody3D

## Desktop fallback speeds. Quest movement is driven by tracked hand pushes.
@export var walk_speed: float = 6.0
@export var sprint_speed: float = 9.0
@export var jump_velocity: float = 6.5
@export var mouse_sensitivity: float = 0.0025

## Arm-swing tuning. These values are intentionally conservative until tested on Quest.
@export_range(0.10, 0.35, 0.01) var hand_contact_radius: float = 0.20
@export_range(0.0, 0.25, 0.01) var hand_contact_drop: float = 0.11
@export_range(0.0, 0.20, 0.01) var hand_contact_forward: float = 0.05
@export_range(0.1, 2.0, 0.05) var arm_push_strength: float = 1.0
@export_range(1.0, 14.0, 0.5) var max_arm_push_speed: float = 9.0
@export_range(1.0, 16.0, 0.5) var max_xr_speed: float = 10.0
@export_range(1.0, 30.0, 0.5) var xr_ground_friction: float = 13.0
@export_range(0.1, 12.0, 0.5) var xr_air_friction: float = 1.5

var speed_multiplier: float = 1.0
var jump_multiplier: float = 1.0
var ghost_mode: bool = false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera: Camera3D
var body_mesh: MeshInstance3D
var xr_origin: XROrigin3D
var left_hand: XRController3D
var right_hand: XRController3D
var right_aim: XRController3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var xr_torso: MeshInstance3D
var xr_mode := false

var _hand_shape: SphereShape3D
var _left_previous_local := Vector3.ZERO
var _right_previous_local := Vector3.ZERO
var _left_was_tracked := false
var _right_was_tracked := false

func _ready() -> void:
	_hand_shape = SphereShape3D.new()
	_hand_shape.radius = hand_contact_radius
	_make_player()

func _make_player() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)

	body_mesh = MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	body_mesh.mesh = mesh
	body_mesh.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.25, 0.12)
	body_mesh.material_override = material
	add_child(body_mesh)

	_setup_xr_rig()

func _setup_xr_rig() -> void:
	xr_origin = XROrigin3D.new()
	xr_origin.name = "XROrigin3D"
	add_child(xr_origin)

	var xr_camera := XRCamera3D.new()
	xr_camera.name = "XRCamera3D"
	xr_camera.position = Vector3.ZERO
	xr_camera.near = 0.05
	xr_origin.add_child(xr_camera)
	xr_camera.current = true
	camera = xr_camera

	left_hand = _make_controller("LeftHand", "left_hand")
	right_hand = _make_controller("RightHand", "right_hand")
	xr_origin.add_child(left_hand)
	xr_origin.add_child(right_hand)

	# A separate aim pose keeps the visual hand at the grip pose while the
	# right controller supplies an accurate ray for the wrist-menu pointer.
	right_aim = XRController3D.new()
	right_aim.name = "RightAim"
	right_aim.tracker = &"right_hand"
	right_aim.pose = &"aim_pose"
	right_aim.show_when_tracked = false
	xr_origin.add_child(right_aim)

	left_arm = _make_arm_visual()
	right_arm = _make_arm_visual()
	xr_origin.add_child(left_arm)
	xr_origin.add_child(right_arm)
	xr_torso = _make_torso_visual()
	xr_origin.add_child(xr_torso)

	var openxr := XRServer.find_interface("OpenXR")
	if openxr != null and openxr.is_initialized():
		xr_mode = true
		body_mesh.visible = false
		xr_torso.visible = true
		print("XR rig active: arm-push locomotion and first-person arms enabled.")
	else:
		xr_mode = false
		xr_origin.visible = false
		var desktop_camera := Camera3D.new()
		desktop_camera.position = Vector3(0, 1.55, 0)
		desktop_camera.current = true
		add_child(desktop_camera)
		camera = desktop_camera
		print("Desktop player rig ready. OpenXR headset not active.")

func _make_arm_visual() -> MeshInstance3D:
	var arm := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.13
	capsule.height = 1.0
	arm.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.48, 0.22, 0.12)
	material.roughness = 0.88
	arm.material_override = material
	arm.visible = false
	return arm

func _make_torso_visual() -> MeshInstance3D:
	var torso := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.29
	capsule.height = 0.82
	torso.mesh = capsule
	torso.position = Vector3(0.0, 0.98, 0.08)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.48, 0.22, 0.12)
	material.roughness = 0.88
	torso.material_override = material
	torso.visible = false
	return torso

func _make_controller(node_name: String, tracker_name: StringName) -> XRController3D:
	var controller := XRController3D.new()
	controller.name = node_name
	controller.tracker = tracker_name
	controller.pose = &"grip_pose"
	controller.show_when_tracked = true
	var hand_mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	hand_mesh.mesh = sphere
	# Move the visible palm slightly below and in front of the controller grip
	# origin so the hand graphic reaches the floor instead of hovering at the wrist.
	hand_mesh.position = Vector3(0.0, -0.07, -0.04)
	var hand_material := StandardMaterial3D.new()
	hand_material.albedo_color = Color(0.85, 0.55, 0.32)
	hand_mesh.material_override = hand_material
	controller.add_child(hand_mesh)
	return controller

func _unhandled_input(event: InputEvent) -> void:
	if xr_mode:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if xr_mode:
		_physics_process_xr(delta)
	else:
		_physics_process_desktop(delta)
	move_and_slide()

func _physics_process_desktop(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity * jump_multiplier

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var current_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	current_speed *= speed_multiplier

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, current_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, current_speed * 5.0 * delta)

func _physics_process_xr(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var hand_push := Vector3.ZERO
	hand_push += _get_hand_push(left_hand, delta, true)
	hand_push += _get_hand_push(right_hand, delta, false)
	velocity += hand_push
	_update_xr_arm_visuals()

	var friction := xr_ground_friction if is_on_floor() else xr_air_friction
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	velocity.z = move_toward(velocity.z, 0.0, friction * delta)

	var horizontal := Vector2(velocity.x, velocity.z)
	if horizontal.length() > max_xr_speed:
		horizontal = horizontal.normalized() * max_xr_speed
		velocity.x = horizontal.x
		velocity.z = horizontal.y
	velocity.y = clampf(velocity.y, -18.0, 8.0)

func _get_hand_push(hand: XRController3D, delta: float, is_left: bool) -> Vector3:
	if hand == null or not hand.get_is_active():
		if is_left:
			_left_was_tracked = false
		else:
			_right_was_tracked = false
		return Vector3.ZERO

	# Use controller-local tracking motion so movement of the player root does not
	# feed back into the measured hand velocity.
	var current_local := hand.position
	var previous_local := _left_previous_local if is_left else _right_previous_local
	var was_tracked := _left_was_tracked if is_left else _right_was_tracked

	if is_left:
		_left_previous_local = current_local
		_left_was_tracked = true
	else:
		_right_previous_local = current_local
		_right_was_tracked = true

	if not was_tracked:
		return Vector3.ZERO

	var hand_delta_local := current_local - previous_local
	if hand_delta_local.length_squared() < 0.000004:
		return Vector3.ZERO

	if not _hand_touches_world(hand):
		return Vector3.ZERO

	var hand_delta_world := xr_origin.global_transform.basis * hand_delta_local
	var push_velocity := -hand_delta_world * (arm_push_strength / maxf(delta, 0.0001))
	if push_velocity.length() > max_arm_push_speed:
		push_velocity = push_velocity.normalized() * max_arm_push_speed
	return push_velocity

func _update_xr_arm_visuals() -> void:
	if not xr_mode or camera == null:
		return
	_update_one_arm(left_arm, left_hand, Vector3(-0.24, -0.24, 0.08))
	_update_one_arm(right_arm, right_hand, Vector3(0.24, -0.24, 0.08))

func _update_one_arm(arm: MeshInstance3D, hand: XRController3D, shoulder_offset: Vector3) -> void:
	if arm == null or hand == null or not hand.get_is_active():
		if arm != null:
			arm.visible = false
		return

	var shoulder := camera.global_position + camera.global_transform.basis * shoulder_offset
	var hand_position := get_hand_contact_position(hand)
	var arm_vector := hand_position - shoulder
	var arm_length := arm_vector.length()
	if arm_length < 0.05:
		arm.visible = false
		return

	var y_axis := arm_vector / arm_length
	var reference_axis := Vector3.FORWARD
	if absf(y_axis.dot(reference_axis)) > 0.95:
		reference_axis = Vector3.RIGHT
	var x_axis := y_axis.cross(reference_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()

	arm.global_transform = Transform3D(Basis(x_axis, y_axis, z_axis), (shoulder + hand_position) * 0.5)
	arm.scale = Vector3(1.0, arm_length, 1.0)
	arm.visible = true

func get_hand_contact_position(hand: XRController3D) -> Vector3:
	if hand == null:
		return Vector3.ZERO
	# The grip pose is near the controller handle, not the palm. Extend the
	# contact point down and slightly forward so the visible hand can plant
	# against the floor and nearby surfaces.
	var forward := -hand.global_transform.basis.z
	return hand.global_position + Vector3.DOWN * hand_contact_drop + forward * hand_contact_forward


func _hand_touches_world(hand: XRController3D) -> bool:
	if hand == null:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _hand_shape
	query.transform = Transform3D(Basis.IDENTITY, get_hand_contact_position(hand))
	# Query every world collision layer. The player body is explicitly excluded.
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query, 8).is_empty()

func set_ghost(enabled: bool) -> void:
	ghost_mode = enabled
	if body_mesh:
		var mat := body_mesh.material_override as StandardMaterial3D
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if enabled else BaseMaterial3D.TRANSPARENCY_DISABLED
		var tint := mat.albedo_color
		tint.a = 0.35 if enabled else 1.0
		mat.albedo_color = tint

func set_speed_boost(enabled: bool) -> void:
	speed_multiplier = 1.8 if enabled else 1.0

func set_super_jump(enabled: bool) -> void:
	jump_multiplier = 1.8 if enabled else 1.0
