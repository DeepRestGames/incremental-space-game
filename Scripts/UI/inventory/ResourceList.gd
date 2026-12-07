class_name ResourceList
extends GridContainer

const SLOT := preload("res://Scenes/UI/inventory/ResourceSlot.tscn")
signal slot_hovered(type: ResourceType, slot: Control)
signal slot_unhovered

## Rebuilds the list from `amounts`, in ResourceDB.ALL order.
## `filter` gets (type, amount) and returns true to show that slot.
func show_resources(amounts: Dictionary, filter: Callable, format: Callable = Callable()) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	for t in ResourceDB.ALL:
		var amount: int = amounts.get(t.id, 0)
		if not filter.call(t, amount):
			continue
		var slot: ResourceSlot = SLOT.instantiate()
		add_child(slot)
		slot.setup(t, format.call(t, amount) if format.is_valid() else ResourceDB.format_amount(amount))
		slot.mouse_entered.connect(func(): slot_hovered.emit(t, slot))
		slot.mouse_exited.connect(func(): slot_unhovered.emit())
