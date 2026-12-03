class_name LootBox
extends ColorRect

var opened: bool = false

func _ready() -> void:
	size = Vector2(48, 48)
	color = Color(0.42, 0.24, 0.12, 1.0)
	create_label("CAIXA")

func create_label(value: String) -> void:
	var label: Label = Label.new()
	label.text = value
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	add_child(label)

func break_box() -> bool:
	if opened:
		return false
	opened = true
	return true
