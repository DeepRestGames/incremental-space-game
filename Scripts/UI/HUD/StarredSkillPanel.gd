class_name StarredSkillPanel
extends PanelContainer

@export var show_on_expedition: bool = true
@onready var _title: Label = %TitleLabel
@onready var _cost: RichTextLabel = %CostLabel


func _ready() -> void:
	EventBus.starred_skill_changed.connect(func(_id): _refresh())
	EventBus.update_HUD.connect(_refresh)
	EventBus.stats_changed.connect(_refresh)
	EventBus.ui_state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var id := GameManager.starred_skill_id
	# Stay visible in Lobby, Expeditions, AND Processor (so you don't convert needed mats).
	var allowed := (not GameManager.is_world_obscured() or GameManager.processor_open) \
			and (show_on_expedition or not GameManager.expedition_started)
	if id == "" or not allowed or not SkillDB.DATABASE.has(id):
		hide()
		return

	var info: Dictionary = SkillDB.DATABASE[id]
	var rank := GameManager.get_skill_points(id)
	var costs: Array = info.get("cost", [])
	if rank >= costs.size():
		hide()
		return

	_title.text = info.get("name", id)
	var lines: PackedStringArray = []
	var cost: Dictionary = costs[rank]
	for res in cost:
		var needed: int = int(cost[res])
		var owned: int = GameManager.stored_resources.get(res.id, 0)
		if GameManager.expedition_started:
			owned += GameManager.expedition_player_resources.get(res.id, 0) + GameManager.expedition_resources_deposited.get(res.id, 0)
		var icon_bb := "[img=20]%s[/img] " % res.icon.resource_path if res.icon else ""
		var col := "#33E633" if owned >= needed else "#FFFFFF"
		lines.append("%s[color=%s]%d / %d[/color]" % [icon_bb, col, owned, needed])
	_cost.text = "\n".join(lines)
	show()
