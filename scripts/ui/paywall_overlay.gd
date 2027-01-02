extends Control

const FRAME_TEX := preload("res://assets/modules/paywall_frame.png")
const HERO_TEX := preload("res://assets/modules/paywall_hero.png")
const CLOSE_TEX := preload("res://assets/modules/btn_close_x.png")
const PLATE_TEX := preload("res://assets/modules/btn_gold_plate.png")

@onready var price_label: Label = $Panel/VBox/PriceLabel
@onready var buy_button: Button = $Panel/VBox/BuyButton
@onready var restore_button: Button = $Panel/VBox/Actions/RestoreButton
@onready var close_button: Button = $Panel/VBox/Actions/CloseButton
@onready var reset_button: Button = $Panel/VBox/Actions/ResetButton
@onready var message_label: Label = $Panel/VBox/MessageLabel
@onready var status_label: Label = $Panel/VBox/StatusLabel
@onready var headline: Label = $Panel/VBox/Headline
@onready var features: Label = $Panel/VBox/Features
@onready var hero: TextureRect = $Panel/VBox/Hero
@onready var frame: TextureRect = $Frame
@onready var panel: PanelContainer = $Panel
@onready var dim: ColorRect = $Dim
@onready var inner: ColorRect = $Inner

var _opened_at_ms: int = 0
var _close_x: TextureButton
var _buy_plate: TextureRect
var _buy_caption: Label
var _onetime_label: Label
var _status_is_loading: bool = false


func _ready() -> void:
	hide()
	z_index = 200
	z_as_relative = false
	_style()
	buy_button.pressed.connect(_on_buy)
	restore_button.pressed.connect(_on_restore)
	close_button.pressed.connect(_on_close)
	if dim:
		dim.gui_input.connect(_on_dim_input)
	if reset_button:
		reset_button.pressed.connect(_on_reset_testing)
		reset_button.visible = OS.has_feature("editor")
	IAPManager.products_loaded.connect(_refresh_price)
	IAPManager.products_failed.connect(_on_products_failed)
	IAPManager.purchase_started.connect(_on_purchase_started)
	IAPManager.purchase_succeeded.connect(_on_success)
	IAPManager.purchase_failed.connect(_on_failed)
	IAPManager.restore_finished.connect(_on_restore_done)
	IAPManager.busy_changed.connect(_on_busy_changed)
	if not EntitlementStore.entitlements_changed.is_connected(_on_entitlements_changed):
		EntitlementStore.entitlements_changed.connect(_on_entitlements_changed)
	_refresh_price()
	_set_busy(IAPManager.is_busy())
	resized.connect(_layout_sheet)
	_layout_sheet()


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
	button.material = null


func _style() -> void:
	if dim:
		dim.color = Color(0.0, 0.0, 0.0, 0.16)
		dim.z_index = 0
		dim.z_as_relative = true
	var empty := StyleBoxEmpty.new()
	panel.add_theme_stylebox_override("panel", empty)
	panel.z_index = 2
	panel.z_as_relative = true
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	if frame:
		frame.visible = true
		Chroma.apply(frame, FRAME_TEX)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.z_index = 0
		frame.z_as_relative = true
	if inner:
		inner.visible = false
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not has_node("CloseX"):
		_close_x = TextureButton.new()
		_close_x.name = "CloseX"
		Chroma.apply(_close_x, CLOSE_TEX)
		_empty_tex_button(_close_x)
		_close_x.z_index = 3
		_close_x.z_as_relative = true
		_close_x.pressed.connect(_on_close)
		add_child(_close_x)
	else:
		_close_x = $CloseX
	if hero:
		Chroma.apply(hero, HERO_TEX)
		hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hero.custom_minimum_size = Vector2(0, 168)
		hero.show()
	if headline:
		headline.text = tr("PAYWALL_HEADLINE")
		headline.hide()
	if features:
		features.show()
		features.text = _lifetime_features()
		features.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		TextFit.fit(features, 13)
	if restore_button:
		restore_button.text = tr("PAYWALL_RESTORE")
		TextFit.fit_button(restore_button, 14)
	if message_label:
		message_label.hide()
		message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		message_label.add_theme_font_size_override("font_size", 18)
		message_label.add_theme_color_override("font_color", Color(0.93, 0.84, 0.62))
		message_label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.04, 0.55))
		message_label.add_theme_constant_override("outline_size", 3)
		message_label.custom_minimum_size = Vector2(0, 40)
		message_label.text = tr("PAYWALL_OWNED")
		TextFit.fit(message_label, 18)
	if price_label:
		price_label.show()
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_label.add_theme_font_size_override("font_size", 20)
		price_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.62))
	if status_label:
		status_label.mouse_filter = Control.MOUSE_FILTER_STOP
		if not status_label.gui_input.is_connected(_on_status_input):
			status_label.gui_input.connect(_on_status_input)
	_premium_cta(buy_button)
	_ensure_onetime_label()
	_ghost_button(restore_button)
	close_button.hide()
	close_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if reset_button:
		_ghost_button(reset_button)
	if not has_node("Panel/VBox/TopPad"):
		var spacer := Control.new()
		spacer.name = "TopPad"
		spacer.custom_minimum_size = Vector2(0, 8)
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vbox: VBoxContainer = $Panel/VBox
		vbox.add_child(spacer)
		vbox.move_child(spacer, 0)


