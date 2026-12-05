extends Control

const BalanceScript = preload("res://scripts/rules/balance.gd")
const BookEntryScript = preload("res://scripts/rules/book_entry.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const RunSaveScript = preload("res://scripts/rules/run_save.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const MENU_SCENE_PATH: String = "res://scenes/menu/main_menu.tscn"
const DIALOGUE_SCENE_PATH: String = "res://scenes/story/dialogue.tscn"
const FLOOR_MARGIN: float = 40.0
const FLOOR_TOP: float = 104.0
const FLOOR_BOTTOM_MARGIN: float = 56.0
const PLAYER_SIZE: Vector2 = Vector2(30.0, 36.0)
const PEDESTAL_SIZE: Vector2 = Vector2(112.0, 72.0)

var _floor_rect: Rect2
var _player: ColorRect
var _pedestal: ColorRect
var _panel_overlay: ColorRect
var _status: Label
var _move_speed: float = 180.0


static func is_near_pedestal(player_rect: Rect2, pedestal_rect: Rect2, radius: float = 88.0) -> bool:
	return player_rect.get_center().distance_to(pedestal_rect.get_center()) <= radius


static func clamp_to_floor(position: Vector2, floor_rect: Rect2, actor_size: Vector2) -> Vector2:
	return position.clamp(floor_rect.position, floor_rect.end - actor_size)


static func movement_direction(move_direction: Vector2, ui_direction: Vector2) -> Vector2:
	return move_direction if move_direction != Vector2.ZERO else ui_direction


static func should_interact(attack_just_pressed: bool, suppress_until_release: bool) -> bool:
	return attack_just_pressed and not suppress_until_release


func _ready() -> void:
	if ExploreRunScript.active:
		ExploreRunScript.active = false
		ExploreRunScript.defeat_summary_pending = false
	var balance: BalanceScript = BalanceScript.new()
	_move_speed = float(balance.get_value("player.move_speed"))
	var viewport_size: Vector2 = get_viewport_rect().size
	_floor_rect = Rect2(
		Vector2(FLOOR_MARGIN, FLOOR_TOP),
		Vector2(viewport_size.x - FLOOR_MARGIN * 2.0, viewport_size.y - FLOOR_TOP - FLOOR_BOTTOM_MARGIN)
	)
	_add_background()
	_add_floor()
	_pedestal = _make_marker("PEDESTAL", PEDESTAL_SIZE, Color(0.84, 0.66, 0.32, 1.0))
	_pedestal.position = Vector2(_floor_rect.get_center().x - PEDESTAL_SIZE.x * 0.5, _floor_rect.position.y + 110.0)
	add_child(_pedestal)
	_player = _make_marker("VOCÊ", PLAYER_SIZE, Color(0.33, 0.75, 0.96, 1.0))
	_player.position = clamp_to_floor(
		Vector2(_floor_rect.position.x + 70.0, _floor_rect.get_center().y), _floor_rect, PLAYER_SIZE
	)
	add_child(_player)
	_status = Label.new()
	_status.position = Vector2(40.0, 56.0)
	_status.text = "Átrio  ·  WASD/setas mover  ·  J interagir  ·  Esc voltar"
	add_child(_status)
	_create_pedestal_panel()


func _physics_process(delta: float) -> void:
	if _is_panel_open():
		return
	var move_direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var ui_direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction: Vector2 = movement_direction(move_direction, ui_direction)
	if direction != Vector2.ZERO:
		_player.position = clamp_to_floor(_player.position + direction * _move_speed * delta, _floor_rect, _player.size)
	if should_interact(AttackGuard.just_pressed(), AttackGuard.is_blocked()):
		if is_near_pedestal(_player.get_rect(), _pedestal.get_rect()):
			_open_pedestal_panel()
		else:
			_status.text = "Chegue perto do Pedestal para escolher um livro."


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _is_panel_open():
		_close_pedestal_panel()
	else:
		ExploreRunScript.active = false
		ExploreRunScript.defeat_summary_pending = false
		BookEntryScript.enter_from_menu()
		get_tree().change_scene_to_file(MENU_SCENE_PATH)


func _is_panel_open() -> bool:
	return is_instance_valid(_panel_overlay) and _panel_overlay.visible


func _add_background() -> void:
	var background: ColorRect = ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.071, 0.102, 0.141, 1.0)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	move_child(background, 0)


