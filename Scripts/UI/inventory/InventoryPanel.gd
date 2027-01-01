extends CanvasLayer

@onready var _panel: Control = $Panel
@onready var _title: Label = %Title
@onready var _capacity: Label = %Capacity
@onready var _list: ResourceList = %List
@onready var _tooltip: ProcessorTooltip = %ProcessorTooltip
@onready var _slit: SlitAnimation = %SlitAnimation

## Next to a menu that shows the bag too: the skill tree or the processor.
var _with_menu := false
## What to go back to when that menu closes.
var _open_before_menu := false


func _ready() -> void:
	_panel.hide()
	_tooltip.hide()
	_list.slot_hovered.connect(func(t: ResourceType, s: Control): _tooltip.show_resource(s, t))
	_list.slot_unhovered.connect(_tooltip.hide)
	EventBus.update_HUD.connect(_refresh)
	EventBus.ui_state_changed.connect(_on_ui_state_changed)

func _input(event: InputEvent) -> void:
	# At the processor the bag is always open: [TAB] has nothing to do there.
	if event.is_action_pressed("inventory") and not GameManager.processor_open:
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
	elif GameManager.inventory_open and not _with_menu and event.is_action_pressed("ui_cancel"):
		# Così ESC lo chiude invece di andare in pausa sopra all'inventario
		_close()
		get_viewport().set_input_as_handled()


func _can_open() -> bool:
	if GameManager.transitioning or GameManager.is_expedition_starting():
		return false
	# On top of the skill tree is fine
	return GameManager.skill_tree_open or not (GameManager.game_paused or GameManager.is_modal_ui_open())


func _open() -> void:
	_panel.show()
	GameManager.inventory_open = true
	_refresh()
	_slit.open()

func _close(animate := true) -> void:
	GameManager.inventory_open = false
	_tooltip.hide()
	if animate:
		_slit.close()  # its `closed` signal hides the panel once it's folded
	else:
		_panel.hide()

## Freed while open (death, extraction, descent): release the global flag,
## or GameManager would think the inventory is still covering the screen.
func _exit_tree() -> void:
	if GameManager.inventory_open:
		# No animation: a node leaving the tree can't run a tween.
		_close(false)


func _on_ui_state_changed() -> void:
	if not is_inside_tree():
		return
	var menu_open := GameManager.skill_tree_open or GameManager.processor_open
	if menu_open != _with_menu:
		_with_menu = menu_open
		if menu_open:
			_open_before_menu = GameManager.inventory_open
			if not GameManager.inventory_open:
				_open()
		elif GameManager.inventory_open and not _open_before_menu:
			_close()
	_refresh()

func _refresh() -> void:
	# Closed, closing, or leaving the tree → skip rebuild
	if not GameManager.inventory_open or not is_inside_tree():
		return
	_tooltip.hide()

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
