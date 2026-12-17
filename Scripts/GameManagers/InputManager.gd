extends Node

## True while the mine button is held AND the press landed in the world.
## A click that a UI control took (inventory slot, [TAB] hint, X button) never reaches
## _unhandled_input, so it can't start mining.
var is_mining: bool = false


func _process(_delta: float) -> void:
	# Polled, not event-based: a release that happens during a pause is never missed.
	if is_mining and not Input.is_action_pressed("mine"):
		is_mining = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mine"):
		is_mining = true
	var movement_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	EventBus.player_movement.emit(movement_direction)
