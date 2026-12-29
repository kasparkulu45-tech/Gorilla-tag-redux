extends CanvasLayer

const XR_MENU_SIZE := Vector2(0.36, 0.50)
const XR_VIEWPORT_SIZE := Vector2i(640, 900)
const XR_MENU_ACTION := &"menu_toggle"
const XR_SELECT_ACTION := &"select"

var panel: PanelContainer
var player: CharacterBody3D
var menu_visible := true
var status_label: Label

var xr_menu_enabled := false
var xr_menu_root: Node3D
var xr_viewport: SubViewport
var xr_panel: MeshInstance3D
var xr_laser: MeshInstance3D
var xr_status_label: Label
var xr_select_was_pressed := false
var xr_menu_button_was_pressed := false
var xr_last_mouse_position := Vector2.ZERO

func _ready() -> void:
	player = get_parent().get_node_or_null("Player") as CharacterBody3D
	_build_desktop_menu()

	if player != null and player.xr_mode:
		_build_xr_wrist_menu()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	if not xr_menu_enabled or player == null:
		return

	_poll_xr_menu_toggle()

	if not menu_visible:
		if xr_laser != null:
			xr_laser.visible = false
		_release_xr_pointer()
		return

	_update_xr_wrist_position()
	_update_xr_pointer()


func _unhandled_input(event: InputEvent) -> void:
	if xr_menu_enabled:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		_set_menu_visible(not menu_visible)
		get_viewport().set_input_as_handled()


func _build_desktop_menu() -> void:
	panel = PanelContainer.new()
	panel.name = "DesktopMenuPanel"
	panel.position = Vector2(24, 24)
	panel.custom_minimum_size = Vector2(280, 0)
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)

	var title := Label.new()
	title.text = "I STUPID MENU"
	title.add_theme_font_size_override("font_size", 22)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "GORILLA TAG REDUX • PROTOTYPE"
	subtitle.add_theme_font_size_override("font_size", 10)
	layout.add_child(subtitle)

	_add_desktop_button(layout, "Speed Boost", _toggle_speed)
	_add_desktop_button(layout, "Super Jump", _toggle_jump)
	_add_desktop_button(layout, "Ghost Mode", _toggle_ghost)

	layout.add_child(HSeparator.new())

	status_label = Label.new()
	status_label.text = "TAB: hide menu  |  WASD: move"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(status_label)

	var close_button := Button.new()
	close_button.text = "Hide Menu"
	close_button.pressed.connect(func(): _set_menu_visible(false))
	layout.add_child(close_button)


func _add_desktop_button(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size.y = 38
	button.pressed.connect(callback)
	parent.add_child(button)


func _build_xr_wrist_menu() -> void:
	if player.left_hand == null or player.right_hand == null or player.right_aim == null:
		push_warning("XR wrist menu could not start: controller nodes are missing.")
		return

	xr_menu_root = Node3D.new()
	xr_menu_root.name = "ReduxWristMenu"
	player.left_hand.add_child(xr_menu_root)

	xr_viewport = SubViewport.new()
	xr_viewport.name = "WristMenuViewport"
	xr_viewport.size = XR_VIEWPORT_SIZE
	xr_viewport.transparent_bg = false
	xr_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	xr_menu_root.add_child(xr_viewport)

	_build_xr_menu_controls()

	var quad := QuadMesh.new()
	quad.size = XR_MENU_SIZE
	xr_panel = MeshInstance3D.new()
	xr_panel.name = "WristMenuScreen"
	xr_panel.mesh = quad
	var screen_material := StandardMaterial3D.new()
	screen_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	screen_material.albedo_color = Color.WHITE
	screen_material.albedo_texture = xr_viewport.get_texture()
	xr_panel.material_override = screen_material
	xr_menu_root.add_child(xr_panel)

	_create_xr_laser()

	xr_menu_enabled = true
	menu_visible = true
	panel.visible = false
	xr_menu_root.visible = true
	xr_laser.visible = false
	print("XR wrist menu ready. Press left Y or right B to hide/show; aim and pull right trigger to select.")


func _build_xr_menu_controls() -> void:
	var root_control := Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xr_viewport.add_child(root_control)

	var background := PanelContainer.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background_style := StyleBoxFlat.new()
	background_style.bg_color = Color(0.025, 0.045, 0.065, 0.98)
	background_style.border_color = Color(0.18, 0.72, 0.62, 1.0)
	background_style.set_border_width_all(5)
	background_style.set_corner_radius_all(24)
	background_style.content_margin_left = 22.0
	background_style.content_margin_right = 22.0
	background_style.content_margin_top = 22.0
	background_style.content_margin_bottom = 22.0
	background.add_theme_stylebox_override("panel", background_style)
	root_control.add_child(background)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	background.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	margin.add_child(layout)

	var title := Label.new()
	title.text = "I STUPID MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.35, 1.0, 0.82))
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "GORILLA TAG REDUX"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color(0.82, 0.91, 1.0))
	layout.add_child(subtitle)

	layout.add_child(HSeparator.new())

	_add_xr_button(layout, "SPEED BOOST", _toggle_speed)
	_add_xr_button(layout, "SUPER JUMP", _toggle_jump)
	_add_xr_button(layout, "GHOST MODE", _toggle_ghost)

	layout.add_child(HSeparator.new())

	xr_status_label = Label.new()
	xr_status_label.text = "Ready"
	xr_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xr_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	xr_status_label.add_theme_font_size_override("font_size", 20)
	xr_status_label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	layout.add_child(xr_status_label)

	var help := Label.new()
	help.text = "AIM WITH RIGHT CONTROLLER + PULL TRIGGER\nLEFT Y / RIGHT B: CLOSE MENU"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 18)
	help.add_theme_color_override("font_color", Color(0.55, 0.72, 0.80))
	layout.add_child(help)


