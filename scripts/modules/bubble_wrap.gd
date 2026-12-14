extends FidgetModule
## Bubble wrap sheet. Tap or drag to pop. Popped bubbles stay popped until Reset.

const COLS := 5
const ROWS := 7
const SHEET_TEX := preload("res://assets/modules/bubble_sheet.png")
const UP_TEX := preload("res://assets/modules/bubble_up.png")
const Rules := preload("res://scripts/core/fidget_rules.gd")
const POPPED_TEX := [
	preload("res://assets/modules/bubble_popped_1.png"),
	preload("res://assets/modules/bubble_popped_2.png"),
	preload("res://assets/modules/bubble_popped_3.png"),
]
## Sheet layout in bubble pitches (p): 5.9p wide, rows 0.87p apart, odd rows shifted half a pitch.
const SHEET_W := 5.9
const ROW_STEP := 0.87
const BUBBLE_D := 0.88

var _popped: Array[bool] = []
var _sheet: Sprite2D
var _bubbles: Array[Sprite2D] = []
var _reset: Button
var _pitch: float = 40.0
var _origin: Vector2 = Vector2.ZERO
var _dragging: bool = false


func _ready() -> void:
	module_id = "bubble_wrap"
	display_name = "Bubble Wrap"
	is_premium = ModuleRegistry.is_premium(ModuleRegistry.get_module_by_id(module_id))
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet = Sprite2D.new()
	_sheet.texture = SHEET_TEX
	_sheet.centered = false
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sheet)
	_popped.resize(COLS * ROWS)
	_popped.fill(false)
	for i in COLS * ROWS:
		var b := Sprite2D.new()
		b.texture = UP_TEX
		b.centered = true
		b.z_index = 1
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(b)
		_bubbles.append(b)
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
	var sheet_h_p := ROW_STEP * float(ROWS) + 0.6
	_pitch = minf(size.x * 0.88 / SHEET_W, size.y * 0.66 / sheet_h_p)
	var sw := SHEET_W * _pitch
	var sh := sheet_h_p * _pitch
	var c := ReachSettings.play_center(size) + Vector2(0, -18.0)
	_origin = c - Vector2(sw, sh) * 0.5
	_sheet.position = _origin
	_sheet.scale = Vector2(sw / float(SHEET_TEX.get_width()), sh / float(SHEET_TEX.get_height()))
	for i in _bubbles.size():
		_bubbles[i].position = _bubble_pos(i)
		_bubbles[i].scale = Vector2.ONE * (BUBBLE_D * _pitch / float(UP_TEX.get_width()))
	var bw := 96.0
	var bh := 36.0
	_reset.position = Vector2(c.x - bw * 0.5, _origin.y + sh + 14.0)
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


func _bubble_pos(i: int) -> Vector2:
	var row := i / COLS
	var col := i % COLS
	var x := 0.7 + float(col) + (0.5 if row % 2 == 1 else 0.0)
	var y := 0.72 + float(row) * ROW_STEP
	return _origin + Vector2(x, y) * _pitch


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
	var best := -1
	var best_d := _pitch * 0.5
	for i in _bubbles.size():
		var d := pos.distance_to(_bubbles[i].position)
		if d < best_d:
			best_d = d
			best = i
	if not Rules.bubble_pop(_popped, best):
		return
	var b := _bubbles[best]
	b.texture = POPPED_TEX[randi() % POPPED_TEX.size()]
	b.rotation = randf() * TAU
	b.flip_h = randf() < 0.5
	_pop_feel()


func _reset_sheet() -> void:
	if not Rules.bubble_reset(_popped):
		return
	for b in _bubbles:
		b.texture = UP_TEX
		b.rotation = 0.0
		b.flip_h = false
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
