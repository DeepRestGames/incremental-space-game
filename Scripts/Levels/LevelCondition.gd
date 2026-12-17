class_name LevelCondition
extends Resource

## A hazard shown in the level select's red panel.

@export var icon: Texture2D
@export var title: String

## Override in subclasses that run gameplay logic during the level.
func create_runner() -> Node:
	return null
