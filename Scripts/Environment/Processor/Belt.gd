extends Path2D

## The route of the finished goods: along the belt, through the machine, into the bin.
## Draw it in the 2D editor. One piece makes the trip every time a batch is done.
## Keep this node ABOVE Sprite2D in the tree, so the machine and the bin hide the pieces behind them.

@export var piece_scale: float = 0.5
@export var travel_time: float = 1.8
## A short wait, so the material has time to fall into the funnel first.
@export var start_delay: float = 0.3


func _ready() -> void:
	ProcessorManager.batch_finished.connect(_send)


func _send(type: ResourceType) -> void:
	# PathFollow2D = a point that slides along its parent Path2D. The picture rides on it.
	var follow := PathFollow2D.new()
	follow.rotates = false  # keep the icon straight
	follow.loop = false  # stop at the end instead of jumping back to the start
	var piece := Sprite2D.new()
	piece.texture = type.icon
	piece.scale = Vector2.ONE * piece_scale
	follow.add_child(piece)
	add_child(follow)

	var tween := follow.create_tween()
	tween.tween_interval(start_delay)
	# progress_ratio: 0 = start of the route, 1 = end.
	tween.tween_property(follow, "progress_ratio", 1.0, travel_time)
	tween.tween_callback(follow.queue_free)
