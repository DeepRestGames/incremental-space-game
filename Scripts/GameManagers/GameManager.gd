extends Node

#region Scenes
const LOBBY_SCENE_PATH := "res://Scenes/Levels/Lobby.tscn"
const MAIN_MENU_SCENE_PATH := "res://Scenes/Levels/MainMenu.tscn"
## Which level the next expeditiexpedition runs on. Only the id is stored: scene path and
## display name are always looked up from LevelDB, so they cannot drift apart.
var selected_level_id: String = LevelDB.DEFAULT_LEVEL_ID

## How deep the current expedition is: 0 = surface. 
# NOTE: Not saved: every expedition starts at the top.
var current_depth: int = 0
## 0.0..1.0 damage progress toward opening the descent hole on the current layer (read by ExpeditionEnded).
var current_layer_progress: float = 0.0

## How direct travel unlocks a layer.
# TODO: choose (on reach: just need to reach. on extract: need to escape safely)
enum LayerUnlockMode { ON_REACH, ON_EXTRACT }
var layer_unlock_mode := LayerUnlockMode.ON_REACH
## Skill required before any layer can be picked directly. "" = no skill needed.
var layer_skip_skill: String = "layer_skip"

## Per level id: deepest layer ever reached / ever returned to the ship from.
# NOTE: not saved yet (save system is deferred).
var _max_depth_reached: Dictionary[String, int] = {}
var _max_depth_extracted: Dictionary[String, int] = {}
## Layer the next expedition starts on, chosen in the level select. 0 = surface.
var selected_depth: int = 0
## What the last descent did, for the descent cutscene to show:
## {deposited: {id: amount}, oxygen_from: 0..1, oxygen_to: 0..1}
var descent_report: Dictionary = {}

## Player oxygen/HP/bombs handed from one layer to the next. Empty when not descending.
# TODO: might expand with other resources
var _carried_player_state: Dictionary = {}
#endregion

# Player
var player: Player
#region resources
# Resources player has in current run
var expedition_player_resources: Dictionary[StringName, int]
# Base stashed resources
var stored_resources: Dictionary[StringName, int]
# Resources discovered. Per nascondere risorse future, basically
var discovered_resources: Dictionary[StringName, bool] = {}

func is_discovered(id: StringName) -> bool:
	return discovered_resources.has(id)
#endregion

# Expedition
var expedition_started: bool = false
## Seconds left before oxygen starts draining. Counted down by _process while an
## expedition is running; the player can already move and mine during it.
var expedition_grace_remaining: float = 0.0
var previous_scene_path: String = ""
var skill_tree_open: bool = false:
	set(value):
		if skill_tree_open == value:
			return
		skill_tree_open = value
		EventBus.ui_state_changed.emit()

var level_select_open: bool = false:
	set(value):
		if level_select_open == value:
			return
		level_select_open = value
		EventBus.ui_state_changed.emit()

var confirmation_popup_open: bool = false:
	set(value):
		if confirmation_popup_open == value:
			return
		confirmation_popup_open = value
		EventBus.ui_state_changed.emit()
		
var inventory_open: bool = false:
	set(value):
		if inventory_open == value:
			return
		inventory_open = value
		EventBus.ui_state_changed.emit()

var processor_open: bool = false:
	set(value):
		if processor_open == value:
			return
		processor_open = value
		EventBus.ui_state_changed.emit()

## True for the whole duration of a screen transition. Doubles as the
## re-entrancy guard for TransitionManager.change_scene().
var transitioning: bool = false:
	set(value):
		if transitioning == value:
			return
		transitioning = value
		EventBus.ui_state_changed.emit()

## Single owner of the engine pause flag. 
var game_paused: bool = false:
	set(value):
		if game_paused == value:
			return
		game_paused = value
		get_tree().paused = value
		EventBus.ui_state_changed.emit()

