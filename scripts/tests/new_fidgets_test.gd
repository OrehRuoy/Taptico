extends SceneTree
## Headless checks for Rotary Dial and Bubble Wrap.
##   Godot --headless --path . --script res://scripts/tests/new_fidgets_test.gd

const Registry := preload("res://scripts/services/module_registry.gd")
const Rules := preload("res://scripts/core/fidget_rules.gd")
const Entitlements := preload("res://scripts/services/entitlement_store.gd")

var _failed := 0


func _init() -> void:
	var reg: Node = Registry.new()
	var ids: Array[String] = []
	var seen_premium := false
	var order_ok := true
	for i in reg.get_module_count():
		var mod: Dictionary = reg.get_module(i)
		ids.append(str(mod["id"]))
		if reg.is_premium(mod):
			seen_premium = true
		elif seen_premium:
			order_ok = false
		_check("scene exists for " + str(mod["id"]), ResourceLoader.exists(str(mod["scene"])))
		_check("icon exists for " + str(mod["id"]), ResourceLoader.exists(str(mod["icon"])))
	_check("free toys come first in the bottom bar", order_ok)
	_check("both new toys ship", ids.has("rotary_dial") and ids.has("bubble_wrap"))
	_check("putty stays hidden", not ids.has("desk_putty"))
	_check("default: bubble wrap free", reg.is_free(reg.get_module_by_id("bubble_wrap")))
	_check("default: rotary dial premium", reg.is_premium(reg.get_module_by_id("rotary_dial")))
	_check("existing free toys unchanged", reg.is_free(reg.get_module_by_id("combination_lock")) and reg.is_free(reg.get_module_by_id("toggle_switches")) and reg.is_free(reg.get_module_by_id("magnetic_slider")))
	reg.free()
	var store: Node = Entitlements.new()
	store.lifetime_unlocked = true
	_check("lifetime owners get the dial", store.is_module_unlocked("rotary_dial"))
	_check("lifetime owners get bubble wrap", store.is_module_unlocked("bubble_wrap"))
	store.free()
	# Dial: digit d clicks d times (0 clicks 10) on the way to the stop, and back.
	for k in 10:
		var clicks: int = Rules.dial_click_index(Rules.dial_max_rot(k))
		_check("hole %d clicks %d times" % [k, k + 1], clicks == k + 1)
	_check("no click at rest", Rules.dial_click_index(0.0) == 0)
	_check("digit 0 is the last hole", Rules.dial_digit(9) == "0" and Rules.dial_digit(0) == "1")
	_check("0 winds most of the way round", Rules.dial_max_rot(9) > 300.0 and Rules.dial_max_rot(9) < 340.0)
	# Bubble wrap: pops stay popped until reset.
	var popped: Array[bool] = []
	popped.resize(35)
	popped.fill(false)
	_check("first pop counts", Rules.bubble_pop(popped, 3))
	_check("second tap on the same bubble does nothing", not Rules.bubble_pop(popped, 3))
	_check("popped bubble stays popped", popped[3])
	_check("reset reports pops", Rules.bubble_reset(popped))
	_check("reset clears all", not popped.has(true))
	_check("reset on a fresh sheet is quiet", not Rules.bubble_reset(popped))
	_check_translations()
	if _failed == 0:
		print("new fidgets tests: all passed")
	else:
		push_error("new fidgets tests: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _check_translations() -> void:
	var f := FileAccess.open("res://translations/taptico.csv", FileAccess.READ)
	var header := f.get_csv_line()
	var want := ["TOY_DIAL_NAME", "TOY_DIAL_SHORT", "TOY_DIAL_HINT", "TOY_BUBBLE_NAME", "TOY_BUBBLE_SHORT", "TOY_BUBBLE_HINT"]
	var found := 0
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() == 0 or not want.has(row[0]):
			continue
		found += 1
		var full := row.size() == header.size()
		for i in range(1, row.size()):
			if str(row[i]).strip_edges().is_empty():
				full = false
		_check(row[0] + " is translated in every language", full)
	_check("all 6 new strings present", found == want.size())


func _check(name: String, ok: bool) -> void:
	if ok:
		print("ok   ", name)
	else:
		_failed += 1
		push_error("FAIL " + name)
