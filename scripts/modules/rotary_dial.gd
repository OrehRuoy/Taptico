extends FidgetModule
## Rotary phone dial. Put a finger in a hole, wind it to the finger stop, let go.
## The wheel clicks once per digit on the way round, then spins back on its own
## with a faster run of ticks, like a real dial's governor.

const PLATE_TEX := preload("res://assets/modules/dial_plate.png")
const WHEEL_TEX := preload("res://assets/modules/dial_wheel.png")
const STOP_TEX := preload("res://assets/modules/dial_stop.png")
const Rules := preload("res://scripts/core/fidget_rules.gd")
## Geometry measured on the 1024 px art (all three layers share one centre).
const TEX := 1024.0
const HOLE_RING := 325.0
const HOLE_RADIUS := 61.0
## Real dials return at about 10 digits a second.
const RETURN_DEG_PER_SEC := 330.0
const RETURN_RAMP_SEC := 0.06
const MAX_DIGITS := 10

var _rot: float = 0.0
var _max_rot: float = 0.0
var _hole: int = -1
var _dragging: bool = false
var _returning: bool = false
var _return_t: float = 0.0
var _hit_stop: bool = false
var _last_ang: float = 0.0
var _scale: float = 1.0
var _digits: String = ""
var _plate: Sprite2D
var _wheel: Sprite2D
var _stop: Sprite2D
var _readout: Label


func _ready() -> void:
	module_id = "rotary_dial"
	display_name = "Rotary Dial"
	is_premium = ModuleRegistry.is_premium(ModuleRegistry.get_module_by_id(module_id))
	mouse_filter = Control.MOUSE_FILTER_STOP
	_plate = _sprite(PLATE_TEX, 0)
	_wheel = _sprite(WHEEL_TEX, 1)
	_stop = _sprite(STOP_TEX, 2)
	_readout = Label.new()
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_readout.add_theme_font_size_override("font_size", 28)
	_readout.add_theme_color_override("font_color", DrawKit.GOLD_HI)
	_readout.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.85))
	_readout.add_theme_constant_override("outline_size", 4)
	_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_readout)
	resized.connect(_layout)
	_layout()


func _sprite(tex: Texture2D, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = true
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(s)
	return s


func _center() -> Vector2:
	return ReachSettings.play_center(size) + Vector2(0, 14.0)


func _layout() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var c := _center()
	_scale = minf(size.x * 0.86, size.y * 0.64) / TEX
	for s in [_plate, _wheel, _stop]:
		(s as Sprite2D).scale = Vector2(_scale, _scale)
		(s as Sprite2D).position = c
	_wheel.rotation = deg_to_rad(_rot)
	var top := c.y - TEX * _scale * 0.5
	_readout.size = Vector2(size.x, 40.0)
	_readout.position = Vector2(0.0, maxf(top - 46.0, 0.0))
	_readout.text = _digits


func on_activate() -> void:
	AudioFeel.reset_modulation()


func on_deactivate() -> void:
	_dragging = false
	_returning = false
	_rot = 0.0
	if _wheel:
		_wheel.rotation = 0.0
	AudioFeel.stop_dial_return()


func _hole_at(pos: Vector2) -> int:
	var v := (pos - _center()) / maxf(_scale, 0.0001)
	for k in 10:
		var a := deg_to_rad(Rules.dial_hole_deg(k) + _rot)
		var hc := Vector2(cos(a), sin(a)) * HOLE_RING
		if v.distance_to(hc) <= HOLE_RADIUS * 1.2:
			return k
	return -1


func _finger_deg(pos: Vector2) -> float:
	return rad_to_deg((pos - _center()).angle())


func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var k := _hole_at(event.position)
		if k < 0 or _rot > Rules.dial_max_rot(k):
			return
		_hole = k
		_max_rot = Rules.dial_max_rot(k)
		_dragging = true
		_hit_stop = _rot >= _max_rot - 0.5
		if _returning:
			_returning = false
			AudioFeel.stop_dial_return()
		_last_ang = _finger_deg(event.position)
		accept_event()


func _input(event: InputEvent) -> void:
	if not _active or not _dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_release()
	elif event is InputEventMouseMotion:
		var ang := _finger_deg(get_local_mouse_position())
		var delta := wrapf(ang - _last_ang, -180.0, 180.0)
		_last_ang = ang
		_turn_to(clampf(_rot + delta, 0.0, _max_rot))


func _turn_to(target: float) -> void:
	var before := Rules.dial_click_index(_rot)
	_rot = target
	_wheel.rotation = deg_to_rad(_rot)
	var after := Rules.dial_click_index(_rot)
	if after > before:
		# Ratchet: one click per digit passed while winding.
		for i in mini(after - before, 3):
			_wind_feel()
	if not _hit_stop and _rot >= _max_rot - 0.5:
		_hit_stop = true
		_stop_feel()
	elif _hit_stop and _rot < _max_rot - 6.0:
		_hit_stop = false


func _release() -> void:
	_dragging = false
	if _rot <= 0.5:
		_rot = 0.0
		_wheel.rotation = 0.0
		return
	if _hit_stop and _hole >= 0:
		_digits = Rules.dial_digit(_hole) if _digits.length() >= MAX_DIGITS else _digits + Rules.dial_digit(_hole)
		_readout.text = _digits
	_returning = true
	_return_t = 0.0
	AudioFeel.play_dial_return(_rot / RETURN_DEG_PER_SEC + RETURN_RAMP_SEC * 0.5)


func _process(delta: float) -> void:
	super._process(delta)
	if not _active or not _returning:
		return
	_return_t += delta
	var speed := RETURN_DEG_PER_SEC * clampf(_return_t / RETURN_RAMP_SEC, 0.15, 1.0)
	var before := Rules.dial_click_index(_rot)
	_rot = maxf(_rot - speed * delta, 0.0)
	_wheel.rotation = deg_to_rad(_rot)
	if Rules.dial_click_index(_rot) < before:
		_return_feel()
	if _rot <= 0.0:
		_returning = false
		_rest_feel()


# Haptics are tuned per platform. iOS impact() is a Core Haptics transient whose
# intensity we pick; Android maps medium/selection to its CLICK and TICK primitives,
# which feel crisper there than a low-intensity CLICK.
func _wind_feel() -> void:
	if Platform.is_android():
		Haptics.medium()
	else:
		Haptics.impact(0.62)
	AudioFeel.play_dial_wind()


func _return_feel() -> void:
	if Platform.is_android():
		Haptics.selection()
	else:
		Haptics.impact(0.32)


func _stop_feel() -> void:
	if Platform.is_android():
		Haptics.heavy()
	else:
		Haptics.rigid()
	AudioFeel.play_dial_stop()


func _rest_feel() -> void:
	if Platform.is_android():
		Haptics.light()
	else:
		Haptics.impact(0.45)
