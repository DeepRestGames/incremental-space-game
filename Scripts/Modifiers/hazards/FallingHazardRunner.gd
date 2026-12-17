class_name FallingHazardRunner
extends Node

var config: FallingHazardCondition
var _player: Player
var _timer: float = 0.0


func _ready() -> void:
	EventBus.on_player_ready.connect(func(p: Player): _player = p)
	_player = get_tree().current_scene.get_node_or_null("Objects/Player") as Player
	
	# Start almost ready so wave 1 appears right after the landing grace ends.
	# per via del grace timer.
	if config:
		_timer = maxf(config.spawn_interval - 0.5, 0.0)

func _process(delta: float) -> void:
	if not GameManager.expedition_started or GameManager.is_expedition_starting():
		return
	if not config or not config.hazard_scene or not _player:
		return

	_timer += delta
	if _timer >= config.spawn_interval:
		_timer = 0.0
		_spawn_wave()


func _spawn_wave() -> void:
	# Level's `Objects` Node2D (holds Player, rocks, bombs) so hazards spawn in world space.
	var level_objects := get_tree().current_scene.get_node_or_null("Objects")
	if not level_objects:
		return
	for i in range(config.hazards_per_wave):
		var angle := randf_range(0.0, TAU)
		# First circle of each wave lands on the player (if enabled); the rest scatter around.
		var dist := 0.0 if (i == 0 and config.target_player_first) else sqrt(randf()) * config.spawn_range
		var hazard := config.hazard_scene.instantiate() as HazardZone
		hazard.global_position = _player.global_position + Vector2.from_angle(angle) * dist
		hazard.radius = config.hazard_radius
		hazard.telegraph_duration = config.telegraph_duration
		hazard.active_duration = config.active_duration
		hazard.oxygen_damage = config.oxygen_damage
		level_objects.add_child(hazard)
