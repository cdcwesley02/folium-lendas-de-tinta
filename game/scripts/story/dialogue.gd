extends Control

const ProfileScript = preload("res://scripts/rules/profile.gd")
const TEXT_PATH: String = "res://data/chapter1_text.json"

static var _segments: Array[String] = []
static var _next_scene: String = ""
static var _marks_chapter_complete: bool = false

var _lines: Array = []
var _line_index: int = 0
var _speaker: Label
var _dialogue: Label
var _continue_button: Button
var _name_square: ColorRect


static func configure(segments: Array, next_scene: String, marks_chapter_complete: bool) -> void:
	_segments.clear()
	for segment: Variant in segments:
		_segments.append(str(segment))
	_next_scene = next_scene
	_marks_chapter_complete = marks_chapter_complete


func _ready() -> void:
	_build_ui()
	var file: FileAccess = FileAccess.open(TEXT_PATH, FileAccess.READ)
	if file == null:
		push_error("Não foi possível abrir os diálogos do Capítulo 1.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_error("Arquivo de diálogos do Capítulo 1 inválido.")
		return
	for segment: String in _segments:
		var lines: Variant = parsed.get(segment, [])
		if lines is Array:
			_lines.append_array(lines)
	_show_line()


func _build_ui() -> void:
	var background: ColorRect = ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.035, 0.055, 0.075, 1.0)
	add_child(background)
	var panel: VBoxContainer = VBoxContainer.new()
	panel.anchor_left = 0.12
	panel.anchor_top = 0.66
	panel.anchor_right = 0.88
	panel.anchor_bottom = 0.93
	panel.add_theme_constant_override("separation", 12)
	add_child(panel)
	var speaker_row: HBoxContainer = HBoxContainer.new()
	panel.add_child(speaker_row)
	_name_square = ColorRect.new()
	_name_square.custom_minimum_size = Vector2(18, 18)
	_name_square.color = Color(0.48, 0.72, 0.86, 1.0)
	speaker_row.add_child(_name_square)
	_speaker = Label.new()
	speaker_row.add_child(_speaker)
	_dialogue = Label.new()
	_dialogue.custom_minimum_size = Vector2(0, 72)
	_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_dialogue)
	_continue_button = Button.new()
	_continue_button.text = "Continuar"
	_continue_button.pressed.connect(_advance)
	panel.add_child(_continue_button)
	_continue_button.grab_focus()


func _show_line() -> void:
	if _line_index >= _lines.size():
		_finish()
		return
	var line: Variant = _lines[_line_index]
	if not line is Dictionary:
		_line_index += 1
		_show_line()
		return
	var name: String = str(line.get("speaker", "NARRADOR"))
	_speaker.text = name
	_name_square.visible = name == "DOMOVOI"
	_dialogue.text = str(line.get("text", ""))


func _advance() -> void:
	if _line_index >= _lines.size():
		_finish()
		return
	_line_index += 1
	_show_line()


func _finish() -> void:
	if _marks_chapter_complete:
		var profile: ProfileScript = ProfileScript.shared()
		profile.chapter1_done = true
		var save_error: Error = profile.save()
		if save_error != OK:
			push_warning("Falha ao salvar a conclusao do Capitulo 1: %s." % error_string(save_error))
			_dialogue.text = "Falha ao salvar a conclusao. Pressione J para tentar novamente."
			_continue_button.text = "Tentar salvar novamente"
			return
	get_tree().change_scene_to_file(_next_scene)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return
	if event.is_action_pressed("attack"):
		var viewport: Viewport = get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()
		_advance()
