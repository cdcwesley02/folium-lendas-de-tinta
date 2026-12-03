extends Control

const BalanceScript = preload("res://scripts/rules/balance.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const COMBO_ORDER: Array[String] = ["folium", "atramentum", "tempestas", "finis", "vacuum"]
const COMBO_MEANINGS: Dictionary = {
	"folium": "página",
	"atramentum": "tinta",
	"tempestas": "tempestade",
	"finis": "fim",
	"vacuum": "vazio",
}

@onready var _rows: VBoxContainer = $Center/Content/Rows
@onready var _footer: Label = $Center/Content/Footer
@onready var _back_button: Button = $Center/Content/Back


func _ready() -> void:
	var profile: Profile = ProfileScript.shared()
	var balance: Balance = BalanceScript.new()
	var discovered_count: int = 0
	for combo_name: String in COMBO_ORDER:
		var discovered: bool = profile.discovered_combos.has(combo_name)
		var entry: Label = Label.new()
		entry.custom_minimum_size = Vector2(720, 58)
		entry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		entry.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if discovered:
			entry.text = _revealed_text(combo_name, balance)
			entry.add_theme_color_override("font_color", Color(0.91, 0.93, 0.96, 1.0))
			entry.add_theme_font_size_override("font_size", 21)
			discovered_count += 1
		else:
			entry.text = "???\nJogue um combo para descobrir"
			entry.add_theme_color_override("font_color", Color(0.64, 0.7, 0.78, 1.0))
			entry.add_theme_font_size_override("font_size", 17)
		_rows.add_child(entry)
	_footer.text = "Descobertos: %d/%d" % [discovered_count, COMBO_ORDER.size()]
	_back_button.pressed.connect(_return_to_menu)
	_back_button.grab_focus()


func _revealed_text(combo_name: String, balance: Balance) -> String:
	var name: String = combo_name.capitalize()
	var meaning: String = COMBO_MEANINGS[combo_name]
	var band: Array = balance.get_value("combos.%s" % combo_name)
	var sum_text: String = "soma %d" % int(band[0])
	if int(band[0]) != int(band[1]):
		sum_text = "soma %d a %d" % [int(band[0]), int(band[1])]
	if combo_name == "finis":
		return "%s — %s — %s (três 9)" % [name, meaning, sum_text]
	if combo_name == "vacuum":
		return "%s — %s — %s (três 0; qualquer combinação o quebra)" % [name, meaning, sum_text]
	return "%s — %s — %s" % [name, meaning, sum_text]


func _return_to_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var viewport: Viewport = get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()
		_return_to_menu()
