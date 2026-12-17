class_name LevelCondition
extends Resource

## A hazard shown in the level select's red panel.

@export var icon: Texture2D
# TODO: obv enrico se non ti piace il titolo toglilo
@export var title: String
@export_multiline var description: String = ""

## Override in subclasses that run gameplay logic during the level.
func create_runner() -> Node:
	return null
