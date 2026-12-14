extends Node2D

const BOMB_SCENE_PATH := "res://Scenes/Bombs/Bomb.tscn"

# TODO: placeholder values
@export var frag_scale: float = 0.55
@export var frag_damage_multiplier: float = 0.5
@export var frag_scatter_distance: float = 160.0
@export var frag_fuse_speed: float = 1.6
@export var frag_arc_height: float = 110.0
@export var frag_flight_time: float = 0.55

var is_frag: bool = false

@onready var animation_player = $AnimationPlayer
@onready var hitbox_area = $HitboxArea
@onready var sprite = $CanvasGroup
@onready var explosion_particles = $ExplosionParticles



func _ready() -> void:
	animation_player.play("tick_boom")
	# Uniform scale expands physics radius and VFX together without mutating shared CircleShape2D.
	var area_scale: float = SkillModifiers.get_bomb_area_scale()
	hitbox_area.scale = Vector2.ONE * area_scale
	explosion_particles.scale = Vector2.ONE * area_scale
	
	if is_frag:
		scale = Vector2.ONE * frag_scale
		animation_player.speed_scale = frag_fuse_speed


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	# guard
	if anim_name != "tick_boom":
		return

	explosion_particles.emitting = true
	sprite.visible = false

	var dmg := int(SkillModifiers.get_bomb_damage() * (frag_damage_multiplier if is_frag else 1.0))
	for body in hitbox_area.get_overlapping_bodies():
		if body is Breakable:
			body.take_damage(dmg, false)
	
	# TODO: UNLESS WE WANT RECURSIVE BOMBING HEHEHEHE
	if not is_frag:
		_spawn_frags()

func _spawn_frags() -> void:
	var count := SkillModifiers.get_bomb_frag_count()
	if count <= 0:
		return
	var bomb_scene := load(BOMB_SCENE_PATH) as PackedScene
	var base_angle := randf_range(0.0, TAU)
	for i in range(count):
		var frag := bomb_scene.instantiate()
		# Set BEFORE add_child so _ready() applies the smaller scale & faster fuse.
		frag.is_frag = true
		frag.global_position = global_position
		# add to parent otherwise when bomb disappears they also do
		get_parent().add_child(frag)

		# Evenly space around the circle with slight jitter → natural spread, no clumping.
		var angle := base_angle + (TAU / count) * i + randf_range(-0.25, 0.25)
		var dist := frag_scatter_distance * randf_range(0.8, 1.2)
		var target := global_position + Vector2.from_angle(angle) * dist
		frag.launch_to(target, frag_flight_time, frag_arc_height)


func launch_to(target: Vector2, duration: float = 0.70, arc_height: float = 125.0) -> void:
	# Ground travel: slide across the floor while decelerating.
	var move_tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	move_tw.tween_property(self, "global_position", target, duration)

	# 3-bounce decay on sprite.position:y (100% → 45% → 16%) for a springy feel.
	var hop_tw := create_tween()
	# Main arc (52%)
	hop_tw.tween_property(sprite, "position:y", -arc_height, duration * 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop_tw.tween_property(sprite, "position:y", 0.0, duration * 0.27).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# 2nd bounce (30%)
	hop_tw.tween_property(sprite, "position:y", -arc_height * 0.45, duration * 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop_tw.tween_property(sprite, "position:y", 0.0, duration * 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# 3rd mini-hop (18%)
	hop_tw.tween_property(sprite, "position:y", -arc_height * 0.16, duration * 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop_tw.tween_property(sprite, "position:y", 0.0, duration * 0.09).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	
func _on_explosion_particles_finished() -> void:
	queue_free.call_deferred()
