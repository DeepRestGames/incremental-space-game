extends CanvasLayer

@onready var _panel: Control = $Panel
@onready var _title: Label = %Title
@onready var _capacity: Label = %Capacity
@onready var _list: ResourceList = %List
@onready var _tooltip: ProcessorTooltip = %ProcessorTooltip
@onready var _tab_hint: Button = %TabHint

## Opened on top of the skill tree
var _over_skill_tree := false
## Seconds for each half of the open/close (width, then height).
@export var anim_time: float = 0.08
var _tween: Tween
var _hint_tween: Tween


func _ready() -> void:
	_panel.hide()
	_tooltip.hide()
	_list.slot_hovered.connect(func(t: ResourceType, s: Control): _tooltip.show_resource(s, t))
	_list.slot_unhovered.connect(_tooltip.hide)
	EventBus.update_HUD.connect(_refresh)
	EventBus.ui_state_changed.connect(_on_ui_state_changed)
	_tab_hint.pressed.connect(func(): if _can_open(): _open())
	_update_tab_hint()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if GameManager.inventory_open:
			_close()
		elif _can_open():
			_open()
		else:
			# praticamente tab viene usato di default per spostare il focus dei bottoni 
			# e mettere return qua gli permette di farlo lo stesso 
			# (+ il non mettere unhandled_input invece di _input)
			return  
		get_viewport().set_input_as_handled()
	elif GameManager.inventory_open and not _over_skill_tree and event.is_action_pressed("ui_cancel"):
		# Così ESC lo chiude invece di andare in pausa sopra all'inventario
		_close()
		get_viewport().set_input_as_handled()


func _can_open() -> bool:
	if GameManager.transitioning or GameManager.is_expedition_starting():
		return false
	# On top of the skill tree is fine
	return GameManager.skill_tree_open or not (GameManager.game_paused or GameManager.is_modal_ui_open())


func _open() -> void:
	_over_skill_tree = GameManager.skill_tree_open
	_panel.show()
	GameManager.inventory_open = true
	_refresh()
	_play(true)
	_update_tab_hint() 

func _close(animate := true) -> void:
	GameManager.inventory_open = false
	_tooltip.hide()
	if animate:
		_play(false)  # hides the panel when the animation ends
	else:
		_panel.hide()
		_update_tab_hint(false)
		
func _update_tab_hint(animate := true) -> void:
	var covered := GameManager.inventory_open or _panel.visible or ((GameManager.game_paused or GameManager.is_modal_ui_open()) and not GameManager.skill_tree_open)
	var should_show := not covered
	if should_show == _tab_hint.visible:
		return
	if _hint_tween:
		_hint_tween.kill()
	# default is top left, so shrink/grow from center
	_tab_hint.pivot_offset = _tab_hint.size * 0.5
	if not animate:
		_tab_hint.visible = should_show
		_tab_hint.scale = Vector2.ONE if should_show else Vector2.ZERO
		return
	# keep animating while paused
	_hint_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if should_show:
		_tab_hint.scale = Vector2.ZERO
		_tab_hint.show()
		# Pop in with a slight elastic bounce once the panel/menu is gone.
		_hint_tween.tween_property(_tab_hint, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_hint_tween.tween_property(_tab_hint, "scale", Vector2.ZERO, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_hint_tween.tween_callback(_tab_hint.hide)

## Freed while open (death, extraction, descent): release the global flag,
## or GameManager would think the inventory is still covering the screen.
func _exit_tree() -> void:
	if GameManager.inventory_open:
		# No animation: a node leaving the tree can't run a tween.
		_close(false)


## Same "slit" as radio: opens wide first, then tall; closes in reverse.
func _play(opening: bool) -> void:
	if _tween:
		_tween.kill()
	# Keep animating even when opened over the (paused) skill tree.
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_QUAD)
	if opening:
		_panel.scale = Vector2(0.0, 0.04)
		_tween.tween_interval(0.06)  # let [TAB] shrink away first
		_tween.tween_property(_panel, "scale:x", 1.0, anim_time).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_panel, "scale:y", 1.0, anim_time).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(_panel, "scale:y", 0.04, anim_time).set_ease(Tween.EASE_IN)
		_tween.tween_property(_panel, "scale:x", 0.0, anim_time).set_ease(Tween.EASE_IN)
		_tween.tween_callback(_panel.hide)
		_tween.tween_callback(_update_tab_hint)  # pop [TAB] back in after panel folds shut


func _on_ui_state_changed() -> void:
	if not is_inside_tree():
		return
	# Skill tree opened → show the spendable inventory alongside it.
	if GameManager.skill_tree_open and not _over_skill_tree:
		if not GameManager.inventory_open:
			_open()
			return
		# Bag already open: it now belongs to the tree, so ESC closes both together.
		_over_skill_tree = true
	_refresh()
	if not GameManager.skill_tree_open:
		_over_skill_tree = false
	_update_tab_hint() 

func _refresh() -> void:
	# Closed, closing, or leaving the tree → skip rebuild
	if not GameManager.inventory_open or not is_inside_tree():
		return
	_tooltip.hide()
	if _over_skill_tree and not GameManager.skill_tree_open:
		_close()
		return

	if GameManager.skill_tree_open:
		_title.text = "RESOURCES\n[spendable only]"
		_capacity.hide()
		_list.show_resources(GameManager.stored_resources, _spendable)
	elif GameManager.expedition_started:
		_title.text = "RESOURCES\n[bag]"
		#_capacity.text = "%d / %d" % [GameManager.carried_total(), GameManager.get_max_player_resource()]
		#_capacity.show()
		_list.show_resources(GameManager.expedition_player_resources, _held)
	else:
		_title.text = "RESOURCES\n[stored]"
		_capacity.hide()
		_list.show_resources(GameManager.stored_resources, _discovered)


# --- filters: (type, amount) -> show this row? ---

func _discovered(t: ResourceType, _amount: int) -> bool:
	return GameManager.is_discovered(t.id)


func _held(_t: ResourceType, amount: int) -> bool:
	return amount > 0


func _spendable(t: ResourceType, _amount: int) -> bool:
	return GameManager.is_discovered(t.id) and SkillDB.uses_resource(t.id)
