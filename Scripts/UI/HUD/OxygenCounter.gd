extends HudCounter
class_name OxygenCounter
## Segmented oxygen readout.

## Full on/off blinks each segment performs before emptying.
@export_range(1, 10) var blinks_per_segment: int = 3
## Off: the frontier segment fades in with the value instead of blinking (fast refills).
@export var blink_frontier: bool = true

@onready var pct_label: Label = $"VBoxContainer/Oxy_perc"
@onready var oxygen_bar: HBoxContainer = $Oxy

@onready var low_sfx: AudioStreamPlayer = $Audio/OxygenLowSFX
@onready var critical_sfx: AudioStreamPlayer = $Audio/OxygenCriticalSFX

## Full-screen effects driven by low oxygen. Optional: a copy outside the HUD has none.
@export var vignette: CanvasItem
@export var chromatic_aberration: ColorRect
## Off for copies driven by hand (the descent cutscene), not by the live Player.
@export var follow_player: bool = true

var _vignette_target_a: float = 0.0
var _aberration_target: float = 0.0
var _aberration_current: float = 0.0

## Ordered from best to worst, so "band > _band" means "oxygen got worse".
enum Band { NORMAL, LOW, CRITICAL }
var _band := Band.NORMAL


func _process(delta: float) -> void:
	# The base class fades our own color; the effects below reuse the same speed.
	super(delta)
	# Fraction of the remaining gap to close this frame. The exp() makes this
	# identical at 30fps and 240fps, unlike a flat lerp weight.
	var t: float = 1.0 - exp(-fade_rate * delta)

	if vignette and not is_equal_approx(vignette.modulate.a, _vignette_target_a):
		vignette.modulate.a = lerpf(vignette.modulate.a, _vignette_target_a, t)

	if chromatic_aberration and not is_equal_approx(_aberration_current, _aberration_target):
		_aberration_current = lerpf(_aberration_current, _aberration_target, t)
		chromatic_aberration.material.set_shader_parameter("intensity", _aberration_current)
	


func _ready() -> void:
	hide()
	set_color(COLOR_BRIGHT)
	modulate = COLOR_BRIGHT
	if vignette:
		vignette.modulate.a = 0.0
		# Effects only exist on an expedition.
		vignette.visible = GameManager.expedition_started
	if chromatic_aberration:
		_aberration_current = 0.0
		chromatic_aberration.material.set_shader_parameter("intensity", 0.0)
		chromatic_aberration.visible = GameManager.expedition_started

	# A hand-driven copy must not react to the real Player or the HUD boot.
	if follow_player:
		EventBus.update_oxygen_HUD.connect(on_update_oxygen)
		EventBus.hud_booted.connect(_appear)

func _appear() -> void:
	fade_in()

func on_update_oxygen(current: float, max_val: float) -> void:
	var oxygen_ratio: float = clampf(current / max_val, 0.0, 1.0)
	pct_label.text = "%d" % roundi(oxygen_ratio * 100.0)
	
	#recolor based on oxygen %
	# -------------------------------------------------------------------------------
	var band := Band.NORMAL
	if oxygen_ratio > 0.45:
		set_color(COLOR_BRIGHT)
		_vignette_target_a = 0.0
		_aberration_target = 0.0
		# band stays normal
	# --------------------------
	elif oxygen_ratio > 0.2:
		set_color(COLOR_LOW)
		_vignette_target_a = 0.4
		_aberration_target = 1.5
		band = Band.LOW
	# --------------------------
	else:
		set_color(COLOR_CRITICAL)
		_vignette_target_a = 0.8
		_aberration_target = 2.5
		band = Band.CRITICAL
	# -------------------------------------------------------------------------------
	# Only the live HUD beeps (not the descent cutscene copy), and only on the way down.
	# band > _band -> e.g. NORMAL TO LOW è 1 > 0 quindi play sound low
	if follow_player and band > _band:
		(low_sfx if band == Band.LOW else critical_sfx).play()
	_band = band
	_update_segments(oxygen_ratio)


func _update_segments(ratio: float) -> void:
	var total: int = oxygen_bar.get_child_count()
	var exact: float = ratio * float(total)
	var full: int = clampi(floori(exact), 0, total)

	for bar_index in total:
		var fill := _fill_of(bar_index)
		if fill:
			fill.modulate.a = 1.0 if bar_index < full else 0.0

	if full >= total or exact <= float(full):
		return

	var frontier := _fill_of(full)
	if not frontier:
		return

	# Odd number of half-waves (2N + 1): starts at 1.0 (was full), pulses on/off
	# `blinks_per_segment` times, and lands on 0.0 right as the tab empties.
	# Fast sweeps (the descent refill): just show how full the segment is, no strobe.
	if not blink_frontier:
		frontier.modulate.a = exact - float(full)
		return
	var drained: float = 1.0 - (exact - float(full))
	var half_waves: float = float(2 * blinks_per_segment + 1)
	frontier.modulate.a = 0.5 + 0.5 * cos(half_waves * PI * drained)

## Solid overlay of segment `index`
func _fill_of(index: int) -> TextureRect:
	var seg := oxygen_bar.get_child(index)
	# (the fill itself)
	if seg.get_child_count() == 0:
		return null
	# (the empty bar whose children is the fill)
	return seg.get_child(0) as TextureRect
