extends Control
## Sound, haptics, tilt/shake, and one-hand reach.

signal preview_enjoy_requested
signal simulate_enjoy_requested

const _ReviewFallback := preload("res://scripts/services/review_fallback.gd")

const FRAME_TEX := preload("res://assets/modules/paywall_frame.png")
const TITLE_TEX := preload("res://assets/modules/title_settings.png")
const CLOSE_TEX := preload("res://assets/modules/btn_close_x.png")

var _vol: HSlider
var _haptic: HSlider
var _shake: HSlider
var _vol_lab: Label
var _haptic_lab: Label
var _shake_lab: Label
var _reach_buttons: Dictionary = {}
var _feel_buttons: Dictionary = {}
var _opened_at_ms: int = 0
var _shell: Control
var _frame: TextureRect
var _title: TextureRect
var _title_label: Label
var _hint_lab: Label
var _rate_btn: Button
var _more_btn: Button
var _close: TextureButton
var _scroll: ScrollContainer
var _col: VBoxContainer
var _knob: ImageTexture
var _android_haptic_hint: Label


func _ready() -> void:
	hide()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 210
	z_as_relative = false
	_knob = _make_knob()
	_build()
	resized.connect(_layout_card)
	AppSettings.changed.connect(_refresh)
	ReachSettings.changed.connect(_refresh_reach)


