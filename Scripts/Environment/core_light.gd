extends PointLight2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var modifiers := LevelModifiers.of(get_tree().current_scene)
	energy = 1.0 - modifiers.ambient_color.get_luminance()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
