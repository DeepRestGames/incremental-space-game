@tool
extends EditorPlugin

## Adds a "Pick Parent" button to the 2D toolbar whenever a SkillNode is selected.
## Click it, then click the target SkillNode directly in the 2D canvas to assign `parent_node`.

var _selected: SkillNode
var _pick_btn: Button


func _enter_tree() -> void:
	_pick_btn = Button.new()
	_pick_btn.text = "Pick Parent"
	_pick_btn.toggle_mode = true
	_pick_btn.visible = false
	_pick_btn.tooltip_text = "Click a SkillNode in the 2D view to set it as parent_node (RMB / Esc cancels)."
	add_control_to_container(CONTAINER_CANVAS_EDITOR_MENU, _pick_btn)


func _exit_tree() -> void:
	if _pick_btn:
		remove_control_from_container(CONTAINER_CANVAS_EDITOR_MENU, _pick_btn)
		_pick_btn.queue_free()


func _handles(object: Object) -> bool:
	return object is SkillNode


func _edit(object: Object) -> void:
	_selected = object as SkillNode
	_pick_btn.button_pressed = false
	_pick_btn.visible = _selected != null


func _make_visible(visible: bool) -> void:
	if not visible:
		_pick_btn.button_pressed = false
		_pick_btn.visible = false


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if not _selected or not _pick_btn.button_pressed:
		return false

	# Esc or Right-Click cancels pick mode without changing selection.
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_pick_btn.button_pressed = false
		return true

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_pick_btn.button_pressed = false
			return true
		if event.button_index == MOUSE_BUTTON_LEFT:
			var target := _find_skill_node_at(event.position)
			if target and target != _selected and not _would_cycle(target):
				_assign_parent(target)
			_pick_btn.button_pressed = false
			return true  # swallow click so 2D editor keeps `_selected` selected

	return false


func _find_skill_node_at(viewport_pos: Vector2) -> SkillNode:
	var tree := _selected.get_skill_tree()
	if not tree:
		return null
	# Undo the 2D editor's pan & zoom once → click position in scene coordinates.
	var world_pos: Vector2 = tree.get_viewport().global_canvas_transform.affine_inverse() * viewport_pos
	for node: SkillNode in tree.get_all_skill_nodes():
		# Convert scene coordinates into each node's local rect → hit test.
		var local_pos: Vector2 = node.get_global_transform().affine_inverse() * world_pos
		if Rect2(Vector2.ZERO, node.size).has_point(local_pos):
			return node
	return null


func _would_cycle(candidate: SkillNode) -> bool:
	# Walk up from `candidate`: if we hit `_selected`, linking would form an infinite loop.
	var cur := candidate
	while cur != null:
		if cur == _selected:
			return true
		cur = cur.parent_node
	return false


func _assign_parent(target: SkillNode) -> void:
	var ur := get_undo_redo()
	ur.create_action("Set SkillNode Parent")
	ur.add_do_property(_selected, &"parent_node", target)
	ur.add_undo_property(_selected, &"parent_node", _selected.parent_node)
	var tree := _selected.get_skill_tree()
	if tree:
		ur.add_do_method(tree, &"queue_redraw")
		ur.add_undo_method(tree, &"queue_redraw")
	ur.commit_action()