func _make_knob() -> ImageTexture:
	var img := Image.create(28, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(13.5, 13.5)
	for y in 28:
		for x in 28:
			var d := Vector2(x, y).distance_to(c)
			if d <= 10.5:
				img.set_pixel(x, y, Color(0.93, 0.82, 0.55, 1))
			elif d <= 12.5:
				img.set_pixel(x, y, Color(0.72, 0.56, 0.30, 1))
	var tex := ImageTexture.new()
	tex.set_image(img)
	return tex


func _empty_tex_button(button: TextureButton) -> void:
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("disabled", empty)
	button.add_theme_stylebox_override("focus", empty)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = Control.FOCUS_NONE


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.16)
	dim.gui_input.connect(_on_dim)
	add_child(dim)

	_shell = Control.new()
	_shell.name = "Shell"
	_shell.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shell)

	_frame = TextureRect.new()
	_frame.name = "Frame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	Chroma.apply(_frame, FRAME_TEX)
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shell.add_child(_frame)

	_title = TextureRect.new()
	Chroma.apply(_title, TITLE_TEX)
	_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shell.add_child(_title)
	_title_label = Label.new()
	_title_label.text = tr("SETTINGS_TITLE")
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", Color(0.914, 0.769, 0.416))
	_title_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.03, 0.8))
	_title_label.add_theme_constant_override("shadow_offset_y", 1)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.visible = false
	_shell.add_child(_title_label)

	_close = TextureButton.new()
	Chroma.apply(_close, CLOSE_TEX)
	_empty_tex_button(_close)
	_close.pressed.connect(hide_settings)
	_shell.add_child(_close)

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_scroll.scroll_deadzone = 8
	_shell.add_child(_scroll)

	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 11)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_col)

	_col.add_child(_section_label(tr("SETTINGS_HANDS")))
	var reach_row := HBoxContainer.new()
	reach_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reach_row.add_theme_constant_override("separation", 8)
	reach_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var reach_modes := [
		[ReachSettings.Mode.LEFT, tr("SETTINGS_LEFT")],
		[ReachSettings.Mode.RIGHT, tr("SETTINGS_RIGHT")],
		[ReachSettings.Mode.TWO_HAND, tr("SETTINGS_BOTH_HANDS")],
	]
	for item in reach_modes:
		var btn := Button.new()
		btn.text = str(item[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_on_reach_selected.bind(int(item[0])))
		reach_row.add_child(btn)
		_reach_buttons[int(item[0])] = btn
	_col.add_child(reach_row)

	_col.add_child(_section_label(tr("SETTINGS_SOUND_HAPTICS")))
	var feel_row := HBoxContainer.new()
	feel_row.alignment = BoxContainer.ALIGNMENT_CENTER
	feel_row.add_theme_constant_override("separation", 8)
	feel_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var feel_modes := [
		[AppSettings.OutputMode.HEADPHONES, tr("SETTINGS_HEADPHONES")],
		[AppSettings.OutputMode.HAPTICS, tr("SETTINGS_HAPTICS_ONLY")],
		[AppSettings.OutputMode.BOTH, tr("SETTINGS_BOTH_OUTPUT")],
	]
	for item in feel_modes:
		var feel_btn := Button.new()
		feel_btn.text = str(item[1])
		feel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		feel_btn.custom_minimum_size = Vector2(0, 40)
		feel_btn.focus_mode = Control.FOCUS_NONE
		feel_btn.pressed.connect(_on_output_selected.bind(int(item[0])))
		feel_row.add_child(feel_btn)
		_feel_buttons[int(item[0])] = feel_btn
	_col.add_child(feel_row)

	if Platform.is_android():
		_android_haptic_hint = Label.new()
		_android_haptic_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_android_haptic_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_android_haptic_hint.add_theme_font_size_override("font_size", 12)
		_android_haptic_hint.add_theme_color_override("font_color", Color(0.78, 0.80, 0.82))
		_android_haptic_hint.visible = false
		_col.add_child(_android_haptic_hint)

	_vol_lab = _section_label(tr("SETTINGS_VOLUME") % int(round(AppSettings.sound_volume * 100.0)))
	_col.add_child(_vol_lab)
	_vol = _make_slider()
	_vol.value_changed.connect(func(v: float) -> void: AppSettings.set_sound_volume(v / 100.0))
	_col.add_child(_vol)

	_haptic_lab = _section_label(tr("SETTINGS_HAPTICS") % _level_text(AppSettings.haptic_label()))
	_col.add_child(_haptic_lab)
	_haptic = _make_slider()
	_haptic.value_changed.connect(func(v: float) -> void: AppSettings.set_haptic_strength(v / 100.0))
	_col.add_child(_haptic)

	_shake_lab = _section_label(tr("SETTINGS_SHAKE") % _level_text(AppSettings.shake_label()))
	_col.add_child(_shake_lab)
	_shake = _make_slider()
	_shake.value_changed.connect(func(v: float) -> void: AppSettings.set_shake_strength(v / 100.0))
	_col.add_child(_shake)

	var hint := Label.new()
	hint.text = tr("SETTINGS_HINT")
	_hint_lab = hint
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.78, 0.80, 0.82))
	_col.add_child(hint)

	_col.add_child(_section_label(tr("SETTINGS_HELP")))
	_rate_btn = Button.new()
	_rate_btn.text = tr("SETTINGS_RATE")
	_rate_btn.custom_minimum_size = Vector2(0, 50)
	_rate_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rate_btn.focus_mode = Control.FOCUS_ACCESSIBILITY
	_rate_btn.accessibility_name = _rate_btn.text
	_rate_btn.pressed.connect(_on_rate)
	_style_toggle(_rate_btn)
	_col.add_child(_rate_btn)

	_more_btn = Button.new()
	_more_btn.text = tr("SETTINGS_MORE_BY")
	_more_btn.custom_minimum_size = Vector2(0, 50)
	_more_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_more_btn.focus_mode = Control.FOCUS_ACCESSIBILITY
	_more_btn.accessibility_name = _more_btn.text
	_more_btn.pressed.connect(_on_more_by)
	_style_toggle(_more_btn)
	_col.add_child(_more_btn)

	if EnjoyPrompt.debug_tools_enabled():
		_col.add_child(_section_label("Debug"))
		var preview := Button.new()
		preview.text = "Preview enjoy prompt"
		preview.custom_minimum_size = Vector2(0, 40)
		preview.focus_mode = Control.FOCUS_NONE
		preview.pressed.connect(_on_preview_enjoy)
		_style_gold(preview)
		_col.add_child(preview)
		var simulate := Button.new()
		simulate.text = "Simulate 3rd login day"
		simulate.custom_minimum_size = Vector2(0, 40)
		simulate.focus_mode = Control.FOCUS_NONE
		simulate.pressed.connect(_on_simulate_enjoy)
		_style_toggle(simulate)
		_col.add_child(simulate)
		var reset_enjoy := Button.new()
		reset_enjoy.text = "Reset enjoy tracking"
		reset_enjoy.custom_minimum_size = Vector2(0, 40)
		reset_enjoy.focus_mode = Control.FOCUS_NONE
		reset_enjoy.pressed.connect(_on_reset_enjoy)
		_style_toggle(reset_enjoy)
		_col.add_child(reset_enjoy)
		var debug_hint := Label.new()
		debug_hint.text = "Godot: F10 preview · F11 reset days · F12 simulate 3rd day · F9 reset unlock. Debug iOS builds show these buttons too."
		debug_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		debug_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		debug_hint.add_theme_font_size_override("font_size", 11)
		debug_hint.add_theme_color_override("font_color", Color(0.70, 0.72, 0.74))
		_col.add_child(debug_hint)

	_refresh()
	_layout_card()


