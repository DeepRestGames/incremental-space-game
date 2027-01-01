extends Node

signal state_changed

# Ordered tasks — add new ones here and call complete(&"id") when they happen.
const TASKS: Array[Dictionary] = [
	{"id": &"move", "text": "Move around."},
	{"id": &"expedition", "text": "Start an expedition."},
	{"id": &"mine_rock", "text": "Mine a rock."},
	{"id": &"process", "text": "Process a material."},
	{"id": &"upgrade", "text": "Purchase an upgrade."},
	{"id": &"breach", "text": "Breach the planet's surface."},
	{"id": &"depth_1", "text": "Descend to a deeper level of a planet."},
	{"id": &"core_depth", "text": "Reach the core of a planet."},
]

var _done: Dictionary = {}        # every task ID achieved (in any order)
var _cursor: int = 0              # which task the UI is currently showing
var has_introduced: bool = false  # plays the slit pop-in only the very first time


func _ready() -> void:
	EventBus.player_movement.connect(_on_player_movement)
	EventBus.expedition_started.connect(func(): complete(&"expedition"))
	EventBus.breakable_destroyed.connect(func(_rock): complete(&"mine_rock"))
	ProcessorManager.changed.connect(_on_processor_changed)
	EventBus.stats_changed.connect(_on_stats_changed)
	EventBus.descent_progress_changed.connect(_on_descent_progress_changed)
	EventBus.update_HUD.connect(func(): state_changed.emit())


func _on_player_movement(direction: Vector2) -> void:
	if direction.length_squared() > 0.01 and not GameManager.is_world_obscured():
		complete(&"move")


func _on_processor_changed() -> void:
	for slot in ProcessorManager.slots:
		if slot.recipe != null or slot.pending_output > 0:
			complete(&"process")
			return


func _on_stats_changed() -> void:
	for skill_id in SkillDB.DATABASE:
		if skill_id != "center_node" and GameManager.get_skill_points(skill_id) > 0:
			complete(&"upgrade")
			return


func _on_descent_progress_changed(_cur: int, _req: int, hole_opened: bool) -> void:
	if hole_opened:
		complete(&"breach")
	if GameManager.current_depth >= 1:
		complete(&"depth_1")
	if GameManager.is_at_core():
		complete(&"core_depth")

func complete(task_id: StringName) -> void:
	if _done.has(task_id):
		return
	_done[task_id] = true
	state_changed.emit()


## Returns the task at _cursor if it's ready to display (or already done and awaiting insta-complete).
func get_current_task() -> Dictionary:
	if _cursor >= TASKS.size():
		return {}
	var task := TASKS[_cursor]
	if _done.has(task["id"]) or _is_task_ready(task["id"]):
		return task
	return {}


func is_current_task_done() -> bool:
	return _cursor < TASKS.size() and _done.has(TASKS[_cursor]["id"])


func advance_cursor() -> void:
	_cursor = mini(_cursor + 1, TASKS.size())


func _is_task_ready(task_id: StringName) -> bool:
	match task_id:
		&"mine_rock":
			return GameManager.expedition_started
		&"process":
			if GameManager.expedition_started:
				return false
			for recipe in RecipeDB.recipes_for(&"processor"):
				var mat := recipe.input_type()
				if mat and GameManager.stored_resources.get(mat.id, 0) >= recipe.input_amount():
					return true
			return false
		&"upgrade":
			if GameManager.expedition_started:
				return false
			# Ask the tree itself: only skills the player can actually click right now
			# (parent bought, not maxed, affordable). The Lobby always has the tree loaded.
			for node in get_tree().get_nodes_in_group("SkillNodes"):
				if node.is_connector or node.skill_id == "" or not node.can_add_point():
					continue
				var id: String = node.skill_id
				if (GameManager.get_skill_points(id) < GameManager.get_skill_max_levels(id)
						and GameManager.can_afford(GameManager.get_skill_cost(id))):
					return true
			return false
	return true
