extends Node

## Optional OpenXR bootstrap. The game remains playable in desktop mode
## when no OpenXR runtime/headset is available.

var xr_interface: XRInterface
var xr_active := false

func _ready() -> void:
	xr_interface = XRServer.find_interface("OpenXR")
	if xr_interface == null:
		print("OpenXR interface not found; starting in desktop mode.")
		return

	if not xr_interface.is_initialized():
		xr_active = xr_interface.initialize()
	else:
		xr_active = true

	if xr_active:
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.physics_ticks_per_second = 90
		print("OpenXR initialized. Headset rendering enabled.")
	else:
		push_warning("OpenXR could not initialize. Check the headset runtime and OpenXR settings.")