func _level_text(english: String) -> String:
	match english:
		"Off":
			return tr("LEVEL_OFF")
		"Low":
			return tr("LEVEL_LOW")
		"Medium":
			return tr("LEVEL_MEDIUM")
		"High":
			return tr("LEVEL_HIGH")
	return english


func _section_label(text: String) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color(0.90, 0.82, 0.58))
	return lab


func _make_slider() -> HSlider:
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 1
	s.custom_minimum_size = Vector2(0, 28)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.14, 0.11, 0.08, 1)
	groove.set_corner_radius_all(7)
	groove.border_width_left = 1
	groove.border_width_top = 1
	groove.border_width_right = 1
	groove.border_width_bottom = 1
	groove.border_color = Color(0.84, 0.70, 0.44, 0.55)
	groove.content_margin_top = 6
	groove.content_margin_bottom = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.84, 0.70, 0.44, 1)
	fill.set_corner_radius_all(7)
	s.add_theme_stylebox_override("slider", groove)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	s.add_theme_icon_override("grabber", _knob)
	s.add_theme_icon_override("grabber_highlight", _knob)
	s.add_theme_icon_override("grabber_disabled", _knob)
	return s


func _style_toggle(button: Button) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.10, 0.10, 0.12, 0.96)
	box.set_corner_radius_all(14)
	box.border_width_left = 1
	box.border_width_top = 1
	box.border_width_right = 1
	box.border_width_bottom = 1
	box.border_color = Color(0.84, 0.70, 0.44, 0.55)
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", box)
	button.add_theme_stylebox_override("pressed", box)
	button.add_theme_color_override("font_color", Color(0.94, 0.88, 0.72))
	button.add_theme_font_size_override("font_size", 16)


func _style_gold(button: Button) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.72, 0.58, 0.32, 1)
	box.set_corner_radius_all(14)
	box.border_width_left = 1
	box.border_width_top = 1
	box.border_width_right = 1
	box.border_width_bottom = 1
	box.border_color = Color(0.93, 0.82, 0.55, 0.95)
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", box)
	button.add_theme_stylebox_override("pressed", box)
	button.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
	button.add_theme_font_size_override("font_size", 16)


