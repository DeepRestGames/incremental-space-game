extends HudCounter

## Cargo meter: how full the backpack is against the shared carrying capacity.
## Deliberately a total and not per-type - capacity is one limit across every
## resource, so the sum is the number that matters here.

## TODO: outside an expedition this used to show the stored total, i.e. ore and
## money added together, which stopped meaning anything once they became
## different resources. For now the widget just hides itself. The replacement
## is one MoneyCounter node per resource you want on screen - that script
## already takes a ResourceType, so it needs no new code, only new nodes.

## EF: for now I am just showing the icon and keyhint without number - 
## as a reminder for the player to open the inventory with tab

@onready var value: Label = $GridBag/Value
@onready var _key_hint: TextureRect = $GridBag/KeyHint

func _ready() -> void:
	hide()
	EventBus.update_HUD.connect(_refresh)
	_refresh()
	EventBus.hud_booted.connect(_appear)
	EventBus.ui_state_changed.connect(_update_key_hint)
	
	#show without amount in lobby
	if !GameManager.expedition_started:
		show()
		value.hide()


func _appear() -> void:
	fade_in()
	_refresh()

## No [TAB] badge at the processor: the bag is already open there.
## Transparent, not hidden, cus hiding it would shift the bag icon in the grid.
func _update_key_hint() -> void:
	_key_hint.modulate.a = 0.0 if GameManager.processor_open else 1.0


func _refresh() -> void:
	if not visible:
		return
	value.text = "%d/%d" % [GameManager.carried_total(), GameManager.get_max_player_resource()]
	
	var ratio: float = float(GameManager.carried_total()) / GameManager.get_max_player_resource()
	# Full = red, nearly full = yellow, otherwise the normal cyan.
	# Now uses inherited set color method
	if GameManager.expedition_started:
		if ratio >= 1:
			set_color(COLOR_CRITICAL)
		elif ratio >= 0.9:
			set_color(COLOR_LOW)
		else:
			set_color(COLOR_BRIGHT)
