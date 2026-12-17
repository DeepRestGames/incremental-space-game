class_name HazardZone
extends Area2D

@export var radius: float = 130.0
@export var telegraph_duration: float = 2.0
@export var active_duration: float = 0.5
@export var oxygen_damage: float = 3.0
@export var fall_duration: float = 0.22
@export var fall_height: float = 2000.

var _elapsed: float = 0.0
var _active: bool = false
var _hit_player: bool = false
var _falling: bool = false

@onready var _col: CollisionShape2D = $CollisionShape2D
@onready var _stalactite: Sprite2D = $Stalactite

func _ready() -> void:
	# Fresh CircleShape2D per instance → safe for any radius override.
	var shape := CircleShape2D.new()
	shape.radius = radius
	_col.shape = shape


func _process(delta: float) -> void:
	_elapsed += delta
	
	# --- stalactite drop
	# Start the drop right before impact so it slams down the instant the circle turns red.
	if not _falling and _elapsed >= maxf(telegraph_duration - fall_duration, 0.0):
		_falling = true
		_drop_stalactite()                                                
	# ----
	
	if not _active and _elapsed >= telegraph_duration:
		_active = true
		_elapsed = 0.0

	if _active:
		# To avoid multi hits from a single hazard
		if not _hit_player:
			for body in get_overlapping_bodies():
				if body is Player:
					body.take_oxygen_damage(oxygen_damage)
					_hit_player = true
					break
		if _elapsed >= active_duration:
			queue_free()
			return

	queue_redraw()

func _drop_stalactite() -> void:
	_stalactite.position = Vector2(0.0, -fall_height)
	_stalactite.modulate.a = 1.0
	_stalactite.show()
	var tw := create_tween()
	# Accelerate down with gravity → lands on 0.0 right as the red damage window starts.
	tw.tween_property(_stalactite, "position:y", 0.0, fall_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Fade out during the red window before queue_free().
	tw.tween_property(_stalactite, "modulate:a", 0.0, active_duration)

func _draw() -> void:
	if not _active:
		# Yellow expanding fill + dashed ("tratteggiato") warning ring.
		var t := clampf(_elapsed / maxf(telegraph_duration, 0.01), 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius * t, Color("FFD43B33"))
		var dashes := 24
		var step := TAU / float(dashes)
		for i in range(dashes):
			var start_a := i * step
			draw_arc(Vector2.ZERO, radius, start_a, start_a + step * 0.55, 4, Color("FFD43BCC"), 3.0, true)
	else:
		# Active damage window: danger red.
		draw_circle(Vector2.ZERO, radius, Color("EE2B5899"))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color("EE2B58FF"), 4.0, true)