func _add_xr_button(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0, 82)
	button.add_theme_font_size_override("font_size", 27)

	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.08, 0.16, 0.20, 1.0)
	normal_style.border_color = Color(0.15, 0.62, 0.56, 1.0)
	normal_style.set_border_width_all(2)
	normal_style.set_corner_radius_all(14)
	button.add_theme_stylebox_override("normal", normal_style)

	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.12, 0.32, 0.31, 1.0)
	hover_style.border_color = Color(0.35, 1.0, 0.82, 1.0)
	hover_style.set_border_width_all(3)
	hover_style.set_corner_radius_all(14)
	button.add_theme_stylebox_override("hover", hover_style)

	var pressed_style := StyleBoxFlat.new()
	pressed_style.bg_color = Color(0.10, 0.42, 0.36, 1.0)
	pressed_style.border_color = Color(0.55, 1.0, 0.88, 1.0)
	pressed_style.set_border_width_all(3)
	pressed_style.set_corner_radius_all(14)
	button.add_theme_stylebox_override("pressed", pressed_style)

	button.pressed.connect(callback)
	parent.add_child(button)


func _create_xr_laser() -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.0025
	cylinder.bottom_radius = 0.0025
	cylinder.height = 1.0

	xr_laser = MeshInstance3D.new()
	xr_laser.name = "WristMenuPointer"
	xr_laser.mesh = cylinder
	var laser_material := StandardMaterial3D.new()
	laser_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	laser_material.albedo_color = Color(0.2, 1.0, 0.72, 0.95)
	xr_laser.material_override = laser_material
	player.xr_origin.add_child(xr_laser)


func _poll_xr_menu_toggle() -> void:
	var pressed := false
	if player.left_hand != null and player.left_hand.get_is_active():
		pressed = pressed or player.left_hand.is_button_pressed(XR_MENU_ACTION)
	if player.right_hand != null and player.right_hand.get_is_active():
		pressed = pressed or player.right_hand.is_button_pressed(XR_MENU_ACTION)

	if pressed and not xr_menu_button_was_pressed:
		_set_menu_visible(not menu_visible)
	xr_menu_button_was_pressed = pressed


func _set_menu_visible(visible: bool) -> void:
	menu_visible = visible
	if xr_menu_enabled:
		if xr_menu_root != null:
			xr_menu_root.visible = visible
		if xr_laser != null:
			xr_laser.visible = false
		_release_xr_pointer()
	else:
		if panel != null:
			panel.visible = visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED


func _update_xr_wrist_position() -> void:
	if xr_menu_root == null or player.left_hand == null or player.camera == null:
		return
	if not player.left_hand.get_is_active():
		xr_menu_root.visible = false
		return

	xr_menu_root.visible = true
	var hand_basis := player.left_hand.global_transform.basis
	var anchor := player.left_hand.global_position + Vector3.UP * 0.13 + (-hand_basis.z) * 0.06
	xr_menu_root.global_position = anchor
	if xr_menu_root.global_position.distance_squared_to(player.camera.global_position) > 0.0001:
		xr_menu_root.look_at(player.camera.global_position, Vector3.UP)


