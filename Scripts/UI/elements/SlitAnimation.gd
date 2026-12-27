class_name SlitAnimation
extends Node

## Opens and closes its parent panel like the bag: a thin line first, then full height.
## Add it as a child of the panel, and set the panel's Pivot Offset Ratio to 0.5, 0.5.

## The panel has finished folding shut: safe to hide the screen.
signal closed

const FOLDED := Vector2(0.0, 0.04)

## Seconds for each half (width, then height).
@export var anim_time: float = 0.08

var _tween: Tween

@onready var _panel: Control = get_parent()


func _ready() -> void:
	_panel.scale = FOLDED


func open() -> void:
	_restart_tween(Tween.EASE_OUT)
	_tween.tween_property(_panel, "scale:x", 1.0, anim_time)
	# BACK goes slightly past full height, then settles: bounce.
	_tween.tween_property(_panel, "scale:y", 1.0, anim_time).set_trans(Tween.TRANS_BACK)


func close() -> void:
	_restart_tween(Tween.EASE_IN)
	_tween.tween_property(_panel, "scale:y", FOLDED.y, anim_time)
	_tween.tween_property(_panel, "scale:x", FOLDED.x, anim_time)
	_tween.tween_callback(closed.emit)


## Stops the running half, so walking in and out quickly turns around from where it is.
func _restart_tween(ease_type: Tween.EaseType) -> void:
	if _tween:
		_tween.kill()
	# Keep folding even while the game is paused.
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(ease_type)
