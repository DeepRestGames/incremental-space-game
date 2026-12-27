extends Area2D

## The processor in the base: shakes while it works. Its panel opens and closes
## through the body_entered / body_exited connections in Lobby.tscn.


## Shake while any processor row is converting.
@export var shake_amplitude: float = 2.0  ## max pixels away from rest
@export var shake_rate: float = 30.0      ## new random offsets per second

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _rest_position: Vector2 = _sprite.position
var _shake_timer: float = 0.0

func _ready() -> void:
	# The machine keeps working while the game is paused, so keep shaking.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if not ProcessorManager.is_working():
		_sprite.position = _rest_position
		return
	_shake_timer -= delta
	if _shake_timer <= 0.0:
		_shake_timer = 1.0 / shake_rate
		var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		_sprite.position = _rest_position + offset * shake_amplitude
