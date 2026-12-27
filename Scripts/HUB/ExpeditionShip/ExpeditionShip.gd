class_name ExpeditionShip
extends Area2D


@export var custom_texture: Texture2D
@export var ship_modulate: Color = Color(1.0, 1.0, 1.0, 1.0)

var player_in_area: bool = false


func _ready() -> void:
	modulate = ship_modulate
	if custom_texture:
		%ExpeditionShipBodySprite.texture = custom_texture

## A fresh press only
func _unhandled_input(event: InputEvent) -> void:
	if player_in_area and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_ask_to_leave()

func _ask_to_leave() -> void:
	var popup: ConfirmationPopup = GameManager.player.get_node_or_null("HUD/ConfirmationPopup")
	if popup:
		popup.open()
	else:
		GameManager.end_expedition()

## Only on expeditions: in the base, the ship's menu opens and closes through the
## body_entered / body_exited connections in Lobby.tscn.
func _on_body_entered(body: Node2D) -> void:
	if body is Player and GameManager.expedition_started:
		player_in_area = true
		body.inside_interactable_area = true
		EventBus.player_enter_expedition_return_area.emit()

func _on_body_exited(body: Node2D) -> void:
	if body is Player and player_in_area:
		player_in_area = false
		body.inside_interactable_area = false
		EventBus.player_exit_expedition_return_area.emit()

func is_on_screen() -> bool:
	return %OnScreenNotifier.is_on_screen()