func _update_xr_pointer() -> void:
	if player.right_aim == null or not player.right_aim.get_is_active():
		xr_laser.visible = false
		_release_xr_pointer()
		return

	var ray_origin := player.right_aim.global_position
	var ray_direction := -player.right_aim.global_transform.basis.z.normalized()
	var ray_end := ray_origin + ray_direction * 2.5
	var hit_menu := false
	var hit_position := ray_end
	var mouse_position := Vector2.ZERO

	if xr_panel != null and xr_menu_root.visible:
		var plane_normal := xr_panel.global_transform.basis.z.normalized()
		var denominator := ray_direction.dot(plane_normal)
		if absf(denominator) > 0.0001:
			var ray_distance := (xr_panel.global_position - ray_origin).dot(plane_normal) / denominator
			if ray_distance > 0.0 and ray_distance < 3.0:
				var candidate := ray_origin + ray_direction * ray_distance
				var local_hit := xr_panel.to_local(candidate)
				if absf(local_hit.x) <= XR_MENU_SIZE.x * 0.5 and absf(local_hit.y) <= XR_MENU_SIZE.y * 0.5:
					hit_menu = true
					hit_position = candidate
					mouse_position = Vector2(
						(local_hit.x / XR_MENU_SIZE.x + 0.5) * float(XR_VIEWPORT_SIZE.x),
						(0.5 - local_hit.y / XR_MENU_SIZE.y) * float(XR_VIEWPORT_SIZE.y)
					)

	var select_pressed := player.right_hand.get_float(XR_SELECT_ACTION) > 0.65
	if hit_menu:
		_send_xr_mouse_motion(mouse_position)
		if select_pressed and not xr_select_was_pressed:
			_send_xr_mouse_button(mouse_position, true)
		elif not select_pressed and xr_select_was_pressed:
			_send_xr_mouse_button(mouse_position, false)
		xr_select_was_pressed = select_pressed
	else:
		if xr_select_was_pressed:
			_send_xr_mouse_button(xr_last_mouse_position, false)
		xr_select_was_pressed = false

	xr_last_mouse_position = mouse_position if hit_menu else xr_last_mouse_position
	_update_xr_laser(ray_origin, hit_position if hit_menu else ray_end)


func _update_xr_laser(ray_origin: Vector3, ray_end: Vector3) -> void:
	if xr_laser == null:
		return
	var line_vector := ray_end - ray_origin
	var line_length := line_vector.length()
	if line_length < 0.01:
		xr_laser.visible = false
		return

	var y_axis := line_vector / line_length
	var x_axis := y_axis.cross(Vector3.UP)
	if x_axis.length_squared() < 0.001:
		x_axis = y_axis.cross(Vector3.RIGHT)
	x_axis = x_axis.normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	xr_laser.global_transform = Transform3D(Basis(x_axis, y_axis, z_axis), (ray_origin + ray_end) * 0.5)
	xr_laser.scale = Vector3.ONE * Vector3(1.0, line_length, 1.0)
	xr_laser.visible = true


func _send_xr_mouse_motion(position: Vector2) -> void:
	if xr_viewport == null:
		return
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	xr_viewport.push_input(event)


func _send_xr_mouse_button(position: Vector2, pressed: bool) -> void:
	if xr_viewport == null:
		return
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	event.global_position = position
	xr_viewport.push_input(event)


func _release_xr_pointer() -> void:
	if xr_select_was_pressed and xr_viewport != null:
		_send_xr_mouse_button(xr_last_mouse_position, false)
	xr_select_was_pressed = false


func _toggle_speed() -> void:
	if player:
		var enabled: bool = player.speed_multiplier == 1.0
		player.set_speed_boost(enabled)
		_set_status("Speed Boost: " + ("ON" if enabled else "OFF"))


func _toggle_jump() -> void:
	if player:
		var enabled: bool = player.jump_multiplier == 1.0
		player.set_super_jump(enabled)
		_set_status("Super Jump: " + ("ON" if enabled else "OFF"))


func _toggle_ghost() -> void:
	if player:
		player.set_ghost(not player.ghost_mode)
		_set_status("Ghost Mode: " + ("ON" if player.ghost_mode else "OFF"))


func _set_status(message: String) -> void:
	if status_label != null:
		status_label.text = message + "\nTAB: hide/show menu"
	if xr_status_label != null:
		xr_status_label.text = message
