class_name LayerData
extends Resource

## One layer of a planet: the rocks it spawns and its hazards. The planet scene and
## the level select both read this file, so the menu can't differ from what spawns.

## One entry per rock type.
@export var entries: Array[SpawnEntry] = []
@export var drain_rate_multiplier: float = 1.0
@export var conditions: Array[LevelCondition] = []


## rock scene -> weight, skills applied.
func get_effective_weights() -> Dictionary:
	var out := {}
	for e in entries:
		if not e or not e.scene:
			continue
		var w := e.weight
		if e.weight_stat != "":
			w = SkillModifiers.get_modified_stat(e.weight_stat, w)
			if not BaseValuesDB.BASE_VALUES.has(e.weight_stat):
				push_warning("LayerData: unknown weight_stat '%s' in %s" % [e.weight_stat, resource_path.get_file()])
		out[e.scene] = maxf(w, 0.0)
	return out
