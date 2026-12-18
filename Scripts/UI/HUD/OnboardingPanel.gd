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
	OnboardingManager.task_completed.connect(_on_task_completed)
	OnboardingManager.state_changed.connect(_on_state_changed)
	EventBus.ui_state_changed.connect(_refresh_visibility)
	_show_current_task(false)


func _show_current_task(animate_in := true) -> void:
	_celebrating = false
	_strike_line.size.x = 0.0
	_task_label.modulate = Color.WHITE

	# If a task finished behind a transition or menu, celebrate it once we're visible.
	if OnboardingManager.pending_celebration_id != &"":
		var pending := OnboardingManager.get_task(OnboardingManager.pending_celebration_id)
		if not pending.is_empty():
			_shown_id = pending["id"]
			_task_label.text = pending["text"]
			_refresh_visibility()
			return

	var task := OnboardingManager.get_current_task()
	if task.is_empty():
		_shown_id = &""
		if visible and animate_in:
			_play_panel_slit(false)  # slit-collapse out when the last quest finishes
		else:
			hide()
		return

	_shown_id = task["id"]
	_task_label.text = task["text"]
	_refresh_visibility()
	if animate_in and visible:
		# Smooth slide-up + fade-in for the new quest.
		_task_label.modulate.a = 0.0
		if _tween:
			_tween.kill()
		_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_task_label, "modulate:a", 1.0, 0.25)


func _on_task_completed(task_id: StringName) -> void:
	if task_id != _shown_id or not visible:
		return  # stays in pending_celebration_id until the panel is visible again
	_play_celebration()

func _on_state_changed() -> void:
	# If we were waiting quietly (hidden) and the next quest just became ready → show it.
	if not _celebrating and _shown_id == &"" and not OnboardingManager.get_current_task().is_empty():
		_show_current_task(true)

func _play_celebration() -> void:
	if _celebrating:
		return
	_celebrating = true
	OnboardingManager.consume_celebration()
	_strike_line.size.x = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	# 1) Sweep the green strike line left → right while tinting the text green.
	_tween.tween_property(_strike_line, "size:x", _task_label.size.x, strike_draw_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_task_label, "modulate", Color("33E633FF"), strike_draw_time)
	# 2) Hold briefly, then smoothly fade out and swap to the next quest.
	_tween.tween_interval(strike_hold_time)
	_tween.tween_property(_task_label, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_show_current_task.bind(true))


func _refresh_visibility() -> void:
	var has_content := _shown_id != &"" or OnboardingManager.pending_celebration_id != &""
	visible = has_content and not GameManager.is_world_obscured()
	
	if visible and not OnboardingManager.has_introduced:
		OnboardingManager.has_introduced = true
		_play_panel_slit.call_deferred(true)
	
	# Became visible with a pending celebration (e.g. just landed on planet) → play it now!
	if visible and not _celebrating and OnboardingManager.pending_celebration_id != &"":
		var pending := OnboardingManager.get_task(OnboardingManager.pending_celebration_id)
		if not pending.is_empty():
			_shown_id = pending["id"]
			_task_label.text = pending["text"]
			# Defer 1 frame so RichTextLabel lays out its new width before StrikeLine measures it.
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
