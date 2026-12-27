class_name LevelModifiers
extends Node

const PATH := ^"Objects/Modifiers"
## Level-specific modifiers and roleplay conditions.

## The layer's file, set on the root of the planet scene: hazards live there.
@onready var data: LayerData = (owner as BaseLevel).data

#region lighting
## Ambient light of this level. White = fully lit (surface); darker = deeper layers.
@export var ambient_color: Color = Color.WHITE


func _ready() -> void:
	if data:
		for condition in data.conditions:
			var runner := condition.create_runner() if condition else null
			if runner:
				add_child(runner)
	if not is_dark():
		return
	# Tints every CanvasItem on the main canvas: background, rocks, player, ship.
	# The HUD lives on its own CanvasLayer, so it stays bright.
	var darkness := CanvasModulate.new()
	darkness.color = ambient_color
	add_child(darkness)


func is_dark() -> bool:
	return ambient_color != Color.WHITE
#endregion

func get_oxygen_drain_multiplier() -> float:
	return data.drain_rate_multiplier if data else 1.0

## Finds the modifiers of `level` (a scene root). Null if it has none, e.g. the Lobby.
static func of(level: Node) -> LevelModifiers:
	if level == null:
		return null
	return level.get_node_or_null(PATH) as LevelModifiers
	
