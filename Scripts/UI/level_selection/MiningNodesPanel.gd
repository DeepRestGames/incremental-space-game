class_name MiningNodesPanel
extends PanelContainer

signal rock_hovered(anchor: Control, drops: Array)
signal rock_unhovered

## "Mining Nodes": one card per rock the planet spawns. The data comes from
## LevelPreview; this panel only draws it.

const ROCK_CARD := preload("res://Scenes/UI/level_selection/RockCard.tscn")


func show_level(level: LevelData, depth: int = 0) -> void:
	for child in %Cards.get_children():
		%Cards.remove_child(child)
		child.queue_free()
	for rock in LevelPreview.read(level, depth)["rocks"]:
		var card: RockCard = ROCK_CARD.instantiate()
		%Cards.add_child(card)
		card.setup(rock)
		# Relay the card's hover straight out: signal → signal, no wrapper needed.
		card.hovered.connect(rock_hovered.emit)
		card.unhovered.connect(rock_unhovered.emit)
