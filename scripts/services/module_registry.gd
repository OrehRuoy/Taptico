extends Node
## Module catalog and scene paths.

# ===== FREE OR PREMIUM: change it here, and only here =====
# Toys whose id is in FREE_MODULES are free forever. Every other shipped toy is
# premium: one free 5-minute try, then the Lifetime Unlock. Lifetime owners get
# every toy automatically (no new product IDs). Free toys are listed first in
# the bottom bar. To flip a toy, move its id in or out of this list. Nothing
# else needs to change.
# Default for the two new toys: bubble_wrap FREE, rotary_dial PREMIUM.
const FREE_MODULES: Array[String] = ["combination_lock", "toggle_switches", "magnetic_slider", "bubble_wrap"]

const MODULES: Array[Dictionary] = [
	{
		"id": "combination_lock",
		"key": "TOY_LOCK",
		"name": "Combination Lock",
		"short": "Lock",
		"icon": "res://assets/modules/nav_lock.png",
		"hint": "Drag the dial.",
		"scene": "res://scenes/modules/lock/CombinationLock.tscn",
	},
	{
		"id": "toggle_switches",
		"key": "TOY_SWITCH",
		"name": "Toggle Switches",
		"short": "Switch",
		"icon": "res://assets/modules/nav_switch.png",
		"hint": "Tap a switch to flip it.",
		"scene": "res://scenes/modules/toggles/ToggleSwitches.tscn",
	},
	{
		"id": "rotary_dial",
		"key": "TOY_DIAL",
		"name": "Rotary Dial",
		"short": "Dial",
		"icon": "res://assets/modules/nav_dial.png",
		"hint": "Put a finger in a hole and turn it to the stop. Let go to dial.",
		"scene": "res://scenes/modules/dial/RotaryDial.tscn",
	},
	{
		"id": "bearing_chamber",
		"key": "TOY_BEARING",
		"name": "Bearing Chamber",
		"short": "Bearing",
		"icon": "res://assets/modules/nav_bearings.png",
		"hint": "Tilt the phone to roll the bearings.",
		"scene": "res://scenes/modules/bearing/BearingChamber.tscn",
	},
	{
		"id": "theremin_pad",
		"key": "TOY_PAD",
		"name": "Ambient Pad",
		"short": "Pad",
		"icon": "res://assets/modules/nav_pad.png",
		"hint": "Press and drag. Left is lower, right is higher. Up is brighter, down is warmer.",
		"scene": "res://scenes/modules/theremin/ThereminPad.tscn",
	},
	{
		"id": "key_matrix",
		"key": "TOY_KEYS",
		"name": "Key Matrix",
		"short": "Keys",
		"icon": "res://assets/modules/nav_keys.png",
		"hint": "Pick Smooth, Bump, or Click, then tap.",
		"scene": "res://scenes/modules/keys/KeyMatrix.tscn",
	},
	{
		"id": "magnetic_slider",
		"key": "TOY_SLIDER",
		"name": "Magnetic Slider",
		"short": "Slider",
		"icon": "res://assets/modules/nav_slider.png",
		"hint": "Drag the plate. It snaps to either end.",
		"scene": "res://scenes/modules/slider/MagneticSlider.tscn",
	},
	{
		"id": "bubble_wrap",
		"key": "TOY_BUBBLE",
		"name": "Bubble Wrap",
		"short": "Bubble",
		"icon": "res://assets/modules/nav_bubble.png",
		"hint": "Tap or drag to pop. Use Reset for a fresh sheet.",
		"scene": "res://scenes/modules/bubble/BubbleWrap.tscn",
	},
	{
		"id": "metal_spinner",
		"key": "TOY_SPINNER",
		"name": "Metal Spinner",
		"short": "Spinner",
		"icon": "res://assets/modules/nav_spinner.png",
		"hint": "Flick to spin. Tilt adds a little weight.",
		"scene": "res://scenes/modules/spinner/MetalSpinner.tscn",
	},
	{
		"id": "clicker_pen",
		"key": "TOY_PEN",
		"name": "Clicker Pen",
		"short": "Pen",
		"icon": "res://assets/modules/nav_pen.png",
		"hint": "Click the top. The tip comes out when the clicker is in.",
		"scene": "res://scenes/modules/pen/ClickerPen.tscn",
	},
	{
		"id": "desk_cube",
		"key": "TOY_CUBE",
		"name": "Desk Cube",
		"short": "Cube",
		"icon": "res://assets/modules/nav_cube.png",
		"hint": "Swipe beside the cube to flip faces. Stick, spin, rub, or tap.",
		"scene": "res://scenes/modules/cube/DeskCube.tscn",
	},
	{
		"id": "infinity_cube",
		"key": "TOY_INFINITY",
		"name": "Infinity Cube",
		"short": "Infinity",
		"icon": "res://assets/modules/nav_infinity.png",
		"hint": "Drag a side to fold.",
		"scene": "res://scenes/modules/infinity/InfinityCube.tscn",
	},
	{
		"id": "zipper",
		"key": "TOY_ZIPPER",
		"name": "Zipper",
		"short": "Zip",
		"icon": "res://assets/modules/nav_zipper.png",
		"hint": "Drag the puller to zip and unzip.",
		"scene": "res://scenes/modules/zipper/Zipper.tscn",
	},
	{
		"id": "dimple_plate",
		"key": "TOY_DIMPLE",
		"name": "Dimple Plate",
		"short": "Dimple",
		"icon": "res://assets/modules/nav_dimple.png",
		"hint": "Tap to pop. Use Reset to flip them back.",
		"scene": "res://scenes/modules/dimple/DimplePlate.tscn",
	},
	{
		"id": "desk_putty",
		"key": "TOY_PUTTY",
		"name": "Desk Putty",
		"short": "Putty",
		"icon": "res://assets/modules/nav_putty.png",
		"hint": "Drag to smear. Two fingers stretch. Reset kneads it back.",
		"scene": "res://scenes/modules/putty/DeskPutty.tscn",
		"hidden": true, # Keep the scene; hide from nav until we ship it.
	},
]


func display_name(mod: Dictionary) -> String:
	return tr(str(mod.get("key", "")) + "_NAME")


func display_short(mod: Dictionary) -> String:
	return tr(str(mod.get("key", "")) + "_SHORT")


func display_hint(mod: Dictionary) -> String:
	return tr(str(mod.get("key", "")) + "_HINT")


func is_free(mod: Dictionary) -> bool:
	return str(mod.get("id", "")) in FREE_MODULES


func is_premium(mod: Dictionary) -> bool:
	return not mod.is_empty() and not is_free(mod)


## Shipped toys in bottom-bar order: free toys first, then premium, each in MODULES order.
func _shipped() -> Array[Dictionary]:
	var free: Array[Dictionary] = []
	var paid: Array[Dictionary] = []
	for mod in MODULES:
		if bool(mod.get("hidden", false)):
			continue
		if is_free(mod):
			free.append(mod)
		else:
			paid.append(mod)
	return free + paid


func get_module(index: int) -> Dictionary:
	var shipped := _shipped()
	if index < 0 or index >= shipped.size():
		return {}
	return shipped[index]


func get_module_count() -> int:
	return _shipped().size()


func get_module_by_id(module_id: String) -> Dictionary:
	for mod in MODULES:
		if mod["id"] == module_id:
			return mod
	return {}
