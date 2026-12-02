extends SceneTree
## Headless checks for the Enjoying-card store fallback.
##   Godot --headless --path . --script res://scripts/tests/review_fallback_test.gd

const ReviewFallback := preload("res://scripts/services/review_fallback.gd")

const IOS_URL := "https://apps.apple.com/app/id6803560086?action=write-review"
const ANDROID_URL := "https://play.google.com/store/apps/details?id=com.taptico.fidgettoys"


func _init() -> void:
	var failed := 0
	failed += _expect("ios plugin missing opens the App Store review page", _missing("iOS"), "store", IOS_URL)
	failed += _expect("android plugin missing opens the Play review page", _missing("Android"), "store", ANDROID_URL)
	failed += _expect("desktop has no store listing to open", _missing("Windows"), "none", "")
	failed += _expect("ios explicit failure opens the App Store", _fail_after_start("iOS"), "store", IOS_URL)
	failed += _expect("android explicit failure opens Play", _fail_after_start("Android"), "store", ANDROID_URL)
	failed += _expect("timeout while waiting opens the store", _timeout_while_waiting("Android"), "store", ANDROID_URL)
	failed += _expect("timeout after submit does not cover the sheet", _timeout_after_submit("iOS"), "none", "")
	failed += _expect("finished flow is not treated as shown-or-failed", _finish_then_timeout("Android"), "none", "")
	failed += _expect("failure after submit still opens the store", _fail_after_submit("Android"), "store", ANDROID_URL)
	failed += _expect("a second failure does not open the store again", _double_failure("iOS"), "none", IOS_URL)
	_last_url = ReviewFallback.store_url_for("iOS")
	failed += _expect("settings rate row uses the iOS url directly", _last_url, IOS_URL, IOS_URL)
	_last_url = ReviewFallback.store_url_for("Android")
	failed += _expect("settings rate row uses the Play url directly", _last_url, ANDROID_URL, ANDROID_URL)
	_last_url = ReviewFallback.store_url_for("Windows")
	failed += _expect("settings rate row is empty off-device", _last_url, "", "")
	if ReviewFallback.TIMEOUT_SEC <= 0.0 or ReviewFallback.TIMEOUT_SEC > 8.0:
		push_error("review timeout should be short, got %s" % ReviewFallback.TIMEOUT_SEC)
		failed += 1
	if failed == 0:
		print("review fallback tests ok")
		quit(0)
	else:
		push_error("review fallback tests failed: %d" % failed)
		quit(1)


func _missing(os_name: String) -> String:
	var flow := ReviewFallback.new()
	flow.platform_name = os_name
	flow.plugin_ready = false
	var action := flow.begin()
	_last_url = flow.opened_url
	return action


func _fail_after_start(os_name: String) -> String:
	var flow := _started(os_name)
	var action := flow.note_failure()
	_last_url = flow.opened_url
	return action


func _timeout_while_waiting(os_name: String) -> String:
	var flow := _started(os_name)
	var action := flow.note_timeout()
	_last_url = flow.opened_url
	return action


func _timeout_after_submit(os_name: String) -> String:
	var flow := _started(os_name)
	flow.note_submitted()
	var action := flow.note_timeout()
	_last_url = flow.opened_url
	return action


func _finish_then_timeout(os_name: String) -> String:
	var flow := _started(os_name)
	flow.note_submitted()
	flow.note_finished()
	var action := flow.note_timeout()
	if action == "none":
		action = flow.note_failure()
	_last_url = flow.opened_url
	return action


func _fail_after_submit(os_name: String) -> String:
	var flow := _started(os_name)
	flow.note_submitted()
	var action := flow.note_failure()
	_last_url = flow.opened_url
	return action


func _double_failure(os_name: String) -> String:
	var flow := _started(os_name)
	var first := flow.note_failure()
	if first != "store" or flow.opened_url != IOS_URL:
		_last_url = flow.opened_url
		return first
	var action := flow.note_failure()
	_last_url = flow.opened_url
	return action


func _started(os_name: String) -> ReviewFallback:
	var flow := ReviewFallback.new()
	flow.platform_name = os_name
	flow.plugin_ready = true
	var action := flow.begin()
	if action != "native":
		push_error("%s should start native review, got %s" % [os_name, action])
	return flow


var _last_url := ""


func _expect(label: String, actual_action: String, expected_action: String, expected_url: String) -> int:
	if actual_action != expected_action or _last_url != expected_url:
		push_error("%s: action %s (want %s), url %s (want %s)" % [label, actual_action, expected_action, _last_url, expected_url])
		return 1
	return 0
