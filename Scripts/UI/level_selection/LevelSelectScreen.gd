class_name LevelSelectScreen
extends Control

## The planet picker. Planets are PlanetButtons placed by hand inside %Planets;
## this script only wires them together.

signal planet_selected(level: LevelData)

var selected_level: LevelData
## Layer the player picked in %LayerBar. 0 = surface.
var selected_depth: int = 0

var _group := ButtonGroup.new()
var _layer_group := ButtonGroup.new()

@onready var _start_button: Button = $Layout/VBox/StartButton
var _start_pulse_tween: Tween
@onready var _slit: SlitAnimation = %SlitAnimation

func _ready() -> void:
	hide()
	# Keep running while the launch transition pauses the game, so the panel can finish folding.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The ship finds the screen by group, not by path: move it around the
	# Lobby freely without breaking anything.
	add_to_group("level_select")
	for b in _planet_buttons():
		b.button_group = _group
		# Mouse click and arrow keys both end up here: either way the
		# button gets the focus, and the focused planet is the selected one.
		b.focus_entered.connect(_select.bind(b))
		# Pulse when selected
		b.pressed.connect(_pulse_start_button)
		b.gui_input.connect(_on_planet_gui_input.bind(b))
	EventBus.stats_changed.connect(_on_stats_changed)
	
	%Tooltip.hide()
	%HazardsPanel.hazard_hovered.connect(%Tooltip.show_titled_text)
	%HazardsPanel.hazard_unhovered.connect(%Tooltip.hide)

	%NodesPanel.rock_hovered.connect(%Tooltip.show_slots)
	%NodesPanel.rock_unhovered.connect(%Tooltip.hide)	
	# Run on its own (F6): open straight away, for testing.
	if get_parent() == get_tree().root:
		open()


func open() -> void:
	show()
	GameManager.level_select_open = true
	var current := _button_for(GameManager.selected_level_id)
	if current == null:
		for b in _planet_buttons():
			if not b.disabled:
				current = b
				break
	if current:
		current.grab_focus.call_deferred()
	_slit.open()


func close() -> void:
	_slit.close()  # its `closed` signal hides the screen once it's folded
	%Tooltip.hide()
	GameManager.level_select_open = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _on_start_pressed() -> void:
	if selected_level == null or not GameManager.is_level_unlocked(selected_level):
		return
	GameManager.select_level(selected_level.id, selected_depth)
	close()
	EventBus.expedition_started.emit()


func _on_planet_gui_input(event: InputEvent, b: PlanetButton) -> void:
	if b.disabled:
		return
	# Double-clicking any unlocked planet → select it and launch immediately.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		_select(b)
		_on_start_pressed()


func _pulse_start_button() -> void:
	if not _start_button:
		return
	if _start_pulse_tween:
		_start_pulse_tween.kill()
	_start_button.pivot_offset = _start_button.size * 0.5
	_start_pulse_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_start_pulse_tween.tween_property(_start_button, "scale", Vector2(1.04, 1.04), 0.12)
	_start_pulse_tween.tween_property(_start_button, "scale", Vector2.ONE, 0.25)
	var mat := _start_button.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("shine_progress", -0.4)
		_start_pulse_tween.parallel().tween_property(mat, "shader_parameter/shine_progress", 1.4, 0.45)

func _select(b: PlanetButton) -> void:
	# TODO (optional, future: remember last depth of each planet?)
	b.button_pressed = true
	# Only when the planet changes, clicking the same one again keeps the chosen layer.
	if b.level != selected_level:
		# Same planet as the last launch: reopen on the layer picked then. Another planet: surface.
		selected_depth = GameManager.selected_depth if b.level.id == GameManager.selected_level_id else 0
	selected_level = b.level
	_refresh_layers()
	planet_selected.emit(b.level)
	_pulse_start_button()

## Rebuilds %LayerBar for the selected planet and redraws the panels for the chosen layer.
func _refresh_layers() -> void:
	for child in %LayerBar.get_children():
		%LayerBar.remove_child(child)
		child.queue_free()
	var max_depth := GameManager.get_max_selectable_depth(selected_level)
	# The chosen layer may no longer be allowed (unlock rule or skill changed).
	selected_depth = clampi(selected_depth, 0, max_depth)
	# Nothing unlocked below the surface: no choice to make, so no bar.
	%LayerBar.visible = max_depth > 0
	for depth in max_depth + 1:
		var b := Button.new()
		b.text = "Surface" if depth == 0 else "Depth %d" % depth
		b.toggle_mode = true
		b.button_group = _layer_group
		b.button_pressed = depth == selected_depth
		b.pressed.connect(_select_depth.bind(depth))
		%LayerBar.add_child(b)
	_show_preview()


func _select_depth(depth: int) -> void:
	selected_depth = depth
	_show_preview()


func _show_preview() -> void:
	%NodesPanel.show_level(selected_level, selected_depth)
	%HazardsPanel.show_level(selected_level, selected_depth)

func _planet_buttons() -> Array[PlanetButton]:
	var out: Array[PlanetButton] = []
	for n in %Planets.get_children():
		if n is PlanetButton:
			out.append(n)
	return out


func _button_for(level_id: StringName) -> PlanetButton:
	for b in _planet_buttons():
		if b.level and b.level.id == level_id and not b.disabled:
			return b
	return null
	

## A skill can change a planet's numbers: forget what was read, and redraw.
func _on_stats_changed() -> void:
	LevelPreview.clear_cache()
	for b in _planet_buttons():
		b.refresh()
	# Hidden: skip the redraw, open() does it again anyway (it focuses a planet → _select).
	if visible and selected_level and GameManager.is_level_unlocked(selected_level):
		# A skill may open (or close) direct travel too, so rebuild the bar, not just the panels.
		_refresh_layers()
