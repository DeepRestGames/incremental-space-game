@tool
class_name LevelData
extends Resource

## How a planet appears in the level select, and which scene it loads.

@export var id: StringName
@export var display_name: String
## Skill id required to travel here (empty = unlocked from the start).
@export var unlock_skill: String = ""
## A path, not a PackedScene: a PackedScene field would load the whole planet
## (and everything in it) the moment LevelDB is first touched.
@export_file("*.tscn") var scene_path: String
@export var planet_texture: Texture2D

#region layers
## Layers under the surface, top to bottom: depth 1 is layer_paths[0].
## Each one is a scene that inherits BaseLevel, exactly like the surface.
@export_file("*.tscn") var layer_paths: Array[String] = []

## Rocks and hazards, one LayerData file per depth: 0 = surface, 1 = first layer below, ...
## Paths for the same reason as scene_path.
@export_file("*.tres") var data_paths: Array[String] = []

## Scene for a depth: 0 = surface, 1 = first layer below, ...
## Empty string if the planet doesn't go that deep.
func get_scene_path_at(depth: int) -> String:
	if depth == 0:
		return scene_path
	if depth < 0 or depth > layer_paths.size():
		return ""
	return layer_paths[depth - 1]


func has_layer_below(depth: int) -> bool:
	return get_scene_path_at(depth + 1) != ""
#endregion

## Shown in the level select either way; only playable ones can be picked.
func is_playable() -> bool:
	return scene_path != ""
	
## Turns `unlock_skill` into a dropdown of all SkillDB ids (plus "" for none).
func _validate_property(property: Dictionary) -> void:
	if property.name != "unlock_skill":
		return
	var options: Array[String] = [""]
	for skill_id in SkillDB.DATABASE:
		options.append(skill_id)
	property.hint = PROPERTY_HINT_ENUM
	property.hint_string = ",".join(options)
