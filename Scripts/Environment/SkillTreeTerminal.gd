extends Area2D

## Skill Tree Terminal Interactable
## Opens the Skill Tree Upgrade scene when the player is nearby and presses E.

var player_in_area: bool = false

## A fresh press only
func _unhandled_input(event: InputEvent) -> void:
	if player_in_area and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		check_interaction()


func check_interaction() -> void:
	if player_in_area:
		var ui = get_tree().current_scene.get_node_or_null("CanvasLayer/SkillTree")
		if ui:
			if ui.visible:
				ui.close()
			else:
				ui.open()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		player_in_area = true
		if "inside_interactable_area" in body:
			body.inside_interactable_area = true
		EventBus.player_enter_skill_terminal_area.emit()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player"):
		player_in_area = false
		if "inside_interactable_area" in body:
			body.inside_interactable_area = false
		EventBus.player_exit_skill_terminal_area.emit()

		# Close the Skill Tree if the player flies away
		var ui = get_tree().current_scene.get_node_or_null("CanvasLayer/SkillTree")
		if ui and ui.visible:
			ui.close()
