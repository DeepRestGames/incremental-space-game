@tool
@icon ("res://addons/at-icons/control/triangle.svg")
class_name SkillNode
extends Control

@export var skill_id: String = ""
## Icon shown inside this node. Leave empty to keep the default icon from the
## SkillNode scene. Updates live in the editor.
@export var icon: Texture2D
#set(value):
#icon = value
#_apply_icon()
var locked_icon: Texture2D = load("res://Assets/UI/skill tree/skill icons/LockBig.svg")
const COLOR_BRIGHT: Color = Color(0.051, 0.949, 0.949)
const COLOR_BRIGHT_OFF: Color = Color(0.051, 0.949, 0.949, 0.5)
const COLOR_LOCKED: Color = Color(0.18, 0.35, 0.61, 1.0)
const COLOR_DARK: Color = Color(0.08, 0.16, 0.28, 1.0)

@export var parent_node: SkillNode
@export var is_connector: bool = false

## Turns skill_id into a dropdown of the skills no other node in this tree uses
## yet (plus this node's own), so a typo or a duplicate can't happen.
## Editor-only: it runs because this script is @tool.
func _validate_property(property: Dictionary) -> void:
	if property.name != "skill_id":
		return
	var taken: Array[String] = []
	if get_parent():
		for sibling in get_parent().get_children():
			if sibling != self and sibling is SkillNode:
				taken.append(sibling.skill_id)
	var options: Array[String] = [""]  # first entry: no skill (connectors)
	for id in SkillDB.DATABASE:
		if id == skill_id or not taken.has(id):
			options.append(id)
	property.hint = PROPERTY_HINT_ENUM
	property.hint_string = ",".join(options)

var width: int = 6

@onready var background: TextureRect = $BackgroundFill
@onready var border: TextureRect = $Border
@onready var skill_icon: TextureRect = $SkillIcon
@onready var progress_bar_background: TextureRect = $ProgressBarBackground
@onready var radial_progress_bar: TextureRect = $RadialProgressBar
@onready var glow: TextureRect = $Glow
#@onready var too_expensive_overlay: Panel = $TooExpensiveOverlay
@onready var star_button: TextureButton = get_node_or_null("%StarButton")


