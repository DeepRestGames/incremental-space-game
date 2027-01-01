extends Marker2D

## The mouth of the funnel. One piece of material falls in every time a batch starts.
## Keep this node ABOVE Sprite2D in the tree: it's drawn first, so pieces disappear behind the funnel.

@export var piece_scale: float = 0.5
@export var fall_time: float = 0.4
## How far above the mouth a piece appears.
@export var drop_height: float = 220.0
## How far below the mouth it ends, hidden by the funnel.
@export var sink_depth: float = 90.0
## Random shift to the left or right, so pieces don't fall in a straight line.
@export var spread_x: float = 50.0


func _ready() -> void:
	ProcessorManager.batch_started.connect(_drop)


func _drop(type: ResourceType) -> void:
	var piece := Sprite2D.new()
	piece.texture = type.icon
	piece.position = Vector2(randf_range(-spread_x, spread_x), -drop_height)
	piece.scale = Vector2.ZERO
	add_child(piece)

	# A tween owned by the piece dies with the piece.
	var tween := piece.create_tween().set_parallel()
	tween.tween_property(piece, "scale", Vector2.ONE * piece_scale, fall_time * 0.25)
	tween.tween_property(piece, "rotation", randf_range(-PI, PI), fall_time)
	# QUAD + EASE_IN = it speeds up as it falls, like gravity.
	tween.tween_property(piece, "position:y", sink_depth, fall_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(piece.queue_free)
