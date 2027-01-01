class_name InputIcons
## The one place that knows which picture stands for which key.
## Write {rmb} in a text, then pass the text through add_icons().

const FOLDER := "res://Assets/UI/input_prompts/input_prompt_%s.png"
const KEYS: Array[String] = ["lmb", "rmb", "space", "tab", "e", "w", "a", "s", "d"]


## BBCode: only works in a RichTextLabel with bbcode_enabled on.
static func add_icons(text: String) -> String:
	for key in KEYS:
		text = text.replace("{%s}" % key, "[img]%s[/img]" % (FOLDER % key))
	return text
