extends RefCounted
## Decides when Yes on the Enjoying card should open the store listing.
## Play and StoreKit never say the sheet was shown, so this does not wait for that.
## It opens the listing on an explicit failure, or on a short timeout while the
## request is still unanswered. Once the native call is submitted, the timeout
## stops so a visible sheet is not covered by the store.

const IOS_WRITE_REVIEW_URL := "https://apps.apple.com/app/id6803560086?action=write-review"
const ANDROID_WRITE_REVIEW_URL := "https://play.google.com/store/apps/details?id=com.taptico.fidgettoys"
## Long enough for Play to return review info, short of the purchase timeout.
const TIMEOUT_SEC := 4.0

var platform_name: String = ""
var plugin_ready: bool = false
## idle → waiting → submitted → done. "done" is also set when the listing opens.
var phase: String = "idle"
var opened_url: String = ""


static func store_url_for(os_name: String) -> String:
	if os_name == "iOS":
		return IOS_WRITE_REVIEW_URL
	if os_name == "Android":
		return ANDROID_WRITE_REVIEW_URL
	return ""


func store_url() -> String:
	return store_url_for(platform_name)


## "native" starts the in-app API. "store" opens the listing now. "none" does neither.
func begin() -> String:
	phase = "idle"
	opened_url = ""
	if not plugin_ready:
		return _open_store()
	phase = "waiting"
	return "native"


## The native request was handed off. Timeout no longer applies.
## An explicit failure can still open the listing.
func note_submitted() -> void:
	if phase == "waiting":
		phase = "submitted"


## Plugin or Play/StoreKit reported that the flow failed.
func note_failure() -> String:
	if phase == "done":
		return "none"
	return _open_store()


## The API finished without an error. That is not a "shown" signal.
func note_finished() -> void:
	if phase == "done":
		return
	phase = "done"


func note_timeout() -> String:
	if phase != "waiting":
		return "none"
	return _open_store()


func _open_store() -> String:
	phase = "done"
	var url := store_url()
	if url.is_empty():
		return "none"
	opened_url = url
	return "store"
