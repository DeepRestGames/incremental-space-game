class_name OnboardingPanel
extends PanelContainer

@export var strike_draw_time: float = 0.28
@export var strike_hold_time: float = 0.85

@onready var _task_label: RichTextLabel = %TaskLabel
@onready var _strike_line: ColorRect = %StrikeLine

var _shown_id: StringName = &""
var _celebrating: bool = false
var _tween: Tween


func _ready() -> void:
	OnboardingManager.state_changed.connect(_on_state_changed)
	EventBus.ui_state_changed.connect(_on_ui_state_changed)
	# call_deferred waits until the whole Lobby has finished loading, 
	# then runs the function in the same frame, so nothing flickers
	_show_current_task.call_deferred(false)


func _show_current_task(animate_in := true) -> void:
	_celebrating = false
	_strike_line.size.x = 0.0
	_task_label.modulate = Color.WHITE

	var task := OnboardingManager.get_current_task()
	if task.is_empty():
		_shown_id = &""
		if visible and animate_in:
			_play_panel_slit(false)
		else:
			hide()
		return

	var was_hidden := not visible
	_shown_id = task["id"]
	_task_label.text = task["text"]
	_refresh_visibility()
	if was_hidden and visible:
		_play_panel_slit.call_deferred(true)
	else:
		scale = Vector2.ONE
	if animate_in and visible:
		_task_label.modulate.a = 0.0
		if _tween:
			_tween.kill()
		_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_task_label, "modulate:a", 1.0, 0.25)
		# Already done early (e.g. reached depth 1 before upgrading) → pause a beat, then insta-complete!
		if OnboardingManager.is_current_task_done():
			_tween.tween_interval(0.35)
			_tween.tween_callback(_play_celebration)
	elif visible and OnboardingManager.is_current_task_done():
		# Landed on a new scene with this quest already done (e.g. "expedition") → celebrate now.
		_play_celebration.call_deferred()


func _on_state_changed() -> void:
	if _celebrating:
		return
	if _shown_id == &"" and not OnboardingManager.get_current_task().is_empty():
		_show_current_task(true)
	elif visible and OnboardingManager.is_current_task_done():
		_play_celebration()


func _play_celebration() -> void:
	if _celebrating or not visible:
		return
	_celebrating = true
	_strike_line.size.x = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(_strike_line, "size:x", _task_label.size.x, strike_draw_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_task_label, "modulate", Color("33E633FF"), strike_draw_time)
	_tween.tween_interval(strike_hold_time)
	_tween.tween_property(_task_label, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func():
		OnboardingManager.advance_cursor()
		_show_current_task(true)
	)


func _refresh_visibility() -> void:
	visible = _shown_id != &"" and not GameManager.is_world_obscured()
	if visible and not OnboardingManager.has_introduced:
		OnboardingManager.has_introduced = true
		_play_panel_slit.call_deferred(true)


## A menu closed / the world came back: celebrate a task finished while the panel was hidden.
## Kept out of _refresh_visibility so _show_current_task's fade-in + pause isn't cut short.
func _on_ui_state_changed() -> void:
	_refresh_visibility()
	if visible and not _celebrating and OnboardingManager.is_current_task_done():
		_play_celebration.call_deferred()


## Same "slit" open/close as ShipRadio & InventoryPanel: wide then tall, reverse on exit.
func _play_panel_slit(opening: bool) -> void:
	pivot_offset = size * 0.5
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_QUAD)
	if opening:
		scale = Vector2(0.0, 0.04)
		tw.tween_property(self, "scale:x", 1.0, 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale:y", 1.0, 0.12).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(self, "scale:y", 0.04, 0.10).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "scale:x", 0.0, 0.10).set_ease(Tween.EASE_IN)
		tw.tween_callback(hide)
