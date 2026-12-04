extends BoxContainer


@onready var pct_label: Label = $HBoxContainer/Value
@onready var texture_rect: TextureRect = $HBoxContainer/BombIcon
@export var key_hint: Label
const COLOR_BRIGHT: Color = Color(0.051, 0.949, 0.949)
const COLOR_BRIGHT_OFF: Color = Color(0.051, 0.949, 0.949, 0.5)

var hud_on: bool = false

func _ready() -> void:
	hud_on = false
	hide()
	key_hint.visible = visible
	
	EventBus.update_bomb_HUD.connect(on_update_bomb)
	EventBus.hud_booted.connect(_appear)
	
	_refresh()

			
			
	#EventBus.expedition_started.connect(on_expedition_started)

func _appear() -> void:
	hud_on = true
	_refresh()
	

func _refresh() -> void:
	if GameManager.expedition_started:
		# Query starting values if already running in a debug scene
		var player = GameManager.player
		if player and "current_bombs" in player:
			on_update_bomb(player.current_bombs, player.max_bombs)


func on_update_bomb(current: int, max_val: int) -> void:
	if max_val <= 0:
		hide()
		key_hint.visible = visible
		return
		
	if GameManager.expedition_started and hud_on:
		show()
		key_hint.visible = visible
		if pct_label:
			pct_label.text = "%d/%d" % [current, max_val]
			if current == 0:
				modulate = COLOR_BRIGHT_OFF
			else:
				modulate = COLOR_BRIGHT
			key_hint.modulate = modulate
				
	else:
		hide()
		key_hint.visible = visible


#func on_expedition_started() -> void:
	#hide()
