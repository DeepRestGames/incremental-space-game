class_name ProcessorTooltip
extends PanelContainer

@onready var _recipe_row: HBoxContainer = %RecipeRow
@onready var _in_text: Label = %InText
@onready var _in_icon: TextureRect = %InIcon
@onready var _out_text: Label = %OutText
@onready var _out_icon: TextureRect = %OutIcon
@onready var _desc_label: RichTextLabel = %DescLabel
@onready var _title_label: Label = %TitleLabel

func show_text(anchor: Control, text: String) -> void:
	_recipe_row.hide()
	_title_label.hide()
	_desc_label.text = text
	_desc_label.show()
	_place_below(anchor)


func show_recipe(anchor: Control, recipe: ConversionRecipe) -> void:
	var mat: ResourceType = recipe.input_type()
	_in_text.text = "%dx" % recipe.input_amount()
	_in_icon.texture = mat.icon if mat else null
	_out_text.text = "→ %dx" % recipe.output_amount
	_out_icon.texture = recipe.output.icon if recipe.output else null
	_recipe_row.show()
	_title_label.hide()
	_desc_label.text = mat.description if mat else ""
	_desc_label.visible = _desc_label.text != ""
	_place_below(anchor)


func show_resource(anchor: Control, type: ResourceType) -> void:
	_recipe_row.hide()
	_title_label.text = type.display_name
	_title_label.hide()
	_desc_label.text = type.description
	# Currencies (e.g. White Chip) have no description yet → hide label to avoid a blank row.
	_desc_label.visible = type.description != ""
	_place_below(anchor)


func _place_below(anchor: Control) -> void:
	show()
	reset_size()
	var rect: Rect2 = anchor.get_global_rect()
	var vp: Vector2 = get_viewport_rect().size
	# Keep 12 px inside left/right screen edges (column 0 of InventoryPanel sits near x = 76).
	var x: float = clampf(rect.get_center().x - size.x * 0.5, 12.0, maxf(12.0, vp.x - size.x - 12.0))
	var y: float = rect.end.y + 15.0
	# Overflows bottom edge (InventoryPanel or 4th processor row) → flip above the slot.
	if y + size.y > vp.y - 12.0:
		y = rect.position.y - size.y - 15.0
	global_position = Vector2(x, y)
