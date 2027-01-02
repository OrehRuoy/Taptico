extends RefCounted
## Store listing URLs for Settings > Rate. The automatic review prompt does not
## open these pages if the native sheet is unavailable or fails.

const IOS_WRITE_REVIEW_URL := "https://apps.apple.com/app/id6803560086?action=write-review"
const ANDROID_WRITE_REVIEW_URL := "https://play.google.com/store/apps/details?id=com.taptico.fidgettoys"


static func store_url_for(os_name: String) -> String:
	if os_name == "iOS":
		return IOS_WRITE_REVIEW_URL
	if os_name == "Android":
		return ANDROID_WRITE_REVIEW_URL
	return ""