func _ready() -> void:

	# Add to SkillNodes group to allow dependency traversal
	add_to_group("SkillNodes")

	if is_connector:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if background:
			background.mouse_filter = Control.MOUSE_FILTER_IGNORE
			background.visible = Engine.is_editor_hint()
		if skill_icon:
			skill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			skill_icon.visible = false
		if Engine.is_editor_hint():
			modulate.a = 0.4
	else:
		# Enforce mouse filters so parent receives hover/input and tooltips work
		mouse_filter = Control.MOUSE_FILTER_STOP
		if background:
			background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if skill_icon:
			skill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Connect hover signals
	if not Engine.is_editor_hint() and not is_connector:
		if not mouse_entered.is_connected(_on_mouse_entered):
			mouse_entered.connect(_on_mouse_entered)
		if not mouse_exited.is_connected(_on_mouse_exited):
			mouse_exited.connect(_on_mouse_exited)

		# Refresh the affordability outline whenever money changes
		EventBus.update_HUD.connect(update_appearance)
		
		if star_button:
			star_button.pivot_offset = star_button.size * 0.5
			star_button.pressed.connect(func():
				GameManager.toggle_starred_skill(skill_id)
				var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_property(star_button, "scale", Vector2(1.35, 1.35), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(star_button, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			)
			star_button.mouse_entered.connect(func(): create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(star_button, "scale", Vector2(1.18, 1.18), 0.1))
			star_button.mouse_exited.connect(func(): create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(star_button, "scale", Vector2.ONE, 0.1))
		EventBus.starred_skill_changed.connect(func(_id): _update_star())
		
		# Endless sine "breathing". 
		# The skill tree is PROCESS_MODE_ALWAYS, so it keeps pulsing while the game is paused.
		var pulse := create_tween().set_loops()
		pulse.tween_property(glow, "scale", Vector2.ONE * 1.15, 0.9) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(glow, "scale", Vector2.ONE * 0.9, 0.9) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_apply_icon()
	update_appearance()


## Pushes the exported icon onto the child TextureRect. Safe to call before the
## node is ready (it re-applies in _ready).
func _apply_icon() -> void:
	var icon_rect: TextureRect = skill_icon if skill_icon else get_node_or_null("SkillIcon")
	if icon_rect and icon:
		icon_rect.texture = icon


func _on_mouse_entered() -> void:
	if is_connector or is_locked():
		return
	var skill_tree = get_skill_tree()
	if skill_tree and skill_tree.has_method("display_skill_info"):
		skill_tree.display_skill_info(skill_id)


func _on_mouse_exited() -> void:
	if is_connector:
		return
	var skill_tree = get_skill_tree()
	if skill_tree and skill_tree.has_method("clear_skill_info"):
		skill_tree.clear_skill_info()


func _gui_input(event: InputEvent) -> void:
	if is_connector:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			add_point()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_ask_refund()


func _ask_refund() -> void:
	if not can_remove_point():
		return
	# Rows this skill gives. 0 for every other skill, so they never trigger the warning.
	var effect: Dictionary = SkillDB.DATABASE[skill_id]["effects"].get("processor_slots", {})
	var slots_left: int = ProcessorManager.unlocked_slots() - int(effect.get("value", 0))
	get_skill_tree().request_refund(slots_left, remove_point)


func get_skill_tree() -> Node:
	var current = get_parent()
	while current != null:
		if current.has_method("get_all_skill_nodes"):
			return current
		current = current.get_parent()
	return null


func get_nearest_standard_ancestor() -> SkillNode:
	var current = parent_node
	while current != null:
		if not current.is_connector:
			return current
		current = current.parent_node
	return null


func get_child_standard_descendants() -> Array[SkillNode]:
	var result: Array[SkillNode] = []
	var tree = get_skill_tree()
	if not tree:
		return result
	for child in tree.get_all_skill_nodes():
		if child is SkillNode and child.parent_node == self:
			if tree.has_method("get_nearest_standard_descendants"):
				result.append_array(tree.get_nearest_standard_descendants(child))
	return result


func can_add_point() -> bool:
	if is_connector:
		return false
	var ancestor = get_nearest_standard_ancestor()
	if ancestor != null:
		# Can only add points if standard ancestor has at least 1 point
		if Engine.is_editor_hint():
			return false
		return GameManager.get_skill_points(ancestor.skill_id) > 0
	return true


func can_remove_point() -> bool:
	if is_connector:
		return false
	var current_pts = GameManager.get_skill_points(skill_id)
	# If removing the last point (going to 0), ensure no standard descendant of child paths is active
	if current_pts <= 0:
		return false
	if current_pts == 1:
		# Per il nodo centrale
		if parent_node == null:
			return false
		var descendants = get_child_standard_descendants()
		for desc in descendants:
			if GameManager.get_skill_points(desc.skill_id) > 0:
				return false
	return true
	
## No points yet and the skill before it isn't bought: shown as a lock only,
## with no tooltip and no buying.
func is_locked() -> bool:
	return GameManager.get_skill_points(skill_id) == 0 and not can_add_point()

## "Fog of war": a locked skill whose parent skill is ALSO locked stays hidden,
## so the tree shows what's bought, what's reachable, and one locked step beyond.
## Connectors (line bends) are fogged when every skill they lead to is fogged.
func is_fogged() -> bool:
	if is_connector:
		var tree := get_skill_tree()
		if tree == null:
			return false
		for desc in tree.get_nearest_standard_descendants(self):
			if not desc.is_fogged():
				return false
		return true
	var ancestor := get_nearest_standard_ancestor()
	return is_locked() and ancestor != null and ancestor.is_locked()


func add_point() -> void:
	if is_connector or skill_id == "":
		return

	var max_points = GameManager.get_skill_max_levels(skill_id)
	var current_points = GameManager.get_skill_points(skill_id)

	if current_points < max_points and can_add_point():
		var cost := GameManager.get_skill_cost(skill_id)
		if not GameManager.spend(cost):
			return
		GameManager.set_skill_points(skill_id, current_points + 1)

		# Update all nodes in tree to refresh line drawings and lock states
		var all_nodes = get_tree().get_nodes_in_group("SkillNodes")
		for node in all_nodes:
			node.update_appearance()

		# Refresh the parent tree drawing and hover detail panel in real time
		var skill_tree = get_skill_tree()
		if skill_tree:
			skill_tree.queue_redraw()
			if skill_tree.has_method("display_skill_info"):
				skill_tree.display_skill_info(skill_id)


func remove_point() -> void:
	if is_connector or skill_id == "":
		return

	var current_points = GameManager.get_skill_points(skill_id)
	if can_remove_point():
		GameManager.set_skill_points(skill_id, current_points - 1)
		# TODO: MAKE MORE GENERIC
		GameManager.grant(GameManager.get_skill_cost(skill_id))

		# Update all nodes in tree to refresh line drawings and lock states
		var all_nodes = get_tree().get_nodes_in_group("SkillNodes")
		for node in all_nodes:
			node.update_appearance()

		# Refresh the parent tree drawing and hover detail panel in real time
		var skill_tree = get_skill_tree()
		if skill_tree:
			skill_tree.queue_redraw()
			if skill_tree.has_method("display_skill_info"):
				skill_tree.display_skill_info(skill_id)


## True when this skill is unlocked and not maxed, but the player cannot
## currently afford it. Drives the red "too expensive" outline.
func _is_too_expensive() -> bool:
	if Engine.is_editor_hint() or is_connector or skill_id == "":
		return false

	if GameManager.get_skill_points(skill_id) >= GameManager.get_skill_max_levels(skill_id):
		return false
	if not can_add_point():
		return false

	# TODO: make more gneric
	return not GameManager.can_afford(GameManager.get_skill_cost(skill_id))

func update_appearance() -> void:
	if not is_inside_tree():
		return

	if not background or not skill_icon:
		return

	#if too_expensive_overlay:
	#too_expensive_overlay.visible = _is_too_expensive()
	_update_star()
	
	if is_connector:
		background.visible = Engine.is_editor_hint()
		skill_icon.visible = false
		border.hide()
		if Engine.is_editor_hint():
			modulate.a = 0.4
			background.modulate = COLOR_DARK
		return

	if skill_id == "":
		background.modulate = COLOR_DARK
		skill_icon.modulate = COLOR_BRIGHT
		return

	if Engine.is_editor_hint():  # editor visuals
		background.modulate = COLOR_DARK
		border.modulate = COLOR_BRIGHT
		skill_icon.texture = icon
		skill_icon.modulate = COLOR_BRIGHT

	else:  # in game visuals
		visible = not is_fogged()
		# A hidden Control also stops receiving the mouse, 
		# so fogged nodes get no hover and no clicks for free.
		if not visible:# 
			return  # nothing else to style
		var max_points: int = GameManager.get_skill_max_levels(skill_id)
		var current_points: int = GameManager.get_skill_points(skill_id)
		var maxed := current_points >= max_points
		var partial := current_points > 0 and not maxed

		# Defaults = reachable and affordable. Each case below overrides only what differs.
		background.modulate = COLOR_DARK
		border.modulate = COLOR_BRIGHT
		skill_icon.texture = icon
		skill_icon.modulate = COLOR_BRIGHT
		glow.visible = false  # only the else below turns it on
		progress_bar_background.visible = partial
		radial_progress_bar.visible = partial
		if partial:
			radial_progress_bar.set_instance_shader_parameter("progress", float(current_points) / max_points)

		if maxed:
			background.modulate = COLOR_BRIGHT
			skill_icon.modulate = COLOR_DARK
		elif is_locked():
			# Locked: the skill before it has no points yet.
			border.modulate = COLOR_LOCKED
			skill_icon.texture = locked_icon
			skill_icon.modulate = COLOR_LOCKED
		elif _is_too_expensive():
			# Reachable, new OR partly bought, but the next rank costs too much.
			border.modulate = COLOR_BRIGHT_OFF
			skill_icon.modulate = COLOR_BRIGHT_OFF
		else:
			# None of the cases above: reachable, not maxed, affordable → buy me!
			glow.visible = true


func _update_star() -> void:
	if not star_button:
		return
	var can_star := (not Engine.is_editor_hint() and not is_connector
			and skill_id != "" and skill_id != "center_node"
			and not is_locked() and not is_fogged()
			and GameManager.get_skill_points(skill_id) < GameManager.get_skill_max_levels(skill_id))
	star_button.visible = can_star
	if can_star:
		var starred := GameManager.starred_skill_id == skill_id
		# Swaps Texture Normal (outline) ↔ Texture Pressed (filled).
		star_button.button_pressed = starred
		star_button.modulate = Color("F2CC0DFF") if starred else Color("FFFFFFAA")
	# Starred, but can't be anymore (its parent was refunded): drop the star, or it stays on the HUD.
	elif (not Engine.is_editor_hint() and skill_id != ""
			and GameManager.starred_skill_id == skill_id):
		GameManager.toggle_starred_skill(skill_id)
