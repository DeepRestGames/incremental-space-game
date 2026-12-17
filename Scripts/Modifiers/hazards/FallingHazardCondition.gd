class_name FallingHazardCondition
extends LevelCondition

@export var hazard_scene: PackedScene
@export var spawn_interval: float = 3.0       # seconds between waves
@export var hazards_per_wave: int = 3         # how many spawn per wave
@export var hazard_radius: float = 130.0      # AoE radius in px
@export var telegraph_duration: float = 2.0   # white warning seconds
@export var active_duration: float = 0.5      # red damage seconds
@export var oxygen_damage: float = 3.0        # O2 units lost on hit
@export var spawn_range: float = 750.0        # max distance from player
@export var target_player_first: bool = true

func create_runner() -> Node:
	var runner := FallingHazardRunner.new()
	runner.config = self
	return runner
