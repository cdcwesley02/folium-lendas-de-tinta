class_name LootChest
extends ColorRect

const LootScript = preload("res://scripts/rules/loot.gd")

var opened: bool = false

func _ready() -> void:
	size = Vector2(66, 48)
	set_chest_color(LootScript.ChestColor.RED)

func set_chest_color(chest_color: int) -> void:
	var label_text: String
	match chest_color:
		LootScript.ChestColor.RED:
			color = Color(0.82, 0.22, 0.2, 1.0)
			label_text = "BAU"
		LootScript.ChestColor.GREEN:
			color = Color(0.3, 0.72, 0.4, 1.0)
			label_text = "BAU"
		_:
			color = Color(0.9, 0.72, 0.22, 1.0)
			label_text = "BAU"
	if get_child_count() == 0:
		var label: Label = Label.new()
		label.name = "Label"
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 13)
		add_child(label)
	get_node("Label").text = label_text

func open() -> bool:
	if opened:
		return false
	opened = true
	return true