func _premium_cta(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("disabled", empty)
	button.add_theme_stylebox_override("focus", empty)
	button.text = ""
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(236, 100)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.clip_contents = false
	if button.has_node("Plate"):
		_buy_plate = button.get_node("Plate")
	else:
		_buy_plate = TextureRect.new()
		_buy_plate.name = "Plate"
		button.add_child(_buy_plate)
		button.move_child(_buy_plate, 0)
	Chroma.apply(_buy_plate, PLATE_TEX)
	_buy_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buy_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_buy_plate.stretch_mode = TextureRect.STRETCH_SCALE
	_buy_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buy_plate.z_index = 0
	if button.has_node("Caption"):
		_buy_caption = button.get_node("Caption")
	else:
		_buy_caption = Label.new()
		_buy_caption.name = "Caption"
		button.add_child(_buy_caption)
	_buy_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buy_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buy_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_buy_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buy_caption.add_theme_color_override("font_color", Color(0.16, 0.10, 0.04))
	_buy_caption.add_theme_color_override("font_outline_color", Color(0.98, 0.86, 0.48, 0.35))
	_buy_caption.add_theme_constant_override("outline_size", 2)
	_buy_caption.add_theme_font_size_override("font_size", 22)
	_buy_caption.text = tr("PAYWALL_BUY")
	_fit_buy_caption()
	if not button.button_down.is_connected(_on_buy_press_visual):
		button.button_down.connect(_on_buy_press_visual)
	if not button.button_up.is_connected(_on_buy_release_visual):
		button.button_up.connect(_on_buy_release_visual)
	_refresh_buy_visual()


func _ghost_button(button: Button) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.10, 0.10, 0.12, 0.88)
	box.set_corner_radius_all(14)
	box.border_width_left = 1
	box.border_width_top = 1
	box.border_width_right = 1
	box.border_width_bottom = 1
	box.border_color = Color(0.84, 0.70, 0.44, 0.45)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", box)
	button.add_theme_stylebox_override("pressed", box)
	button.add_theme_stylebox_override("disabled", box)
	button.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
	button.add_theme_color_override("font_disabled_color", Color(0.90, 0.86, 0.76, 0.45))
	button.add_theme_font_size_override("font_size", 14)
	button.custom_minimum_size = Vector2(200, 36)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.flat = false


func _layout_sheet() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var area := size
	var shift := Vector2.ZERO
	if Platform.is_android():
		var safe := Platform.safe_margins(self)
		shift = Vector2((safe.x - safe.z) * 0.5, (safe.y - safe.w) * 0.5)
		area = Vector2(maxf(8.0, size.x - safe.x - safe.z), maxf(8.0, size.y - safe.y - safe.w))
	var card_w := minf(area.x * 0.88, 352.0)
	var card_h := minf(area.y * 0.84, 592.0)
	var hw := card_w * 0.5
	var hh := card_h * 0.5
	if frame:
		frame.visible = true
		frame.offset_left = -hw + shift.x
		frame.offset_right = hw + shift.x
		frame.offset_top = -hh + shift.y
		frame.offset_bottom = hh + shift.y
	var ix := card_w * 0.135
	var iy_t := card_h * 0.105
	var iy_b := card_h * 0.125
	panel.offset_left = -hw + ix + 6.0 + shift.x
	panel.offset_right = hw - ix - 6.0 + shift.x
	panel.offset_top = -hh + iy_t + 6.0 + shift.y
	panel.offset_bottom = hh - iy_b - 10.0 + shift.y
	if _close_x:
		var cs := 32.0
		_close_x.anchor_left = 0.0
		_close_x.anchor_top = 0.0
		_close_x.anchor_right = 0.0
		_close_x.anchor_bottom = 0.0
		_close_x.position = Vector2(size.x * 0.5 + shift.x + hw - ix - cs - 4.0, size.y * 0.5 + shift.y - hh + iy_t + 6.0)
		_close_x.size = Vector2(cs, cs)
	var panel_w := maxf(8.0, panel.offset_right - panel.offset_left)
	var panel_h := maxf(8.0, panel.offset_bottom - panel.offset_top)
	if buy_button:
		var buy_w := minf(panel_w - 8.0, 248.0)
		buy_button.custom_minimum_size = Vector2(buy_w, 96.0)
	if restore_button:
		restore_button.custom_minimum_size = Vector2(minf(panel_w - 12.0, 220.0), 36.0)
	if reset_button:
		reset_button.custom_minimum_size = Vector2(minf(panel_w - 12.0, 220.0), 36.0)
	if status_label:
		status_label.visible = not status_label.text.strip_edges().is_empty()
	_fit_paywall_content(panel_h)
	if features:
		TextFit.fit(features, 13)
	if restore_button:
		TextFit.fit_button(restore_button, 14)
	if status_label and status_label.visible:
		TextFit.fit(status_label, 12)
	if message_label:
		TextFit.fit(message_label, 18)
	_fit_buy_caption()
	if _onetime_label:
		TextFit.fit(_onetime_label, 12, 0.75, -1.0, true)


