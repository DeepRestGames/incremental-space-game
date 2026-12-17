extends Control

## Visual tunnel played between underground planet layers.
## Layout, walls, and wind particles live in DescentCutscene.tscn; this script
## wobbles the rigs around wherever they are placed in the 2D editor.

@export_group("Wiggle")
@export var player_wobble_px: float = 14.0
@export var player_tilt_wobble_deg: float = 6.0
@export var ship_sway_px: float = 7.0
## High-frequency shudder so the heavy drill pod feels powered.
@export var ship_vibration_px: float = 2.5

@export_group("Timing")
@export var enter_fade_duration: float = 0.25
@export var enter_drop_duration: float = 0.45
@export var hold_duration: float = 1.4
@export var exit_drop_duration: float = 0.40
@export var exit_fade_duration: float = 0.25

@export_group("Deposit")
## Seconds each gem takes to reach the ship.
@export var gem_flight_time: float = 0.45
## Average bow of each arc, in px. Each gem randomizes it (0.4x – 1.6x).
@export var gem_arc_height: float = 120.0
## Each arc's bow tilts away from straight up by a random angle up to this.
## Above 90° some gems dip below the line and swing up into the ship.
@export_range(0.0, 180.0) var gem_arc_spread_deg: float = 150.0
## Icons are 92 px; at its biggest a gem is drawn at this scale.
@export var gem_scale: float = 0.8

var _time: float = 0.0
## Extra vertical offset tweened during enter/exit (7.3); 0 during F6 preview.
var _rig_offset_y: float = 0.0

var _drop_tween: Tween

var _player_base_pos: Vector2
var _player_base_rot: float
var _ship_base_pos: Vector2
var _ship_base_rot: float

@onready var player_rig: Node2D = %PlayerRig
@onready var ship_rig: Node2D = %ShipRig
@onready var oxygen_meter: OxygenCounter = %OxygenMeter

func _ready() -> void:
	_player_base_pos = player_rig.position
	_player_base_rot = player_rig.rotation_degrees
	_ship_base_pos = ship_rig.position
	_ship_base_rot = ship_rig.rotation_degrees

	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _on_visibility_changed() -> void:
	set_process(is_visible_in_tree())



## Fades the shaft in while dropping both rigs into view from above.
## Returns as soon as the screen is fully opaque so the scene can swap behind it.
func play_enter() -> void:
	if _drop_tween:
		_drop_tween.kill()
	_rig_offset_y = -700.0
	modulate.a = 0.0
	show()
	_update_rigs()

	_drop_tween = create_tween()
	_drop_tween.tween_property(self, "_rig_offset_y", 0.0, enter_drop_duration) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var fade_tween := create_tween()
	fade_tween.tween_property(self, "modulate:a", 1.0, enter_fade_duration)
	await fade_tween.finished


## Holds the freefall, then plunges both rigs out the bottom while fading out.
func play_hold_and_exit() -> void:
	var hold_tween := create_tween()
	_show_oxygen_refill(GameManager.descent_report)
	_show_cargo_deposit(GameManager.descent_report)
	hold_tween.tween_interval(hold_duration)
	await hold_tween.finished

	if _drop_tween:
		_drop_tween.kill()
	_drop_tween = create_tween().set_parallel()
	_drop_tween.tween_property(self, "_rig_offset_y", 850.0, exit_drop_duration) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_drop_tween.tween_property(self, "modulate:a", 0.0, exit_fade_duration) \
			.set_delay(maxf(exit_drop_duration - exit_fade_duration, 0.0))
	await _drop_tween.finished

	hide()
	oxygen_meter.hide()
	_rig_offset_y = 0.0
	modulate.a = 1.0

## Plays the tank refill on a copy of the HUD oxygen bar, during the hold.
func _show_oxygen_refill(report: Dictionary) -> void:
	if not report.has("oxygen_from"):
		return  # F6 preview or a transition that isn't a descent
	# The ratio stands in for "current": with max 1.0 the bar reads it directly.
	oxygen_meter.on_update_oxygen(report["oxygen_from"], 1.0)
	oxygen_meter.fade_in()
	
	#TODO: quick and dirty, improve
	var gained_pct := roundi((report["oxygen_to"] - report["oxygen_from"]) * 100.0)
	if gained_pct > 0:
		_spawn_popup("+%d%% OXYGEN" % gained_pct, player_rig.position + Vector2(-90, -120), Color("0DF2F2FF"))
	
	var tween := create_tween()
	# A short beat first, so the eye finds the bar before it moves.
	tween.tween_interval(0.25)
	# Feed it the same function the Player feeds the HUD every frame:
	# segments, blink and colors all come for free.
	tween.tween_method(oxygen_meter.on_update_oxygen.bind(1.0),
			report["oxygen_from"], report["oxygen_to"], hold_duration * 0.6) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	

