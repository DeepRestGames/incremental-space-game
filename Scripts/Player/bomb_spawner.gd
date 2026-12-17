class_name BombSpawner
extends Node2D

@onready var bomb_scene = preload("res://Scenes/Bombs/Bomb.tscn")
@onready var bomb_aim_indicator: BombAimIndicator = $"../BombAimIndicator"

#region bomb throwing
const HOLD_THRESHOLD: float = 0.2

@export var max_charge_time: float = 0.85
@export var min_throw_distance: float = 150.0
@export var max_throw_distance: float = 650.0

var _bomb_holding: bool = false
var _bomb_hold_time: float = 0.0
var current_throw_charge: float = 0.0
#endregion


func _process(delta: float) -> void:
	if _bomb_holding:
		_bomb_hold_time += delta
		current_throw_charge = pingpong(_bomb_hold_time / max_charge_time, 1.0)
		bomb_aim_indicator.set_aim(_bomb_hold_time >= HOLD_THRESHOLD, _get_throw_offset(), current_throw_charge)

	# A menu took over, or the key was let go during a pause (that release event
	# never reached us): cancel the throw. No bomb is spent.
	if _bomb_holding and (GameManager.is_modal_ui_open() or not Input.is_action_pressed("place_bomb")):
		_cancel_hold()


func on_bomb_pressed() -> void:
	if GameManager.get_skill_points("bomb_throw") <= 0:
		_drop_bomb()
		return
	var player: Player = get_parent()
	if not player or not player.can_use_bomb():
		return
	_bomb_holding = true
	_bomb_hold_time = 0.0


func on_bomb_released() -> void:
	if not _bomb_holding:
		return
	if _bomb_hold_time < HOLD_THRESHOLD:
		_drop_bomb()
	else:
		_launch_bomb()
	_cancel_hold()


func _cancel_hold() -> void:
	_bomb_holding = false
	_bomb_hold_time = 0.0
	bomb_aim_indicator.set_aim(false)


func spawn_bomb(spawn_global_position: Vector2) -> Node2D:
	var bomb_node = bomb_scene.instantiate()
	bomb_node.global_position = spawn_global_position
	get_tree().current_scene.get_node("Objects").add_child(bomb_node)
	return bomb_node


func _drop_bomb() -> void:
	var player: Player = get_parent()
	if player and player.use_bomb():
		spawn_bomb(global_position)


func _launch_bomb() -> void:
	var player: Player = get_parent()
	if player and player.use_bomb():
		var bomb = spawn_bomb(global_position)
		bomb.launch_to(global_position + _get_throw_offset(), 0.70, bomb_aim_indicator.arc_height)


func _get_throw_offset() -> Vector2:
	var dir := global_position.direction_to(get_global_mouse_position())
	var dist := lerpf(min_throw_distance, max_throw_distance, current_throw_charge)
	return dir * dist