func _layout_card() -> void:
	if _shell == null or size.x < 8.0:
		return
	var bounds := size
	var origin := Vector2.ZERO
	if Platform.is_android():
		var safe := Platform.safe_margins(self)
		origin = Vector2(safe.x, safe.y)
		bounds = Vector2(maxf(8.0, size.x - safe.x - safe.z), maxf(8.0, size.y - safe.y - safe.w))
	var pad := 16.0
	var shell_w := minf(bounds.x - pad * 2.0, 392.0)
	var shell_h := minf(bounds.y - pad * 2.0, 640.0)
	var ix := shell_w * 0.135
	var iy_t := shell_h * 0.11
	var iy_b := shell_h * 0.10
	var inner_w := shell_w - ix * 2.0
	var inner_h := shell_h - iy_t - iy_b
	var header_h := 58.0
	var close_s := 32.0
	_col.custom_minimum_size = Vector2(inner_w - 6.0, 0.0)
	var content_h := _col.get_combined_minimum_size().y + 10.0
	var body_h := minf(content_h, inner_h - header_h - 8.0)
	var needed_h := iy_t + header_h + 8.0 + body_h + iy_b
	shell_h = minf(needed_h, bounds.y - pad * 2.0)
	iy_t = shell_h * 0.11
	iy_b = shell_h * 0.10
	inner_w = shell_w - ix * 2.0
	inner_h = shell_h - iy_t - iy_b
	body_h = minf(content_h, inner_h - header_h - 8.0)
	_shell.size = Vector2(shell_w, shell_h)
	_shell.position = origin + (bounds - _shell.size) * 0.5
	_title.position = Vector2(ix, iy_t + 2.0)
	_title.size = Vector2(inner_w, header_h)
	var show_title_image := Locale.is_english()
	_title.visible = show_title_image
	if _title_label:
		_title_label.visible = not show_title_image
		_title_label.position = _title.position
		_title_label.size = _title.size
		if not show_title_image:
			TextFit.fit(_title_label, 28)
	if _hint_lab:
		TextFit.fit(_hint_lab, 12)
	if _rate_btn:
		TextFit.fit_button(_rate_btn, 16, 0.7, true)
	if _more_btn:
		TextFit.fit_button(_more_btn, 16, 0.7, true)
	TextFit.fit(_vol_lab, 14)
	TextFit.fit(_haptic_lab, 14)
	TextFit.fit(_shake_lab, 14)
	for reach_btn in _reach_buttons.values():
		if reach_btn is Button:
			TextFit.fit_button(reach_btn, 14, 0.62, true)
	for feel_btn in _feel_buttons.values():
		if feel_btn is Button:
			TextFit.fit_button(feel_btn, 13, 0.62, true)
	if _android_haptic_hint:
		TextFit.fit(_android_haptic_hint, 12)
	_close.position = Vector2(ix + inner_w - close_s - 2.0, iy_t + 6.0)
	_close.size = Vector2(close_s, close_s)
	_scroll.position = Vector2(ix + 4.0, iy_t + header_h + 6.0)
	_scroll.size = Vector2(inner_w - 8.0, body_h)
	var bar := _scroll.get_v_scroll_bar()
	if bar:
		bar.modulate.a = 0.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.custom_minimum_size.x = 0


func _refresh() -> void:
	if _vol == null:
		return
	_vol.editable = AppSettings.output_mode != AppSettings.OutputMode.HAPTICS
	_vol.set_value_no_signal(AppSettings.sound_volume * 100.0)
	_vol_lab.text = tr("SETTINGS_VOLUME") % int(round(AppSettings.sound_volume * 100.0))
	_haptic.editable = AppSettings.output_mode != AppSettings.OutputMode.HEADPHONES
	_haptic.set_value_no_signal(AppSettings.haptic_strength * 100.0)
	if AppSettings.output_mode == AppSettings.OutputMode.HEADPHONES:
		_haptic_lab.text = tr("SETTINGS_HAPTICS") % tr("LEVEL_OFF")
	else:
		_haptic_lab.text = tr("SETTINGS_HAPTICS") % _level_text(AppSettings.haptic_label())
	_shake.set_value_no_signal(AppSettings.shake_strength * 100.0)
	_shake_lab.text = tr("SETTINGS_SHAKE") % _level_text(AppSettings.shake_label())
	_refresh_reach()
	_refresh_feel()
	_refresh_android_haptic_hint()


