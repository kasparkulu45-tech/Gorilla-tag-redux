extends CharacterBody3D

@export var walk_speed: float = 6.0
@export var sprint_speed: float = 9.0
@export var jump_velocity: float = 6.5
@export var mouse_sensitivity: float = 0.0025
@export var arm_swing_strength: float = 18.0
@export var arm_swing_max_speed: float = 8.5

var speed_multiplier: float = 1.0
var jump_multiplier: float = 1.0
var ghost_mode: bool = false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera: Camera3D
var body_mesh: MeshInstance3D
var xr_origin: XROrigin3D
var left_hand: XRController3D
var right_hand: XRController3D
var xr_mode := false
var left_hand_previous := Vector3.ZERO
var right_hand_previous := Vector3.ZERO
var left_hand_sampled := false
var right_hand_sampled := false
var xr_debug_label: Label3D
var debug_refresh := 0.0

func _ready() -> void:
	# Let the XR bootstrap node finish initializing OpenXR before choosing the rig.
	await get_tree().process_frame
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
	# The headset supplies its own tracked height relative to the origin.
	xr_camera.position = Vector3.ZERO
	xr_origin.add_child(xr_camera)
	camera = xr_camera
	xr_debug_label = Label3D.new()
	xr_debug_label.name = "XRDiagnostics"
	xr_debug_label.font_size = 28
	xr_debug_label.pixel_size = 0.0015
	xr_debug_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xr_debug_label.position = Vector3(0.0, -0.28, -1.4)
	xr_debug_label.text = "Checking OpenXR..."
	xr_camera.add_child(xr_debug_label)

	left_hand = _make_controller("LeftHand", "left_hand")
	right_hand = _make_controller("RightHand", "right_hand")
	xr_origin.add_child(left_hand)
	xr_origin.add_child(right_hand)

	var openxr := XRServer.find_interface("OpenXR")
	if openxr != null and openxr.is_initialized():
		xr_mode = true
		body_mesh.visible = false
		print("XR rig active: headset camera and tracked hand controllers.")
	else:
		xr_mode = false
		xr_origin.visible = false
		var desktop_camera := Camera3D.new()
		desktop_camera.position = Vector3(0, 1.55, 0)
		desktop_camera.current = true
		add_child(desktop_camera)
		camera = desktop_camera
		print("Desktop player rig ready. OpenXR headset not active.")

func _make_controller(node_name: String, tracker_name: StringName) -> XRController3D:
	var controller := XRController3D.new()
	controller.name = node_name
	controller.tracker = tracker_name
	controller.pose = &"default"
	controller.show_when_tracked = true
	var hand_mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	hand_mesh.mesh = sphere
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
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity * jump_multiplier

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if xr_mode:
		input_dir = _get_xr_move_input()

	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var current_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	current_speed *= speed_multiplier

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	elif xr_mode:
		# Keep momentum between arm strokes instead of stopping every frame.
		velocity.x = move_toward(velocity.x, 0.0, current_speed * 0.65 * delta)
		velocity.z = move_toward(velocity.z, 0.0, current_speed * 0.65 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, current_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, current_speed * 5.0 * delta)

	if xr_mode:
		_apply_arm_swing()

	move_and_slide()
	_update_xr_diagnostics(delta)

func _update_xr_diagnostics(delta: float) -> void:
	if xr_debug_label == null:
		return
	debug_refresh += delta
	if debug_refresh < 0.2:
		return
	debug_refresh = 0.0
	if not xr_mode:
		xr_debug_label.text = "GORILLA TAG REDUX\\nDESKTOP MODE\\nOpenXR not active"
		return
	var left_status := "TRACKED" if left_hand != null and left_hand.get_is_active() else "NOT TRACKED"
	var right_status := "TRACKED" if right_hand != null and right_hand.get_is_active() else "NOT TRACKED"
	var speed := Vector2(velocity.x, velocity.z).length()
	xr_debug_label.text = "GORILLA TAG REDUX\\nOPENXR ACTIVE\\nLEFT: %s   RIGHT: %s\\nSPEED: %.1f" % [left_status, right_status, speed]

func _get_xr_move_input() -> Vector2:
	if left_hand == null or not left_hand.get_is_active():
		return Vector2.ZERO
	return left_hand.get_vector2("primary")

func _apply_arm_swing() -> void:
	# Sample controller positions in XR-origin space. Convert the resulting
	# motion through the origin basis so arm swings follow the player's yaw.
	var left_active := left_hand != null and left_hand.get_is_active()
	var right_active := right_hand != null and right_hand.get_is_active()
	var total_delta := Vector3.ZERO
	var tracked_hands := 0

	if left_active:
		if left_hand_sampled:
			var left_delta := left_hand.position - left_hand_previous
			# Ignore tracking-origin jumps instead of launching the player.
			if left_delta.length() < 0.25:
				total_delta += left_delta
				tracked_hands += 1
		left_hand_previous = left_hand.position
		left_hand_sampled = true
	else:
		left_hand_sampled = false

	if right_active:
		if right_hand_sampled:
			var right_delta := right_hand.position - right_hand_previous
			if right_delta.length() < 0.25:
				total_delta += right_delta
				tracked_hands += 1
		right_hand_previous = right_hand.position
		right_hand_sampled = true
	else:
		right_hand_sampled = false

	if tracked_hands == 0:
		return

	var hand_motion_local := total_delta / float(tracked_hands)
	var hand_motion_world := xr_origin.global_basis * hand_motion_local
	# Pulling hands toward the body propels the player in the opposite direction.
	var push := Vector3(-hand_motion_world.x, 0.0, -hand_motion_world.z) * arm_swing_strength
	velocity.x += push.x
	velocity.z += push.z

	var horizontal_velocity := Vector2(velocity.x, velocity.z)
	if horizontal_velocity.length() > arm_swing_max_speed:
		horizontal_velocity = horizontal_velocity.normalized() * arm_swing_max_speed
		velocity.x = horizontal_velocity.x
		velocity.z = horizontal_velocity.y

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
