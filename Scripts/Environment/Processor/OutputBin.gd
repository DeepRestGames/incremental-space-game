extends Sprite2D

## The bin where finished goods wait. When they are collected they jump out
## all over the place, then fly to the player. Only for show: the goods are already in storage.

## A big batch shows this many pieces at most.
@export var max_pieces: int = 24
@export var piece_scale: float = 0.5

@export_group("Jump")
@export var jump_time: float = 0.45
@export var jump_min: float = 150.0
@export var jump_max: float = 350.0
## How far from straight up a piece can go.
@export_range(0.0, 180.0) var spread_deg: float = 75.0

@export_group("Flight")
@export var fly_time: float = 0.35
## Seconds between one piece and the next.
@export var gap: float = 0.03
## Drawn in front of the processor panel, but it still moves with the world.
@onready var _front_layer: CanvasLayer = $FrontLayer

func _ready() -> void:
	ProcessorManager.collected.connect(_on_collected)


func _on_collected(type: ResourceType, amount: int) -> void:
	for i in mini(amount, max_pieces):
		_launch(type.icon, i * gap)


func _launch(icon: Texture2D, delay: float) -> void:
	var piece := Sprite2D.new()
	piece.texture = icon
	piece.scale = Vector2.ZERO  # invisible until its turn
	_front_layer.add_child(piece)
	piece.global_position = global_position

	var direction := Vector2.UP.rotated(deg_to_rad(randf_range(-spread_deg, spread_deg)))
	var spot := global_position + direction * randf_range(jump_min, jump_max)

	# A tween owned by the piece dies with the piece.
	var tween := piece.create_tween()
	tween.tween_interval(delay)
	# 1. Jump out. BACK goes a little too far and settles, so it feels like a pop.
	tween.tween_property(piece, "global_position", spot, jump_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(piece, "scale", Vector2.ONE * piece_scale, jump_time * 0.5)
	tween.parallel().tween_property(piece, "rotation", randf_range(-PI, PI), jump_time)
	# 2. Fly to the player: slow at first, then fast.
	tween.tween_method(_fly.bind(piece, spot), 0.0, 1.0, fly_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(piece.queue_free)


## t goes from 0 (where it jumped to) to 1 (the player).
## It reads the player every frame, so it also catches a player who is walking away.
func _fly(t: float, piece: Sprite2D, spot: Vector2) -> void:
	# The player's position is at the feet: aim for the chest.
	var target := GameManager.player.global_position + Vector2(0.0, -64.0)
	# It keeps going outwards for a bit, then turns back: the curve in the sketch.
	var control := spot + (spot - global_position) * 0.25
	piece.global_position = spot.lerp(control, t).lerp(control.lerp(target, t), t)