# Expedition Stats & Persistence
var expedition_time_spent: float = 0.0
var expedition_destroyed_nodes: int = 0
var expedition_resources_collected: Dictionary[StringName, int]
## Cargo left in the ship on the way down. Counts as collected, and is safe:
## a failed run doesn't cut it.
var expedition_resources_deposited: Dictionary[StringName, int]
## What actually reached base from expedition: everything on a
## success, the failure-keep share on a death.
var expedition_resources_kept: Dictionary[StringName, int]
var expedition_success: bool = true
## Why the last expedition ended (e.g. "oxygen"). Empty when it ended normally.
var expedition_end_reason: String = ""
## How many times each tutorial tip_id has fired (or been retired) this session.
var _tip_counts: Dictionary[StringName, int] = {}

# Skill levels (skill_id -> current_points)
# Private on purpose: every write has to go through set_skill_points(),
# reset_skills() or load_skill_levels(), which all funnel into
# _on_skills_changed() so the stat cache can never go stale.
# Use get_skill_points() to read and get_skill_levels_snapshot() to save.
var _skill_levels: Dictionary = {
	"center_node": 1
}

# Base skills database (imported from SkillDB class). Read-only lookup table.
var skill_db: Dictionary = SkillDB.DATABASE

var starred_skill_id: String = ""

# Audio
var sfx_player: AudioStreamPlayer
var sfx_pickup = preload("res://Assets/Audio/SFX/BubblePop_audioStreamRandomizer.tres")
var sfx_inventory_full = preload("res://Assets/Audio/SFX/Denied.wav")


func _ready() -> void:

	# DEBUG_add_player_resources()
	ResourceDB.validate()
	# Level initialization
	# TODO Add logic to handle the menus navigation (e.g. in the start menu the node Player doesn't exist, but the GameManager singleton does

	EventBus.on_player_ready.connect(on_player_ready)

	EventBus.expedition_started.connect(on_expedition_started)

	# Build the stat cache before any scene node can read a stat.
	_on_skills_changed()

	#Initialize the audio player for system sounds (resource pickup sound)
	initialize_sfx_player()


func on_player_ready(player_reference: Player) -> void:
	player = player_reference


#region resource totals
func carried_total() -> int:
	return ResourceDB.total_of(expedition_player_resources)


func stored_total() -> int:
	return ResourceDB.total_of(stored_resources)
	
## The only way a quantity goes up. Marking discovery here means no code path
## can hand the player a resource without the inventory learning it exists.
func _gain(dict_adding_to: Dictionary, id_item_to_add: StringName, amount: int) -> void:
	if amount <= 0:
		return
	ResourceDB.add_to(dict_adding_to, id_item_to_add, amount)
	discovered_resources[id_item_to_add] = true
#endregion

## Adds up to `amount` resources to the player's inventory, respecting the
## carrying capacity. Returns how many were actually accepted, so a pickup can
## keep the leftover instead of destroying it. Returns 0 when the player is full.
func add_resource(id: StringName, amount: int) -> int:
	var accepted: int = clampi(amount, 0, get_free_inventory_space())
	if accepted <= 0:
		#sfx_player.stream = sfx_inventory_full
		#sfx_player.play()
		return 0

	_gain(expedition_player_resources, id, accepted)
	EventBus.update_HUD.emit()
	sfx_player.stream = sfx_pickup
	sfx_player.play()
	return accepted


## How many resources the player can carry, skill upgrades included.
func get_max_player_resource() -> int:
	return SkillModifiers.get_inventory_capacity()


func get_free_inventory_space() -> int:
	return maxi(get_max_player_resource() - carried_total(), 0)

func is_inventory_full() -> bool:
	return get_free_inventory_space() <= 0


func _process(delta: float) -> void:
	if not expedition_started:
		return
	# Paused frames never reach here, so pause menus and transitions don't count.
	expedition_time_spent += delta
	if expedition_grace_remaining > 0.0:
		expedition_grace_remaining = max(expedition_grace_remaining - delta, 0.0)


