extends Node
## Unique calendar-day tracking for the native review prompt.
## Asks the OS at most once per app version, on the 3rd unique day of use.

const STATE_PATH := "user://review_state.cfg"
const LOG_PATH := "user://review_log.cfg"
const LEGACY_PATH := "user://enjoy.cfg"
const NEED_DAYS := 3

var unique_days: PackedStringArray = PackedStringArray()
var requested_version: String = ""


func _ready() -> void:
	_load()
	record_open_today()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		record_open_today()


func today_stamp() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


func app_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "1.0.0"))


func record_open_today() -> void:
	var t := today_stamp()
	if unique_days.has(t):
		return
	unique_days.append(t)
	_save_state()


func should_request() -> bool:
	if unique_days.size() < NEED_DAYS:
		return false
	if requested_version == app_version():
		return false
	return true


func mark_requested() -> void:
	requested_version = app_version()
	_save_state()
	_write_log_line()


func device_snapshot() -> Dictionary:
	var screen := DisplayServer.screen_get_size()
	var win := DisplayServer.window_get_size()
	var godot: Dictionary = Engine.get_version_info()
	return {
		"app_version": app_version(),
		"os": OS.get_name(),
		"os_version": OS.get_version(),
		"model": OS.get_model_name(),
		"locale": OS.get_locale(),
		"screen": "%dx%d" % [screen.x, screen.y],
		"window": "%dx%d" % [win.x, win.y],
		"editor": OS.has_feature("editor"),
		"debug": OS.is_debug_build(),
		"godot": str(godot.get("string", "")),
	}


func device_summary() -> String:
	var d := device_snapshot()
	var model := str(d.model)
	if model.is_empty() or model == "GenericDevice":
		model = str(d.os)
	return "%s · %s %s · Taptico %s" % [model, d.os, d.os_version, d.app_version]


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(STATE_PATH) == OK:
		requested_version = str(cfg.get_value("review", "requested_version", ""))
		_read_days(cfg.get_value("review", "days", PackedStringArray()))
		return
	# Keep the unique-day count from the old Enjoying card, but do not treat a
	# completed card as a review request for this version.
	var legacy := ConfigFile.new()
	if legacy.load(LEGACY_PATH) != OK:
		return
	_read_days(legacy.get_value("enjoy", "days", PackedStringArray()))


func _read_days(raw: Variant) -> void:
	unique_days = PackedStringArray()
	if raw is PackedStringArray:
		unique_days = raw
	elif raw is Array:
		for item in raw:
			var s := str(item)
			if not s.is_empty() and not unique_days.has(s):
				unique_days.append(s)
	elif typeof(raw) == TYPE_STRING:
		for part in str(raw).split(",", false):
			var s := part.strip_edges()
			if not s.is_empty() and not unique_days.has(s):
				unique_days.append(s)


func _save_state() -> void:
	var cfg := ConfigFile.new()
	cfg.load(STATE_PATH)
	cfg.set_value("review", "requested_version", requested_version)
	cfg.set_value("review", "days", unique_days)
	cfg.save(STATE_PATH)


func _write_log_line() -> void:
	var file := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_line("%s %s" % [today_stamp(), app_version()])
	file.close()