func show_paywall(module_name: String = "", trial_ended: bool = false) -> void:
	if reset_button:
		reset_button.visible = OS.has_feature("editor")
	if close_button:
		close_button.hide()
	if features:
		features.show()
		if trial_ended and not module_name.is_empty() and not EntitlementStore.has_lifetime():
			features.text = tr("PAYWALL_TRIAL_OVER") % module_name
		else:
			features.text = _lifetime_features()
		TextFit.fit(features, 13)
	if not IAPManager.is_price_ready():
		IAPManager.retry_price_load()
	_refresh_price()
	_refresh_owned()
	z_index = 200
	z_as_relative = false
	move_to_front()
	show()
	_opened_at_ms = Time.get_ticks_msec()
	_layout_sheet()
	await get_tree().process_frame
	_layout_sheet()


func _on_dim_input(event: InputEvent) -> void:
	if Time.get_ticks_msec() - _opened_at_ms < 280:
		return
	var tapped := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped = true
	elif event is InputEventScreenTouch and event.pressed:
		tapped = true
	if tapped:
		_on_close()


func _refresh_price() -> void:
	if price_label:
		var price := IAPManager.get_price_display()
		price_label.text = price
		price_label.visible = not EntitlementStore.has_lifetime() and not price.is_empty()
	if OS.has_feature("editor") and not (OS.get_name() == "iOS"):
		_set_status("")
	elif IAPManager.is_price_ready():
		_set_status("")
	elif Platform.is_android():
		_set_status(tr("PAYWALL_LOADING_PLAY"), true)
	else:
		_set_status(tr("PAYWALL_LOADING_APPSTORE"), true)
	_update_buy_enabled()


func _update_buy_enabled() -> void:
	_refresh_owned()
	restore_button.disabled = IAPManager.is_busy()
	restore_button.visible = true
	_refresh_buy_visual()


func _refresh_owned() -> void:
	var owned := EntitlementStore.has_lifetime()
	if buy_button:
		buy_button.visible = not owned
		buy_button.disabled = owned or IAPManager.is_busy() or not IAPManager.can_purchase()
		buy_button.mouse_filter = Control.MOUSE_FILTER_IGNORE if owned else Control.MOUSE_FILTER_STOP
	if _buy_plate:
		_buy_plate.visible = not owned
	if _buy_caption:
		_buy_caption.visible = not owned
	if price_label:
		price_label.visible = not owned and not price_label.text.is_empty()
	if _onetime_label:
		_onetime_label.visible = not owned
		_onetime_label.text = tr("PAYWALL_ONETIME")
		TextFit.fit(_onetime_label, 12)
	if message_label:
		message_label.visible = owned
		if owned:
			message_label.text = tr("PAYWALL_OWNED")
		TextFit.fit(message_label, 18)
	if owned and _status_is_loading:
		_set_status("")


func _on_entitlements_changed() -> void:
	_refresh_owned()
	_refresh_buy_visual()


func _refresh_buy_visual() -> void:
	if _buy_plate == null:
		return
	if not buy_button.visible:
		return
	if buy_button.disabled:
		_buy_plate.modulate = Color(1, 1, 1, 0.42)
		if _buy_caption:
			_buy_caption.modulate = Color(1, 1, 1, 0.55)
	else:
		_buy_plate.modulate = Color.WHITE
		if _buy_caption:
			_buy_caption.modulate = Color.WHITE


func _on_buy_press_visual() -> void:
	if _buy_plate and not buy_button.disabled:
		_buy_plate.modulate = Color(0.86, 0.86, 0.86)