## Records which level (and which of its layers) the next expedition runs on.
func select_level(level_id: String, depth: int = 0) -> void:
	if not LevelDB.has_level(level_id):
		push_error("GameManager: cannot select unknown level '%s'." % level_id)
		return
	selected_level_id = level_id
	selected_depth = depth

func get_selected_level_path() -> String:
	return LevelDB.get_scene_path(selected_level_id)


func get_selected_level_name() -> String:
	return LevelDB.get_level_name(selected_level_id)
	
## "X" on the surface, "%..." below. Shown by the expedition intro.
func get_current_location_name() -> String:
	var level_name := get_selected_level_name()
	return level_name if current_depth == 0 else "%s - Depth %d" % [level_name, current_depth]

func get_selected_level() -> LevelData:
	return LevelDB.get_level(selected_level_id)

## Playable AND its required skill (if any) has at least 1 point.
func is_level_unlocked(level: LevelData) -> bool:
	if level == null or not level.is_playable():
		return false
	# No skill needed ("") or Skill needed: do we own ≥ 1 rank?
	return level.unlock_skill == "" or get_skill_points(level.unlock_skill) > 0

#region planet layers
## True when the planet has a layer below the one the player is on.
func can_descend() -> bool:
	return get_selected_level().has_layer_below(current_depth)


## Deepest layer the player may start an expedition on. The ONE gate the UI asks.
func get_max_selectable_depth(level: LevelData) -> int:
	if level == null:
		return 0
	# A skill is set and we own 0 ranks of it: direct travel is locked.
	if layer_skip_skill != "" and get_skill_points(layer_skip_skill) <= 0:
		return 0
	var record := _max_depth_reached if layer_unlock_mode == LayerUnlockMode.ON_REACH else _max_depth_extracted
	# Never offer a layer the planet no longer has (e.g. a layer removed in an update).
	return mini(record.get(level.id, 0), level.layer_paths.size())


## Keeps the deepest value per level: a shallower run never lowers the record.
func _record_depth(record: Dictionary[String, int], depth: int) -> void:
	record[selected_level_id] = maxi(record.get(selected_level_id, 0), depth)
	
## Takes the player one layer down. Cargo is kept: it lives here, not in the scene.
func descend() -> void:
	if transitioning or not can_descend():
		return
	current_depth += 1
	_record_depth(_max_depth_reached, current_depth)
	_start_landing_grace()

	# Snapshot BEFORE depositing: _deposit_backpack() empties the backpack.
	descent_report = {"deposited": expedition_player_resources.duplicate(), "oxygen_from": 0.0, "oxygen_to": 0.0}
	_deposit_backpack()
	if player:
		descent_report["oxygen_from"] = player.current_oxygen / player.max_oxygen
		# Descending refills half the tank (testing value), never above full.
		# TODO: change if we want different % than 50%
		player.current_oxygen = minf(player.current_oxygen + 0.5 * player.max_oxygen, player.max_oxygen)
		descent_report["oxygen_to"] = player.current_oxygen / player.max_oxygen
		_carried_player_state = player.get_carry_state()

	TransitionManager.change_scene_descent(get_selected_level().get_scene_path_at(current_depth))

## Returns the carried state once, then forgets it, so a later fresh Player
## (e.g. the next expedition) can't pick up stale values.
func take_carried_player_state() -> Dictionary:
	var state := _carried_player_state
	_carried_player_state = {}
	return state
	
## Empties the backpack into the ship's hold. Called on every descent, so each
## layer starts with free space.
func _deposit_backpack() -> void:
	for id in expedition_player_resources:
		ResourceDB.add_to(expedition_resources_deposited, id, expedition_player_resources[id])
	expedition_player_resources.clear()
	EventBus.update_HUD.emit()

## Every landing (surface or a layer below) starts with the deploy grace
func _start_landing_grace() -> void:
	expedition_grace_remaining = BaseValuesDB.EXPEDITION_GRACE_PERIOD
#endregion

## False during the opening grace period, so the player gets a moment to look
## around before the countdown starts.
func is_oxygen_draining() -> bool:
	return expedition_started and expedition_grace_remaining <= 0.0

