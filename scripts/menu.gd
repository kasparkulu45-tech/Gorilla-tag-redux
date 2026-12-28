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

	_add_button(layout, "Speed Boost", _toggle_speed)
	_add_button(layout, "Super Jump", _toggle_jump)
	_add_button(layout, "Ghost Mode", _toggle_ghost)

	var separator := HSeparator.new()
	layout.add_child(separator)

	status_label = Label.new()
	status_label.text = "TAB: hide menu  |  WASD: move"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(status_label)

	var close_button := Button.new()
	close_button.text = "Hide Menu"
	close_button.pressed.connect(_hide_menu)
	layout.add_child(close_button)

func _add_button(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size.y = 38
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
