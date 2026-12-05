class_name HudCounter
extends BoxContainer
## Shared look for HUD counters: colors fade toward a target
## Counter fades in when the HUD boots 

const COLOR_BRIGHT: Color = Color(0.05, 0.95, 0.95, 1.0)
const COLOR_BRIGHT_OFF: Color = Color(0.05, 0.95, 0.95, 0.5)
const COLOR_LOW: Color = Color(0.949, 0.8, 0.051, 1.0)
const COLOR_CRITICAL: Color = Color(0.933, 0.169, 0.345, 1.0)



## Higher = snappier. ~4.0 settles in about 1s.
@export var fade_rate: float = 4.0
## Optional key badge ([TAB], [RMB]...) that follows this counter's color.
@export var key_hint: Label

var _modulate_target: Color = Color.WHITE


func _process(delta: float) -> void:
	# Fraction of the remaining gap to close this frame; exp() keeps it framerate-independent.
	var t: float = 1.0 - exp(-fade_rate * delta)
	if not modulate.is_equal_approx(_modulate_target):
		modulate = modulate.lerp(_modulate_target, t)
	if key_hint:
		key_hint.modulate = modulate


## The color to fade toward. Alpha counts too (e.g. half-transparent when empty).
func set_color(color: Color) -> void:
	_modulate_target = color


## Appear fully transparent: _process then fades up to the target.
func fade_in() -> void:
	modulate.a = 0.0
	show()
