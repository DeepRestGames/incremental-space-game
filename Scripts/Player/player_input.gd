extends Node2D
class_name PlayerInput


var drill_cooldown: float = BaseValuesDB.DRILL_ATTACK_SPEED
var current_drill_cooldown: float = 0
@export var mining_reticle_base_rotation_speed: float = 2

#Graphics
var mining_reticle_rotation: float = 2
@onready var mining_reticle_material = $"../MiningReticle/DiggingCircle".material
@onready var reticle_animation_player = $"../MiningReticle/AnimationPlayer"

#SFX
@onready var audio_stream_player_hit: AudioStreamPlayer = $"../Audio/AudioStreamPlayer_hit"
@onready var audio_stream_player_drilling: AudioStreamPlayer = $"../Audio/AudioStreamPlayer_drilling"

@onready var bomb_spawner: BombSpawner = $"../BombSpawner"
@onready var player: Player = $".."

func _ready() -> void:
	EventBus.stats_changed.connect(update_stats)
	update_stats()

func _process(delta: float) -> void:

	if GameManager.expedition_started:
		if current_drill_cooldown > 0:
			current_drill_cooldown -= delta

		if player.is_drilling():
			if current_drill_cooldown <= 0:
				EventBus.action_trigger_interact.emit()
				reticle_animation_player.play("tick")
				audio_stream_player_hit.play()
				current_drill_cooldown = drill_cooldown
			if not audio_stream_player_drilling.playing:
				audio_stream_player_drilling.play()
		else:
			audio_stream_player_drilling.stop()
	else:
		if OS.is_debug_build() and Input.is_action_just_pressed("cheat"):
			for t in ResourceDB.ALL:
				GameManager.grant({t: 100})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("place_bomb"):
		bomb_spawner.on_bomb_pressed()
	elif event.is_action_released("place_bomb"):
		bomb_spawner.on_bomb_released()

		
func update_stats() -> void:
	# OLD: drill_cooldown = 0.5 ** (SkillModifiers.get_drill_attack_speed() - 1)
	# Com'era scritto la percentuale e la realtà non combaciavano
	drill_cooldown = 1.0 / SkillModifiers.get_drill_attack_speed()
	var mining_reticle_new_rotation_speed: float
	mining_reticle_new_rotation_speed = mining_reticle_base_rotation_speed * SkillModifiers.get_drill_attack_speed()
	mining_reticle_material.set_shader_parameter("circle_rotation_speed", mining_reticle_new_rotation_speed)
	mining_reticle_material.set_shader_parameter("cross_rotation_speed", mining_reticle_new_rotation_speed)
	#print (drill_cooldown)
