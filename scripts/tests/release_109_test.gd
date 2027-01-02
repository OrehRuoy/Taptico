extends Node
## Headless checks for Taptico 1.0.9 copy, review timing, and Settings feedback.
##   Godot --headless --path . res://scripts/tests/release_109.tscn

const ReviewPromptScript := preload("res://scripts/services/review_prompt.gd")
const FeedbackOverlay := preload("res://scripts/ui/feedback_overlay.gd")
const ReviewFallback := preload("res://scripts/services/review_fallback.gd")

var _failed := 0


func _ready() -> void:
	_check_csv()
	_check_no_enjoy_card()
	_check_review_once()
	_check_rate_urls()
	await _check_feedback()
	if _failed == 0:
		print("release 1.0.9 tests ok")
		get_tree().quit(0)
	else:
		push_error("release 1.0.9 tests failed: %d" % _failed)
		get_tree().quit(1)


func _check(label: String, ok: bool) -> void:
	if ok:
		return
	push_error(label)
	_failed += 1


func _csv_map() -> Dictionary:
	var text := FileAccess.get_file_as_string("res://translations/taptico.csv")
	var lines := text.split("\n")
	var header := _csv_fields(lines[0])
	var out := {}
	for i in range(1, lines.size()):
		var line := str(lines[i]).strip_edges()
		if line.is_empty():
			continue
		var cols := _csv_fields(line)
		if cols.is_empty():
			continue
		var row := {}
		for c in range(1, mini(cols.size(), header.size())):
			row[str(header[c])] = str(cols[c])
		out[str(cols[0])] = row
	return out


func _csv_fields(line: String) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	var quoted := false
	var raw := line.replace("\r", "")
	var i := 0
	while i < raw.length():
		var ch := raw[i]
		if quoted:
			if ch == "\"":
				if i + 1 < raw.length() and raw[i + 1] == "\"":
					cur += "\""
					i += 2
					continue
				quoted = false
			else:
				cur += ch
		elif ch == "\"":
			quoted = true
		elif ch == ",":
			out.append(cur)
			cur = ""
		else:
			cur += ch
		i += 1
	out.append(cur)
	return out


func _check_csv() -> void:
	var rows := _csv_map()
	var locales := ["en", "de", "fr", "es", "pt_BR", "it", "ja", "ko", "zh_TW"]
	_check("PAYWALL_HEADLINE English", str(rows.get("PAYWALL_HEADLINE", {}).get("en", "")) == "Lifetime Unlock")
	_check("PAYWALL_BUY English", str(rows.get("PAYWALL_BUY", {}).get("en", "")) == "Unlock Everything")
	_check("PAYWALL_OWNED English", str(rows.get("PAYWALL_OWNED", {}).get("en", "")) == "You already own the Lifetime Unlock")
	_check("PAYWALL_ONETIME English", str(rows.get("PAYWALL_ONETIME", {}).get("en", "")) == "One-time purchase. No subscription.")
	_check("NUDGE_TITLE English", str(rows.get("NUDGE_TITLE", {}).get("en", "")) == "These four are free")
	_check("NUDGE_BODY mentions bubble wrap", str(rows.get("NUDGE_BODY", {}).get("en", "")).contains("bubble wrap"))
	_check("SETTINGS_FEEDBACK English", str(rows.get("SETTINGS_FEEDBACK", {}).get("en", "")) == "Send feedback")
	for key in ["PAYWALL_HEADLINE", "PAYWALL_BUY", "PAYWALL_OWNED", "PAYWALL_ONETIME", "NUDGE_TITLE", "NUDGE_BODY", "SETTINGS_FEEDBACK"]:
		var row: Dictionary = rows.get(key, {})
		for loc in locales:
			var value := str(row.get(loc, "")).strip_edges()
			_check("%s has %s" % [key, loc], not value.is_empty())
	var nudge_en := str(rows.get("NUDGE_TITLE", {}).get("en", "")).to_lower()
	_check("nudge title is not three", not nudge_en.contains("three"))
	for loc in locales:
		var title := str(rows.get("NUDGE_TITLE", {}).get(loc, "")).to_lower()
		_check("nudge %s is not three" % loc, not title.contains("three") and not title.contains("drei") and not title.contains("trois"))


