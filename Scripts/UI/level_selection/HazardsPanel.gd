class_name HazardsPanel
extends PanelContainer

## The red panel: square hazard icons for a planet, with details on hover.

signal hazard_hovered(anchor: Control, title: String, desc: String)
signal hazard_unhovered

const SLOT_SCENE := preload("res://Scenes/UI/inventory/ResourceSlot.tscn")

## Shown for numeric hazards like faster oxygen drain.
@export var oxygen_icon: Texture2D


func show_level(level: LevelData, depth: int = 0) -> void:
	for child in %Rows.get_children():
		%Rows.remove_child(child)
		child.queue_free()
	var info := LevelPreview.read(level, depth)
	var oxy: float = info["oxygen_multiplier"]
	if oxy > 1.0:
		_add_slot(oxygen_icon, "x%.1f" % oxy, "High Oxygen Drain", "Oxygen drains x%.1f faster here." % oxy)
	for c in info["conditions"]:
		_add_slot(c.icon, "", c.title, c.description)
	visible = %Rows.get_child_count() > 0


func _add_slot(icon: Texture2D, badge: String, title: String, desc: String) -> void:
	var slot: ResourceSlot = SLOT_SCENE.instantiate()
	slot.theme_type_variation = &"SlotDanger"
	%Rows.add_child(slot)
	slot.show_texture(icon, badge)
	slot.mouse_entered.connect(func(): hazard_hovered.emit(slot, title, desc))
	slot.mouse_exited.connect(func(): hazard_unhovered.emit())