func _add_floor() -> void:
	var floor: ColorRect = ColorRect.new()
	floor.position = _floor_rect.position
	floor.size = _floor_rect.size
	floor.color = Color(0.11, 0.14, 0.16, 1.0)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor)


func _make_marker(text: String, marker_size: Vector2, color: Color) -> ColorRect:
	var marker: ColorRect = ColorRect.new()
	marker.size = marker_size
	marker.color = color
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.035, 0.055, 0.075, 1.0))
	label.add_theme_font_size_override("font_size", 14)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(label)
	return marker


func _create_pedestal_panel() -> void:
	_panel_overlay = ColorRect.new()
	_panel_overlay.name = "PedestalPanel"
	_panel_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_overlay.color = Color(0.0, 0.0, 0.0, 0.68)
	_panel_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel_overlay.hide()
	add_child(_panel_overlay)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "PanelContainer"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -190.0
	panel.offset_top = -90.0
	panel.offset_right = 190.0
	panel.offset_bottom = 90.0
	_panel_overlay.add_child(panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.name = "VBoxContainer"
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	var heading: Label = Label.new()
	heading.text = "Escolha um livro"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	if RunSaveScript.validate(ProfileScript.shared().book_run):
		var continue_button: Button = Button.new()
		continue_button.name = "ContinueBook"
		continue_button.text = "Continuar"
		continue_button.pressed.connect(_continue_book)
		content.add_child(continue_button)
	var book_button: Button = Button.new()
	book_button.name = "BookCurupira"
	book_button.text = "Livro do Curupira"
	book_button.pressed.connect(_enter_book)
	content.add_child(book_button)
	var cancel_button: Button = Button.new()
	cancel_button.name = "Cancel"
	cancel_button.text = "Cancelar"
	cancel_button.pressed.connect(_close_pedestal_panel)
	content.add_child(cancel_button)
	if RunSaveScript.validate(ProfileScript.shared().book_run):
		_panel_overlay.get_node("PanelContainer/VBoxContainer/ContinueBook").grab_focus()


func _open_pedestal_panel() -> void:
	_panel_overlay.show()
	var continue_button: Node = _panel_overlay.get_node_or_null("PanelContainer/VBoxContainer/ContinueBook")
	if continue_button is Button:
		(continue_button as Button).grab_focus()
	else:
		_panel_overlay.get_node("PanelContainer/VBoxContainer/BookCurupira").grab_focus()


func _close_pedestal_panel() -> void:
	_panel_overlay.hide()


func _enter_book() -> void:
	if RunSaveScript.validate(ProfileScript.shared().book_run):
		var confirmation: ConfirmationDialog = ConfirmationDialog.new()
		confirmation.dialog_text = "Começar do zero apaga só a tentativa salva do livro. Perfil, coleção e conquistas permanentes ficam."
		confirmation.confirmed.connect(_confirm_new_book)
		add_child(confirmation)
		confirmation.popup_centered()
		return
	_start_new_book()


func _confirm_new_book() -> void:
	var profile: ProfileScript = ProfileScript.shared()
	profile.book_run.clear()
	if profile.save() == OK:
		_start_new_book()


func _start_new_book() -> void:
	BookEntryScript.enter_from_atrio()
	var dialogue_script: Script = load("res://scripts/story/dialogue.gd")
	dialogue_script.call("configure", ["opening", "domovoi_intro"], "res://scenes/explore/explore.tscn", false)
	get_tree().change_scene_to_file(DIALOGUE_SCENE_PATH)


func _continue_book() -> void:
	if ExploreRunScript.restore_book_run(BalanceScript.new()):
		BookEntryScript.via_atrio = true
		get_tree().change_scene_to_file("res://scenes/explore/explore.tscn")