func is_expedition_starting() -> bool:
	return expedition_started and expedition_grace_remaining > 0.0


func on_expedition_started() -> void:
	# A scene change is already running (e.g. HANGAR was pressed first).
	# Starting now would switch the expedition on in whatever scene that change lands in.
	if transitioning:
		return
	expedition_started = true
	# Start on the chosen layer, clamped in case the unlock rule changed since it was picked.
	# AGAIN on ExpeditionEnded re-runs this, so it relaunches on the same layer.
	current_depth = clampi(selected_depth, 0, get_max_selectable_depth(get_selected_level()))
	
	_start_landing_grace()
	expedition_time_spent = 0.0
	
	expedition_destroyed_nodes = 0
	expedition_resources_collected.clear()
	expedition_resources_kept.clear()
	expedition_resources_deposited.clear()
	# Every run starts empty, however the previous one ended
	expedition_player_resources.clear()
	
	expedition_success = true
	expedition_end_reason = ""
	TransitionManager.change_scene(get_selected_level().get_scene_path_at(current_depth))


func end_expedition(success: bool=true, reason: String="") -> void:
	if not expedition_started:
		return

	expedition_success = success
	expedition_end_reason = reason
	# Only a run that made it back to the ship counts as "extracted" from its layer.
	if success:
		_record_depth(_max_depth_extracted, current_depth)
	expedition_grace_remaining = 0.0

	# The summary shows everything the run brought in: the hold plus the backpack.
	for key in expedition_resources_deposited:
		_gain(expedition_resources_collected, key, expedition_resources_deposited[key])
	for key in expedition_player_resources:
		_gain(expedition_resources_collected, key, expedition_player_resources[key])

	# The hold is already safe in the ship; only the backpack is at risk on a failure.
	var keep_ratio := 1.0 if success else SkillModifiers.get_failure_keep_ratio()
	for key in expedition_resources_collected:
		var safe: int = expedition_resources_deposited.get(key, 0)
		var carried: int = expedition_player_resources.get(key, 0)
		# NOTE: to switch to "death cuts cargo hold":
		# int((safe + carried) * keep_ratio)
		var amount: int = safe + int(carried * keep_ratio)
		expedition_resources_kept[key] = amount
		_gain(stored_resources, key, amount)

	expedition_player_resources.clear()
	expedition_resources_deposited.clear()

	get_tree().change_scene_to_file("res://Scenes/UI/ExpeditionEnded.tscn")
	expedition_started = false


## Maximum number of levels the given skill can be upgraded to.
func get_skill_max_levels(skill_id: String) -> int:
	var skill_info = skill_db.get(skill_id, {})
	return len(skill_info.get("cost"))


## What one more level of this skill costs, as {ResourceType: amount}.
func get_skill_cost(skill_id: String) -> Dictionary:
	var skill_info = skill_db.get(skill_id, {})
	var costs = skill_info.get("cost")
	if not costs is Array:
		push_error("SkillDB: skill '%s' has no cost array" % skill_id)
		return {SkillDB.DEFAULT_CURRENCY: SkillDB.DEFAULT_UPGRADE_COST}
	return costs[mini(get_skill_points(skill_id), costs.size() - 1)]

func can_afford(cost: Dictionary) -> bool:
	for t in cost:
		if stored_resources.get(t.id, 0) < cost[t]:
			return false
	return true

func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for t in cost:
		stored_resources[t.id] -= cost[t]
	EventBus.update_HUD.emit()
	return true


func grant(reward: Dictionary) -> void:
	for t in reward:
		_gain(stored_resources, t.id, reward[t])
	EventBus.update_HUD.emit()

## Runs `recipe` `times` times: consumes its inputs, produces its output.
## Returns false and changes nothing if the inputs aren't there.
func craft(recipe: ConversionRecipe, times: int=1) -> bool:
	if times <= 0 or recipe.inputs.is_empty():
		return false
	var cost: Dictionary = {}
	for t in recipe.inputs:
		cost[t] = recipe.inputs[t] * times
	if not spend(cost):
		return false
	grant({recipe.output: recipe.output_amount * times})
	return true


