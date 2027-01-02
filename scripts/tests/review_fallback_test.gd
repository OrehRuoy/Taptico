extends SceneTree
## Headless checks for Settings Rate URLs and the silent native review path.
##   Godot --headless --path . --script res://scripts/tests/review_fallback_test.gd

const ReviewFallback := preload("res://scripts/services/review_fallback.gd")

const IOS_URL := "https://apps.apple.com/app/id6803560086?action=write-review"
const ANDROID_URL := "https://play.google.com/store/apps/details?id=com.taptico.fidgettoys"


func _init() -> void:
	var failed := 0
	failed += _expect_url("settings rate row uses the iOS url directly", ReviewFallback.store_url_for("iOS"), IOS_URL)
	failed += _expect_url("settings rate row uses the Play url directly", ReviewFallback.store_url_for("Android"), ANDROID_URL)
	failed += _expect_url("settings rate row is empty off-device", ReviewFallback.store_url_for("Windows"), "")
	var src := FileAccess.get_file_as_string("res://scripts/services/iap_manager.gd")
	if src.contains("_open_store_review") or src.contains("shell_open"):
		push_error("automatic review must not open the store page")
		failed += 1
	if src.contains("store_url_for"):
		push_error("IAPManager should not open Settings Rate URLs")
		failed += 1
	if failed == 0:
		print("review fallback tests ok")
		quit(0)
	else:
		push_error("review fallback tests failed: %d" % failed)
		quit(1)


func _expect_url(label: String, actual: String, expected: String) -> int:
	if actual != expected:
		push_error("%s: %s (want %s)" % [label, actual, expected])
		return 1
	return 0
