extends CanvasLayer

#region Signals
signal started
signal occlusion_reached
signal finished
#endregion
#region Definitions
#endregion
#region Constants
#endregion
#region Static Variables
#endregion
#region @export Variables
@export_group("Dots", "dots")
@export var dots_transition_duration: float = 0.5
#endregion
#region Regular Variables
var _transition_tween: Tween
#endregion
#region @onready Variables
@onready var dots: Control = $Dots
@onready var dots_begin: ColorRect = $Dots/DotsBegin
@onready var dots_end: ColorRect = $Dots/DotsEnd
@onready var audio_stream_player_out: AudioStreamPlayer = $AudioStreamPlayer_out
@onready var audio_stream_player_in: AudioStreamPlayer = $AudioStreamPlayer_in
#endregion

#region transition
@onready var descent_cutscene: Control = $DescentCutscene
#endregion

#region Event Methods
func _ready() -> void:
	_reset()
	descent_cutscene.hide()
#endregion
#region Signal Handlers
#endregion

#region New tranisition stuff
## Pause → occlude → swap scene → reveal → unpause.
## Callers use this instead of calling change_scene_to_file themselves.
func change_scene(path: String) -> void:
	if not _begin_transition(path):
		return

	transition_dots_begin()
	await occlusion_reached

	await _swap_scene(path)

	transition_dots_end()
	await finished

	_end_transition()


## Same pause/signal contract as change_scene(), using the shaft cutscene instead of dots.
func change_scene_descent(path: String) -> void:
	if not _begin_transition(path):
		return

	started.emit()
	await descent_cutscene.play_enter()
	occlusion_reached.emit()

	await _swap_scene(path)

	await descent_cutscene.play_hold_and_exit()
	_end_transition()
	finished.emit()


func _begin_transition(path: String) -> bool:
	if GameManager.transitioning:
		push_warning("TransitionManager: a transition is already running, ignoring '%s'." % path)
		return false
	GameManager.transitioning = true
	GameManager.game_paused = true
	# Parse the target scene + sub-resources on worker threads while the wipe-out plays.
	ResourceLoader.load_threaded_request(path)
	return true


func _end_transition() -> void:
	GameManager.game_paused = false
	GameManager.transitioning = false


func _swap_scene(path: String) -> void:
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	if packed == null:
		push_error("TransitionManager: could not load '%s'." % path)
		return

	var previous := get_tree().current_scene
	var err := get_tree().change_scene_to_packed(packed)
	if err != OK:
		push_error("TransitionManager: could not swap to '%s' (error %d)." % [path, err])
		return
	# change_scene_to_packed is deferred → wait for the new scene to enter the tree.
	while get_tree().current_scene == previous:
		await get_tree().process_frame
	# Render 1 hidden frame (VRAM upload) and flush the spike delta before revealing.
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
#endregion

#region Regular Methods
func transition_dots_begin():
	_prepare_transition(dots_begin)

	audio_stream_player_out.play()
	dots.show()

	started.emit()
	_transition_tween = create_tween()
	_transition_tween.tween_method(
			_set_normalized_transition_progress.bind(dots_begin), \
			0.35, 1.0, dots_transition_duration)
	_transition_tween.tween_callback(occlusion_reached.emit)

func transition_dots_end():
	_prepare_transition(dots_end)

	dots.show()
	audio_stream_player_in.play()

	_transition_tween = create_tween()
	_transition_tween.tween_method(
			_set_normalized_transition_progress.bind(dots_end), \
			0.65, 0.0, dots_transition_duration)
	_transition_tween.tween_callback(dots.hide)
	_transition_tween.tween_callback(finished.emit)


func _reset():
	_set_normalized_transition_progress(0.35, dots_begin)
	_set_normalized_transition_progress(0.65, dots_end)

	if _transition_tween != null: _transition_tween.kill()


func _prepare_transition(transition: CanvasItem):
	_reset()
	_show_transition(transition)


func _show_transition(transition: CanvasItem):
	dots_begin.visible = dots_begin == transition
	dots_end.visible = dots_end == transition


func _set_normalized_transition_progress(progress: float, transition: CanvasItem):
	transition.material.set("shader_parameter/factor", progress)
	#endregion
