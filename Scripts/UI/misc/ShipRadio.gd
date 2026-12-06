@tool
extends PanelContainer
class_name ShipRadio
## Diegetic `[ SHIP AI ]` radio banner: unzips from a center slit with static noise,
## reveals text via `visible_ratio`, holds, and collapses back into a slit.

const AI_NAME := "GRUMPYPETAL-AI"
## How serious a message is. Each table below is indexed by it.
enum Level { TIP, WARNING, ALERT }
const HEADERS: Array[String] = ["[ %s // COMMS ]" % AI_NAME, "[ %s // WARNING ]" % AI_NAME, "[ %s // ALERT ]" % AI_NAME]
## UI_theme.tres types: each holds the panel art AND its `header_color`, so look and color stay in one place.
const PANELS: Array[StringName] = [&"PanelContainer", &"WarningPanel", &"DangerPanel"]

@export_group("Timing")
@export var slit_width_time: float = 0.12
@export var slit_open_time: float = 0.18
@export var type_time: float = 0.45
@export var hold_time: float = 3.8
@export var close_time: float = 0.16
@export var static_flicker_interval: float = 0.06

var _tween: Tween
var _closing: bool = false
var _static_timer: float = 0.0

@onready var header_label: Label = %HeaderLabel
@onready var message_label: Label = %MessageLabel
@onready var static_noise: TextureRect = %StaticNoise
@onready var beep_player: AudioStreamPlayer = %BeepPlayer
@onready var alert_player: AudioStreamPlayer = %AlertPlayer
@onready var warning_header: RichTextLabel = %WarningHeader

func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	
	# tool guard
	if Engine.is_editor_hint():
		_on_visibility_changed()
		return
	
	EventBus.radio_message.connect(show_message)
	EventBus.radio_dismiss.connect(dismiss)
	EventBus.ui_state_changed.connect(_on_ui_state_changed)

	if get_tree().current_scene == self:
		# Standalone F6 demo so you can tune the slit & static right in this scene!
		position = Vector2(65.0, 145.0)
		show_message("Signal acquired. Hold Left Click to drill continuously.")
	else:
		hide()
		_on_visibility_changed()


func _on_visibility_changed() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	# for tool
	if not static_noise:
		return
	
	_static_timer += delta
	if _static_timer >= static_flicker_interval:
		_static_timer = 0.0
		static_noise.flip_h = randf() < 0.5
		static_noise.flip_v = randf() < 0.5


func show_message(text: String, level: Level = Level.TIP) -> void:
	_closing = false
	if _tween:
		_tween.kill()

	# The level picks its look from the tables at the top.
	theme_type_variation = PANELS[level]
	header_label.text = HEADERS[level]
	# Read from the same theme type as the panel: recolor it in the Theme editor, not here.
	header_label.modulate = get_theme_color(&"header_color", PANELS[level])
	# The red stripes are for ALERTs only.
	warning_header.visible = level == Level.ALERT

	message_label.text = text
	message_label.visible_ratio = 0.0
	show()
	reset_size()
	pivot_offset = size * 0.5

	# Start as a thin horizontal line in the middle with heavy static that clears as it opens.
	scale = Vector2(0.0, 0.04)
	static_noise.modulate.a = 0.65
	if level == Level.ALERT:
		alert_player.play()
	else:
		# Same beep, lower pitch for warnings: a more serious tone than a tip.
		beep_player.pitch_scale = 1.0 if level == Level.WARNING else 1.55
		beep_player.play()

	_tween = create_tween()
	_tween.tween_property(self, "scale:x", 1.0, slit_width_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale:y", 1.0, slit_open_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(static_noise, "modulate:a", 0.25, slit_open_time)
	_tween.tween_property(message_label, "visible_ratio", 1.0, type_time)
	
	_tween.tween_interval(hold_time)
	_tween.tween_callback(dismiss)


func _on_ui_state_changed() -> void:
	if GameManager.is_world_obscured():
		dismiss()


func dismiss() -> void:
	if not visible or _closing:
		return
	_closing = true
	if _tween:
		_tween.kill()
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(self, "scale:y", 0.04, close_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "scale:x", 0.0, slit_width_time * 0.8)
	_tween.tween_callback(hide)
