extends Control


func _on_continue_button_pressed() -> void:
	# Placeholder
	pass


func _on_new_game_button_pressed() -> void:
	GameManager.expedition_started = false
	GameManager.skill_tree_open = false
	GameManager.level_select_open = false
	TransitionManager.change_scene(GameManager.LOBBY_SCENE_PATH)


func _on_quit_button_pressed() -> void:
	# Quit
	get_tree().quit()