## How many times `recipe` can run with what's currently stored.
func max_crafts(recipe: ConversionRecipe) -> int:
	if recipe.inputs.is_empty():
		return 0
	var limit := -1
	for t in recipe.inputs:
		var per: int = recipe.inputs[t]
		if per <= 0:
			continue
		var possible: int = stored_resources.get(t.id, 0) / per
		limit = possible if limit < 0 else mini(limit, possible)
	return maxi(limit, 0)

func get_oxygen_skill_multiplier() -> float:
	# Skill upgrades can modify this in the future (e.g. 0.8 for 20% slower depletion)
	return 1.0


func get_skill_points(skill_id: String) -> int:
	return _skill_levels.get(skill_id, 0)


func set_skill_points(skill_id: String, points: int) -> void:
	_skill_levels[skill_id] = points
	_on_skills_changed()
	if skill_id == starred_skill_id and points >= get_skill_max_levels(skill_id):
		starred_skill_id = ""
		EventBus.starred_skill_changed.emit("")


## Wipes every purchased skill, keeping only the always-on center node.
func reset_skills() -> void:
	_skill_levels = {
		"center_node": 1
	}
	_on_skills_changed()


## Replaces all skill levels at once, e.g. when loading a save file.
## Unknown skill ids are dropped and levels are clamped to the skill's maximum,
## so an outdated or hand-edited save cannot produce impossible stats.
func load_skill_levels(levels: Dictionary) -> void:
	_skill_levels = {
		"center_node": 1
	}
	for skill_id in levels:
		if not skill_db.has(skill_id):
			push_warning("Save file contains unknown skill '%s', ignored." % skill_id)
			continue
		var points: int = clampi(int(levels[skill_id]), 0, get_skill_max_levels(skill_id))
		_skill_levels[skill_id] = points

	_on_skills_changed()


## Copy of the current skill levels, for writing a save file.
func get_skill_levels_snapshot() -> Dictionary:
	return _skill_levels.duplicate()


## Single funnel for every change to _skill_levels. Rebuilds the stat cache,
## then tells everything that caches a derived value to refresh itself.
func _on_skills_changed() -> void:
	SkillModifiers.rebuild(_skill_levels, skill_db)

	EventBus.stats_changed.emit()
	EventBus.update_HUD.emit()

## Another full-screen UI already owns the Escape key.
func is_modal_ui_open() -> bool:
	return (skill_tree_open
			or level_select_open
			or confirmation_popup_open
			or transitioning
			or processor_open)
## The world is covered: world-space HUD elements should hide.
func is_world_obscured() -> bool:
	return is_modal_ui_open() or game_paused


func initialize_sfx_player() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = &"SFX"
	sfx_player.volume_db = -1.0
	add_child(sfx_player)
	


#region tutorial tips
## Fires `radio_message` up to `max_times` times for `tip_id`. 0 = no limit (alerts that repeat every run).
func try_show_tip(tip_id: StringName, text: String, max_times: int = 1, level: ShipRadio.Level = ShipRadio.Level.TIP) -> bool:
	var count: int = _tip_counts.get(tip_id, 0)
	if max_times > 0 and count >= max_times:
		return false
	_tip_counts[tip_id] = count + 1
	EventBus.radio_message.emit(text, level)
	return true


## Marks `tip_id` as learned so it never triggers later (e.g. player moved on their own).
func retire_tip(tip_id: StringName) -> void:
	_tip_counts[tip_id] = 999


func is_tip_retired(tip_id: StringName, max_times: int = 1) -> bool:
	return _tip_counts.get(tip_id, 0) >= max_times
#endregion

#region skill starring
func toggle_starred_skill(skill_id: String) -> void:
	starred_skill_id = "" if starred_skill_id == skill_id else skill_id
	EventBus.starred_skill_changed.emit(starred_skill_id)
#endregion
