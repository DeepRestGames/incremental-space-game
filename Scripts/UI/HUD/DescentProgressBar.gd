class_name DescentProgressBar
extends VBoxContainer

@onready var _label: Label = $StatusLabel
@onready var _bar: ProgressBar = $HBoxContainer/Bar
@onready var _bar_2: ProgressBar = $HBoxContainer/Bar2
@onready var icon: TextureRect = $Icon



func _ready() -> void:
	# Hide in Lobby or on the deepest layer where there is no hole below.
	visible = GameManager.expedition_started and GameManager.can_descend()
	EventBus.descent_progress_changed.connect(_on_progress_changed)
	icon.hide()



func _on_progress_changed(current_damage: int, required_damage: int, hole_opened: bool) -> void:
	if not GameManager.expedition_started or not GameManager.can_descend():
		hide()
		return
	show()
	_bar.max_value = maxi(required_damage, 1)
	_bar_2.max_value = maxi(required_damage, 1)
	_bar.value = maxi(required_damage - current_damage, 0)
	_bar_2.value = maxi(required_damage - current_damage, 0)
	if hole_opened:
		_label.text = "Descent hole open!"
		_bar.hide()
		_bar_2.hide()
		icon.show()
	elif current_damage >= required_damage:
		_label.text = "Surface integrity compromised: break a rock to find a descent hole!"
	else:
		_label.text = "Surface integrity:"
