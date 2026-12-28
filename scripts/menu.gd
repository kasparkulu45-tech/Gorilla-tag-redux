extends CanvasLayer

var panel: PanelContainer
var player: CharacterBody3D
var menu_visible := true
var status_label: Label

func _ready() -> void:
	player = get_parent().get_node_or_null("Player") as CharacterBody3D
	_build_menu()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		menu_visible = not menu_visible
		panel.visible = menu_visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_visible else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()

func _build_menu() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(24, 24)
	panel.custom_minimum_size = Vector2(310, 0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.075, 0.065, 0.96)
	panel_style.border_color = Color(0.28, 0.78, 0.40, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 16
	panel_style.content_margin_right = 16
	panel_style.content_margin_top = 14
	panel_style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)

	var title := Label.new()
	title.text = "GORILLA TAG REDUX"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.62))
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "FOREST PLAYGROUND  /  TEST BUILD"
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.add_theme_color_override("font_color", Color(0.66, 0.78, 0.70))
	layout.add_child(subtitle)

	_add_button(layout, "Speed Boost", _toggle_speed)
	_add_button(layout, "Super Jump", _toggle_jump)
	_add_button(layout, "Ghost Mode", _toggle_ghost)

	var separator := HSeparator.new()
	layout.add_child(separator)

	status_label = Label.new()
	status_label.text = "TAB  •  HIDE MENU\nWASD  •  MOVE     SPACE  •  JUMP"
	status_label.add_theme_color_override("font_color", Color(0.70, 0.82, 0.73))
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(status_label)

	var close_button := Button.new()
	close_button.text = "Hide Menu"
	close_button.pressed.connect(_hide_menu)
	layout.add_child(close_button)

func _add_button(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(270, 42)
	button.add_theme_font_size_override("font_size", 15)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.19, 0.15)
	normal.border_color = Color(0.25, 0.48, 0.34)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 12
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.15, 0.31, 0.21)
	hover.border_color = Color(0.48, 0.90, 0.53)
	hover.set_border_width_all(1)
	hover.set_corner_radius_all(8)
	hover.content_margin_left = 12
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.20, 0.40, 0.25)
	pressed.set_corner_radius_all(8)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color(0.91, 0.97, 0.91))
	button.pressed.connect(callback)
	parent.add_child(button)

func _hide_menu() -> void:
	panel.hide()
	menu_visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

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
	status_label.text = message + "\nTAB: hide/show menu"
