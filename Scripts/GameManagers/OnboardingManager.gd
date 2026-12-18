extends Node

signal task_completed(task_id: StringName)
signal state_changed

# Ordered tasks — add new ones here and call complete(&"id") when they happen.
const TASKS: Array[Dictionary] = [
	{"id": &"move", "text": "Move around."},
	{"id": &"expedition", "text": "Start an expedition."},
	{"id": &"mine_rock", "text": "Mine a rock."},
	{"id": &"process", "text": "Process a material."},
	{"id": &"upgrade", "text": "Purchase an upgrade."},
	{"id": &"depth_1", "text": "Breach the planet's surface."},
]

var _done: Dictionary = {}
## Holds a just-completed task until an OnboardingPanel is actually visible to animate it.
var pending_celebration_id: StringName = &""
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
	# Any slot has an active recipe or finished output → player used the processor.
	for slot in ProcessorManager.slots:
		if slot.recipe != null or slot.pending_output > 0:
			complete(&"process")
			return


func _on_stats_changed() -> void:
	# Any skill beyond the free starting center_node has a point → player bought an upgrade.
	for skill_id in SkillDB.DATABASE:
		if skill_id != "center_node" and GameManager.get_skill_points(skill_id) > 0:
			complete(&"upgrade")
			return


func _on_descent_progress_changed(_cur: int, _req: int, _open: bool) -> void:
	if GameManager.current_depth >= 1:
		complete(&"depth_1")

func complete(task_id: StringName) -> void:
	if _done.has(task_id):
		return
	_done[task_id] = true
	pending_celebration_id = task_id
	task_completed.emit(task_id)
	state_changed.emit()


## Returns the first incomplete task dictionary, or {} when all tasks are done.
func get_current_task() -> Dictionary:
	for task in TASKS:
		if not _done.has(task["id"]):
			# returns {} if the next task isn't ready to show yet
			return task if _is_task_ready(task["id"]) else {}
	return {}

func _is_task_ready(task_id: StringName) -> bool:
	match task_id:
		&"mine_rock":
			# Mostra se in una spedizione
			return GameManager.expedition_started
		&"process":
			# mostra se non in spedizione e ha qualcosa da processare
			if GameManager.expedition_started:
				return false
			for recipe in RecipeDB.recipes_for(&"processor"):
				var mat := recipe.input_type()
				if mat and GameManager.stored_resources.get(mat.id, 0) >= recipe.input_amount():
					return true
			return false
		# mostra se non in spedizione e se ha qualcosada upgradare
		&"upgrade":
			if GameManager.expedition_started:
				return false
			for skill_id in SkillDB.DATABASE:
				if skill_id == "center_node":
					continue
				var costs: Array = SkillDB.DATABASE[skill_id].get("cost", [])
				if not costs.is_empty() and GameManager.can_afford(costs[0]):
					return true
			return false
	return true
	
func get_task(task_id: StringName) -> Dictionary:
	for task in TASKS:
		if task["id"] == task_id:
			return task
	return {}


func consume_celebration() -> StringName:
	var id := pending_celebration_id
	pending_celebration_id = &""
	return id