func _show_cargo_deposit(report: Dictionary) -> void:
	var deposited: Dictionary = report.get("deposited", {})
	var icons: Array[Texture2D] = []
	for id in deposited:
		var type := ResourceDB.get_type(id)
		if type == null or type.icon == null:
			continue
		for i in deposited[id]:
			icons.append(type.icon)
	if icons.is_empty():
		return  # empty backpack, or the F6 preview
	#TODO: quick and dirty, improve
	_spawn_popup("DEPOSITING CARGO", ship_rig.position + Vector2(-120, -140), Color("FFFFFFFF"))

	# Launches are spread over half the hold, after the same 0.25 s beat as the oxygen bar.
	# 0.25 + 0.5 * hold + flight ≈ hold, so the last gem lands as the rigs drop.
	var gap: float = (hold_duration * 0.5) / icons.size()
	for i in icons.size():
		var gem := Sprite2D.new()
		gem.texture = icons[i]
		gem.scale = Vector2.ZERO  # invisible until its turn
		add_child(gem)  # last child = drawn above both rigs
		# Its own arc: start from "straight up", tilt it by a random angle, stretch it by a random length.
		var tilt: float = deg_to_rad(randf_range(-gem_arc_spread_deg, gem_arc_spread_deg))
		var bow: Vector2 = Vector2.UP.rotated(tilt) * gem_arc_height * randf_range(0.4, 1.6)
		# A tween owned by the gem dies with the gem: no orphan tweens.
		var tween := gem.create_tween()
		tween.tween_interval(0.25 + i * gap)
		tween.tween_method(_fly_gem.bind(gem, bow), 0.0, 1.0, gem_flight_time * randf_range(0.8, 1.2)) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(gem.queue_free)

#TODO: quick and dirty, improve
func _spawn_popup(msg: String, pos: Vector2, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.position = pos
	lbl.modulate = Color(color.r, color.g, color.b, 0.0)
	lbl.add_theme_font_size_override("font_size", 28)
	add_child(lbl)

	# Fade in + drift upward during the hold, then fade out and clean up.
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(lbl, "position:y", pos.y - 35.0, hold_duration * 0.85).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(hold_duration * 0.45)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.25)
	tw.tween_callback(lbl.queue_free)

## t goes from 0 (in the player's hands) to 1 (inside the ship).
## It reads the rigs every frame, so the gem follows their wobble instead of a stale point.
func _fly_gem(t: float, gem: Sprite2D, bow: Vector2) -> void:
	var from := player_rig.position
	var to := ship_rig.position
	# Quadratic bezier: the control point is pushed off the midpoint by this gem's bow
	var control := (from + to) * 0.5 + bow
	gem.position = from.lerp(control, t).lerp(control.lerp(to, t), t)
	# sin(t·π) goes 0 → 1 → 0: the gem pops out, then shrinks into the hatch.
	gem.scale = Vector2.ONE * gem_scale * sin(t * PI)
	gem.rotation = t * TAU  # one spin per flight

func _process(delta: float) -> void:
	_time += delta
	_update_rigs()


func _update_rigs() -> void:
	# Two non-integer frequency ratios keep the freefall wobble from feeling like a metronome.
	var player_wobble := Vector2(
		sin(_time * 5.3) * 0.7 + sin(_time * 8.7) * 0.3,
		cos(_time * 4.1) * 0.7 + sin(_time * 7.3) * 0.3
	) * player_wobble_px
	player_rig.position = _player_base_pos + Vector2(0.0, _rig_offset_y) + player_wobble
	player_rig.rotation_degrees = _player_base_rot + sin(_time * 6.1) * player_tilt_wobble_deg

	# Slow drift plus fast drill vibration.
	var ship_sway := Vector2(
		sin(_time * 2.9) * ship_sway_px,
		cos(_time * 2.3) * ship_sway_px * 1.4
	)
	var ship_shudder := Vector2(
		sin(_time * 43.0),
		cos(_time * 37.0)
	) * ship_vibration_px
	ship_rig.position = _ship_base_pos + Vector2(0.0, _rig_offset_y) + ship_sway + ship_shudder
	ship_rig.rotation_degrees = _ship_base_rot + sin(_time * 3.4) * 2.0