func _check_no_enjoy_card() -> void:
	_check("enjoy overlay script removed", not FileAccess.file_exists("res://scripts/ui/enjoy_overlay.gd"))
	_check("enjoy prompt script removed", not FileAccess.file_exists("res://scripts/services/enjoy_prompt.gd"))
	var main := FileAccess.get_file_as_string("res://scenes/main/Main.tscn")
	_check("Main scene has no Enjoy node", not main.contains("[node name=\"Enjoy\""))
	_check("Main scene has no enjoy overlay script", not main.contains("enjoy_overlay.gd"))
	var carousel := FileAccess.get_file_as_string("res://scripts/ui/module_carousel.gd")
	_check("carousel does not present Enjoying card", not carousel.contains("enjoy_overlay"))
	_check("carousel requests native review", carousel.contains("IAPManager.request_review()"))
	var settings := FileAccess.get_file_as_string("res://scripts/ui/settings_overlay.gd")
	_check("settings has Send feedback", settings.contains("SETTINGS_FEEDBACK"))
	_check("settings has no enjoy preview", not settings.contains("Preview enjoy prompt"))
	var project := FileAccess.get_file_as_string("res://project.godot")
	_check("ReviewPrompt autoload", project.contains("ReviewPrompt="))
	_check("EnjoyPrompt autoload removed", not project.contains("EnjoyPrompt="))
	_check("version is 1.0.9", project.contains("config/version=\"1.0.9\""))


func _check_review_once() -> void:
	var prompt: Node = ReviewPromptScript.new()
	prompt.unique_days = PackedStringArray(["2026-12-30", "2026-12-31"])
	prompt.requested_version = ""
	_check("second unique day does not request review", not prompt.should_request())
	prompt.unique_days.append("2027-01-01")
	_check("third unique day requests review", prompt.should_request())
	prompt.mark_requested()
	_check("review is not requested again for this version", not prompt.should_request())
	_check("review log exists", FileAccess.file_exists("user://review_log.cfg"))
	var line := FileAccess.get_file_as_string("user://review_log.cfg").strip_edges()
	_check("review log is one line with date and version", line.contains(prompt.today_stamp()) and line.contains(prompt.app_version()) and not line.contains("\n"))
	prompt.free()


func _check_rate_urls() -> void:
	_check("iOS Rate URL", ReviewFallback.store_url_for("iOS") == "https://apps.apple.com/app/id6803560086?action=write-review")
	_check("Android Rate URL", ReviewFallback.store_url_for("Android") == "https://play.google.com/store/apps/details?id=com.taptico.fidgettoys")
	var settings := FileAccess.get_file_as_string("res://scripts/ui/settings_overlay.gd")
	_check("Settings Rate still opens store_url_for", settings.contains("store_url_for"))


func _check_feedback() -> void:
	_check("feedback overlay script loads", FeedbackOverlay != null)
	_check("ReviewPrompt autoload is present", get_node_or_null("/root/ReviewPrompt") != null)
	if FeedbackOverlay == null:
		return
	var overlay: Control = FeedbackOverlay.new()
	add_child(overlay)
	await get_tree().process_frame
	FeedbackOverlay.capture_only = true
	FeedbackOverlay.last_payload = {}
	await overlay.present()
	await get_tree().process_frame
	overlay._feedback.text = "The zipper sound is lovely."
	overlay._email.text = ""
	overlay._on_send()
	_check("feedback send captured a payload", not FeedbackOverlay.last_payload.is_empty())
	_check("feedback subject stays Taptico feedback", str(FeedbackOverlay.last_payload.get("subject", "")) == "Taptico feedback")
	_check("feedback message includes the note", str(FeedbackOverlay.last_payload.get("message", "")).contains("zipper sound"))
	FeedbackOverlay.capture_only = false
	overlay.queue_free()
