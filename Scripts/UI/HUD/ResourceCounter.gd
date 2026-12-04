extends BoxContainer

## Cargo meter: how full the backpack is against the shared carrying capacity.
## Deliberately a total and not per-type - capacity is one limit across every
## resource, so the sum is the number that matters here.

## TODO: outside an expedition this used to show stored_total(), i.e. ore and
## money added together, which stopped meaning anything once they became
## different resources. For now the widget just hides itself. The replacement
## is one MoneyCounter node per resource you want on screen - that script
## already takes a ResourceType, so it needs no new code, only new nodes.

@onready var value: Label = $HBoxContainer/Value
@export var key_hint: Label
const COLOR_BRIGHT: Color = Color(0.05, 0.95, 0.95, 1.0)
const COLOR_BRIGHT_OFF: Color = Color(0.05, 0.95, 0.95, 0.5)
const COLOR_LOW: Color = Color(0.949, 0.8, 0.051, 1.0)
const COLOR_CRITICAL: Color = Color(0.933, 0.169, 0.345, 1.0)

func _ready() -> void:
	hide()
	EventBus.update_HUD.connect(_refresh)
	_refresh()
	EventBus.hud_booted.connect(_appear)


func _appear() -> void:
	show()
	_refresh()


func _refresh() -> void:
#	visible = GameManager.expedition_started
	key_hint.visible = visible
	if not visible:
		return
	value.text = "%d/%d" % [GameManager.carried_total(), GameManager.get_max_player_resource()]
	
	var ratio: float = float(GameManager.carried_total()) / GameManager.get_max_player_resource()
	if ratio >= 1:
		modulate = COLOR_CRITICAL
	elif ratio >= 0.9:
		modulate = COLOR_LOW
	else:
		modulate = COLOR_BRIGHT
	key_hint.modulate = modulate
