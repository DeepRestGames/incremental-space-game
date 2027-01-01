extends Label

## Prompts for every interactable area the player currently stands in, in entry
## order. Overlapping areas are handled by letting the most recent one win, and by
## only removing the prompt that actually left.
var _active: Array[String] = []
@onready var key_hint: TextureRect = $"../KeyHint"


func _ready() -> void:
	const end_expedition_text: String = "End expedition"
	EventBus.player_enter_expedition_return_area.connect(_push.bind(end_expedition_text))
	EventBus.player_exit_expedition_return_area.connect(_pop.bind(end_expedition_text))

	const descend_text: String = "Descend (deposit cargo & recover oxygen)"
	EventBus.player_enter_descent_area.connect(_push.bind(descend_text))
	EventBus.player_exit_descent_area.connect(_pop.bind(descend_text))

	EventBus.ui_state_changed.connect(_refresh)

	_refresh()


func _push(prompt: String) -> void:
	if not _active.has(prompt):
		_active.append(prompt)
	_refresh()


func _pop(prompt: String) -> void:
	_active.erase(prompt)
	_refresh()


## Single place that decides whether a prompt is on screen and what it says.
func _refresh() -> void:
	if _active.is_empty() or GameManager.is_world_obscured():
		hide()
		key_hint.visible = visible
		return
	text = _active.back()
	show()
	key_hint.visible = visible