func _on_buy_release_visual() -> void:
	_refresh_buy_visual()


func _set_busy(is_busy: bool) -> void:
	_update_buy_enabled()
	close_button.disabled = false
	if is_busy:
		if Platform.is_android():
			_set_status(tr("PAYWALL_CONTACTING_PLAY"), true)
		else:
			_set_status(tr("PAYWALL_CONTACTING_APPSTORE"), true)


func _on_busy_changed(is_busy: bool) -> void:
	_set_busy(is_busy)


func _lifetime_features() -> String:
	var locked := 0
	for i in ModuleRegistry.get_module_count():
		if ModuleRegistry.is_premium(ModuleRegistry.get_module(i)):
			locked += 1
	return tr("PAYWALL_FEATURES") % locked


func _set_status(text: String, loading: bool = false) -> void:
	_status_is_loading = loading
	if status_label == null:
		return
	status_label.text = text
	status_label.visible = not text.strip_edges().is_empty()
	if status_label.visible:
		TextFit.fit(status_label, 12)


func _fit_paywall_content(panel_h: float) -> void:
	if hero == null:
		return
	var vbox: VBoxContainer = $Panel/VBox
	var hero_h := 156.0
	hero.custom_minimum_size = Vector2(0, hero_h)
	if buy_button:
		buy_button.custom_minimum_size.y = 96.0
	var guard := 0
	while guard < 10:
		var needed := vbox.get_combined_minimum_size().y
		if needed <= panel_h - 4.0:
			break
		if hero_h > 112.0:
			hero_h -= 8.0
			hero.custom_minimum_size = Vector2(0, hero_h)
		elif buy_button and buy_button.custom_minimum_size.y > 84.0:
			buy_button.custom_minimum_size.y -= 4.0
		else:
			break
		guard += 1


func _fit_buy_caption() -> void:
	if _buy_caption == null:
		return
	# Keep clear padding inside the gold oval on every language.
	var width := 148.0
	if buy_button != null and buy_button.size.x > 8.0:
		width = buy_button.size.x * 0.70
	elif buy_button != null:
		width = buy_button.custom_minimum_size.x * 0.70
	TextFit.fit(_buy_caption, 20, 0.55, width, true)


func _ensure_onetime_label() -> void:
	if has_node("Panel/VBox/OneTimeLabel"):
		_onetime_label = $Panel/VBox/OneTimeLabel
	else:
		_onetime_label = Label.new()
		_onetime_label.name = "OneTimeLabel"
		var vbox: VBoxContainer = $Panel/VBox
		vbox.add_child(_onetime_label)
		var buy_i := buy_button.get_index()
		vbox.move_child(_onetime_label, buy_i + 1)
	_onetime_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_onetime_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_onetime_label.add_theme_font_size_override("font_size", 12)
	_onetime_label.add_theme_color_override("font_color", Color(0.82, 0.84, 0.86))
	_onetime_label.text = tr("PAYWALL_ONETIME")
	TextFit.fit(_onetime_label, 12)


func _on_status_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped = true
	elif event is InputEventScreenTouch and event.pressed:
		tapped = true
	if not tapped:
		return
	if IAPManager.is_price_ready() or IAPManager.is_busy():
		return
	IAPManager.retry_price_load()
	_refresh_price()


func _on_buy() -> void:
	if IAPManager.is_busy() or EntitlementStore.has_lifetime():
		return
	IAPManager.purchase_lifetime()


func _on_restore() -> void:
	if IAPManager.is_busy():
		return
	IAPManager.restore_purchases()


func _on_close() -> void:
	hide()


func _on_reset_testing() -> void:
	EntitlementStore.clear_trials()
	EntitlementStore.reset_lifetime()
	_set_status("Unlock reset.")
	show_paywall()


func _on_purchase_started() -> void:
	_set_busy(true)


func _on_success() -> void:
	_set_busy(false)
	_set_status(tr("PAYWALL_SUCCESS"))
	await get_tree().create_timer(0.9).timeout
	hide()


func _on_failed(msg: String) -> void:
	_set_busy(false)
	_set_status(msg)


func _on_products_failed(msg: String) -> void:
	_set_busy(false)
	_set_status(msg)
	_update_buy_enabled()


func _on_restore_done(success: bool) -> void:
	_set_busy(false)
	if success:
		_set_status(tr("PAYWALL_RESTORED"))
		await get_tree().create_timer(0.9).timeout
		hide()
	else:
		if Platform.is_android():
			_set_status(tr("PAYWALL_RESTORE_NONE_PLAY"))
		else:
			_set_status(tr("PAYWALL_RESTORE_NONE_APPLE"))
