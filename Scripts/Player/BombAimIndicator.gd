class_name BombAimIndicator
extends Node2D

@export var arc_height: float = 110.0
@export var arc_dots: int = 12
@export var landing_radius: float = 28.0
@export var meter_offset: Vector2 = Vector2(0.0, -124.0)  # half-moon position above player
@export var meter_radius: float = 34.0
@export var meter_thickness: float = 6.0
@export var accent_color: Color = Color("0DF2F2E6")  # matches cyan HUD glow
@export var track_color: Color = Color("142947CC")   # matches dark UI backing

var _active: bool = false
var _target_offset: Vector2 = Vector2.ZERO
var _charge: float = 0.0


func set_aim(active: bool, target_offset: Vector2 = Vector2.ZERO, charge: float = 0.0) -> void:
	_active = active
	_target_offset = target_offset
	_charge = clampf(charge, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if not _active:
		return

	# 1) Parabolic dotted arc from player (0, 0) to landing point.
	for i in range(1, arc_dots + 1):
		var t := float(i) / float(arc_dots + 1)
		# 4*t*(1-t) is 0 at both ends and peaks at 1.0 at the midpoint → smooth parabola.
		var lift := -4.0 * arc_height * t * (1.0 - t)
		var pt := Vector2.ZERO.lerp(_target_offset, t) + Vector2(0.0, lift)
		draw_circle(pt, lerpf(3.0, 4.5, t), accent_color)

	# 2) Landing target ring at the exact drop point.
	draw_arc(_target_offset, landing_radius, 0.0, TAU, 32, track_color, 6.0, true)
	draw_arc(_target_offset, landing_radius, 0.0, TAU, 32, accent_color, 2.5, true)
	draw_circle(_target_offset, 4.5, accent_color)

	# TODO: Swap for a TextureProgressBar to have a fancier look in the future
	# 3) Half-moon charge bar curving over the player (PI = left → TAU = right).
	draw_arc(meter_offset, meter_radius, PI, TAU, 24, track_color, meter_thickness + 2.0, true)
	if _charge > 0.01:
		draw_arc(meter_offset, meter_radius, PI, lerpf(PI, TAU, _charge), 24, accent_color, meter_thickness, true)