func _refresh_android_haptic_hint() -> void:
	if _android_haptic_hint == null:
		return
	if not Haptics.has_vibrator():
		_android_haptic_hint.text = tr("SETTINGS_NO_VIBRATOR")
		_android_haptic_hint.visible = true
	elif Haptics.android_touch_feedback_off():
		_android_haptic_hint.text = tr("SETTINGS_ANDROID_HAPTICS_OFF")
		_android_haptic_hint.visible = true
	else:
		_android_haptic_hint.visible = false
		_android_haptic_hint.text = ""


func _on_reach_selected(mode: int) -> void:
	ReachSettings.set_mode(mode)
	_refresh_reach()


func _on_output_selected(mode: int) -> void:
	AppSettings.set_output_mode(mode)
	if AppSettings.output_mode != AppSettings.OutputMode.HAPTICS:
		AudioFeel.play_tick(1.0)
	_refresh()


func _refresh_reach() -> void:
	for mode in _reach_buttons:
		var btn: Button = _reach_buttons[mode]
		var on := int(mode) == ReachSettings.mode
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(14)
		box.border_width_left = 1
		box.border_width_top = 1
		box.border_width_right = 1
		box.border_width_bottom = 1
		if on:
			box.bg_color = Color(0.72, 0.58, 0.32, 1)
			box.border_color = Color(0.93, 0.82, 0.55, 0.95)
			btn.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
		else:
			box.bg_color = Color(0.10, 0.10, 0.12, 0.96)
			box.border_color = Color(0.84, 0.70, 0.44, 0.45)
			btn.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
		btn.add_theme_font_size_override("font_size", 14)
		TextFit.fit_button(btn, 14, 0.62, true)
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", box)
		btn.add_theme_stylebox_override("pressed", box)


func _refresh_feel() -> void:
	for mode in _feel_buttons:
		var btn: Button = _feel_buttons[mode]
		var on := int(mode) == AppSettings.output_mode
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(14)
		box.border_width_left = 1
		box.border_width_top = 1
		box.border_width_right = 1
		box.border_width_bottom = 1
		if on:
			box.bg_color = Color(0.72, 0.58, 0.32, 1)
			box.border_color = Color(0.93, 0.82, 0.55, 0.95)
			btn.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
		else:
			box.bg_color = Color(0.10, 0.10, 0.12, 0.96)
			box.border_color = Color(0.84, 0.70, 0.44, 0.45)
			btn.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
		btn.add_theme_font_size_override("font_size", 13)
		TextFit.fit_button(btn, 13, 0.62, true)
		btn.add_theme_stylebox_override("normal", box)
		btn.add_theme_stylebox_override("hover", box)
		btn.add_theme_stylebox_override("pressed", box)


func show_settings() -> void:
	_refresh()
	show()
	move_to_front()
	_opened_at_ms = Time.get_ticks_msec()
	_layout_card()
	await get_tree().process_frame
	_layout_card()
	_scroll.scroll_vertical = 0


func hide_settings() -> void:
	AppSettings.save()
	hide()


func _on_preview_enjoy() -> void:
	hide_settings()
	preview_enjoy_requested.emit()


func _on_simulate_enjoy() -> void:
	EnjoyPrompt.simulate_third_day()
	hide_settings()
	simulate_enjoy_requested.emit()


func _on_reset_enjoy() -> void:
	EnjoyPrompt.reset_for_debug()
	AudioFeel.play_tick(0.8)


func _on_rate() -> void:
	var url := _ReviewFallback.store_url_for(OS.get_name())
	if url.is_empty():
		return
	OS.shell_open(url)


func _on_more_by() -> void:
	var url := Platform.developer_store_url()
	if url.is_empty():
		return
	OS.shell_open(url)


func _on_dim(event: InputEvent) -> void:
	if Time.get_ticks_msec() - _opened_at_ms < 280:
		return
	var tapped := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped = true
	elif event is InputEventScreenTouch and event.pressed:
		tapped = true
	if tapped:
		hide_settings()
