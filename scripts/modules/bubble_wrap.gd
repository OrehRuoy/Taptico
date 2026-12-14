extends FidgetModule
## Bubble wrap sheet. Tap or drag to pop. Popped bubbles stay popped until Reset.
## The honeycomb of bubbles fills the whole sheet; bubbles on the border are clipped by it.

const SHEET_TEX := preload("res://assets/modules/bubble_sheet.png")
const UP_TEX := [
	preload("res://assets/modules/bubble_up.png"),
	preload("res://assets/modules/bubble_up_2.png"),
	preload("res://assets/modules/bubble_up_3.png"),
]
const POPPED_TEX := [
	preload("res://assets/modules/bubble_popped_1.png"),
	preload("res://assets/modules/bubble_popped_2.png"),
	preload("res://assets/modules/bubble_popped_3.png"),
]
const Rules := preload("res://scripts/core/fidget_rules.gd")
## Bubble pitch (centre to centre) in layout pixels: about five across a phone, capped on iPad.
const PITCH_MIN := 52.0
const PITCH_MAX := 76.0

var _popped: Dictionary = {}
var _holder: Control
var _sheet: TextureRect
var _sprites: Dictionary = {}
var _reset: Button
var _pitch: float = 64.0
var _sheet_pos: Vector2 = Vector2.ZERO
var _sheet_size: Vector2 = Vector2.ZERO
var _dragging: bool = false


func _ready() -> void:
	module_id = "bubble_wrap"
	display_name = "Bubble Wrap"
	is_premium = ModuleRegistry.is_premium(ModuleRegistry.get_module_by_id(module_id))
	mouse_filter = Control.MOUSE_FILTER_STOP
	_holder = Control.new()
	_holder.clip_contents = true
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_sheet = TextureRect.new()
	_sheet.texture = SHEET_TEX
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.stretch_mode = TextureRect.STRETCH_SCALE
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_sheet)
	_reset = Button.new()
	_reset.text = tr("COMMON_RESET")
	_reset.focus_mode = Control.FOCUS_NONE
	_reset.pressed.connect(_reset_sheet)
	_reset.z_index = 20
	add_child(_reset)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var w := size.x * 0.92
	var h := size.y * 0.72
	_pitch = clampf(w / 5.2, PITCH_MIN, PITCH_MAX)
	var c := ReachSettings.play_center(size) + Vector2(0, -18.0)
	var top_left := c - Vector2(w, h) * 0.5
	top_left.x = clampf(top_left.x, 0.0, maxf(size.x - w, 0.0))
	top_left.y = maxf(top_left.y, 0.0)
	_sheet_pos = top_left
	_sheet_size = Vector2(w, h)
	_holder.position = top_left
	_holder.size = _sheet_size
	_sheet.position = Vector2.ZERO
	_sheet.size = _sheet_size
	_place_bubbles()
	var bw := 96.0
	var bh := 36.0
	_reset.position = Vector2(top_left.x + w * 0.5 - bw * 0.5, top_left.y + h + 14.0)
	_reset.size = Vector2(bw, bh)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.15, 0.10)
	sb.border_color = DrawKit.GOLD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	_reset.add_theme_stylebox_override("normal", sb)
	_reset.add_theme_color_override("font_color", DrawKit.GOLD)
	_reset.add_theme_font_size_override("font_size", 14)
	TextFit.fit_button(_reset, 14)


func _place_bubbles() -> void:
	var cells := Rules.bubble_cells(_sheet_size.x, _sheet_size.y, _pitch)
	var wanted := {}
	for cell in cells:
		wanted[cell] = true
	for cell in _sprites.keys():
		if not wanted.has(cell):
			(_sprites[cell] as Sprite2D).queue_free()
			_sprites.erase(cell)
	for cell in cells:
		var s: Sprite2D = _sprites.get(cell)
		if s == null:
			s = Sprite2D.new()
			s.centered = true
			s.z_index = 1
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_holder.add_child(s)
			_sprites[cell] = s
		s.position = Rules.bubble_center(cell, _sheet_size.x, _sheet_size.y, _pitch)
		_style(cell, s)


func _style(cell: Vector2i, s: Sprite2D) -> void:
	var base := Rules.BUBBLE_FILL * _pitch / 256.0
	if _popped.has(cell):
		var look := Rules.bubble_popped_look(cell)
		s.texture = POPPED_TEX[int(look.x)]
		s.rotation = deg_to_rad(look.y)
		s.flip_h = look.z > 0.5
		s.scale = Vector2.ONE * base
	else:
		var look := Rules.bubble_look(cell)
		s.texture = UP_TEX[int(look.x)]
		s.rotation = deg_to_rad(look.z)
		s.flip_h = false
		s.scale = Vector2.ONE * base * look.y


func on_activate() -> void:
	AudioFeel.reset_modulation()


func on_deactivate() -> void:
	_dragging = false


func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed:
			if _reset.get_global_rect().has_point(_reset.get_global_mouse_position()):
				return
			_dragging = true
			_pop_at(button.position)
			accept_event()
		else:
			_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		_pop_at((event as InputEventMouseMotion).position)
		accept_event()


func _pop_at(pos: Vector2) -> void:
	var local := pos - _sheet_pos
	if local.x < 0.0 or local.y < 0.0 or local.x > _sheet_size.x or local.y > _sheet_size.y:
		return
	var best := Vector2i(2147483647, 0)
	var best_d := _pitch * 0.5
	for cell in _sprites.keys():
		var d: float = local.distance_to((_sprites[cell] as Sprite2D).position)
		if d < best_d:
			best_d = d
			best = cell
	if best.x == 2147483647 or not Rules.bubble_pop_cell(_popped, best):
		return
	_style(best, _sprites[best])
	_pop_feel()


func _reset_sheet() -> void:
	if not Rules.bubble_reset_cells(_popped):
		return
	for cell in _sprites.keys():
		_style(cell, _sprites[cell])
	Haptics.heavy()
	AudioFeel.play_fold(0.6)


# Haptics are tuned per platform. iOS rigid() is the crispest UIKit impact; below
# half strength we use a scaled Core Haptics transient so the slider still works.
# On Android impact() is a CLICK primitive at our intensity (HEAVY_CLICK on tier 3).
func _pop_feel() -> void:
	if Platform.is_android():
		Haptics.impact(0.95)
	elif AppSettings.effective_haptic_strength() >= 0.5:
		Haptics.rigid()
	else:
		Haptics.impact(0.85)
	AudioFeel.play_bubble_pop()
