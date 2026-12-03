extends Control

const BalanceScript = preload("res://scripts/rules/balance.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const DeckBuilderScript = preload("res://scripts/rules/deck_builder.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
static var return_scene_path: String = MAIN_MENU_SCENE

const TEXT_COLOR: Color = Color(0.91, 0.93, 0.96, 1.0)
const MUTED_COLOR: Color = Color(0.64, 0.7, 0.78, 1.0)
const ERROR_COLOR: Color = Color(1.0, 0.38, 0.34, 1.0)

@onready var _points_label: Label = $Margin/Content/Points
@onready var _collection_column: VBoxContainer = $Margin/Content/Columns/Collection
@onready var _deck_column: VBoxContainer = $Margin/Content/Columns/Deck
@onready var _notice_label: Label = $Margin/Content/Notice
@onready var _save_button: Button = $Margin/Content/Actions/Save
@onready var _back_button: Button = $Margin/Content/Actions/Back

var _profile: Profile
var _builder: DeckBuilder
var _zero_cost: int
var _minimum_points: int
var _collection_labels: Array[Label] = []
var _deck_labels: Array[Label] = []
var _add_buttons: Array[Button] = []
var _remove_buttons: Array[Button] = []


func _ready() -> void:
	var balance: Balance = BalanceScript.new()
	_profile = ProfileScript.shared()
	_zero_cost = int(balance.get_value("cards.zero_cost"))
	var point_limit: int = int(balance.get_value("player.card_points_start"))
	var point_limit_bonus: int = _profile.card_point_upgrades * int(balance.get_value("player.card_points_per_level"))
	var minimum_ratio: float = float(balance.get_value("deck.min_points_ratio"))
	_builder = DeckBuilderScript.new(
		_profile.collection, _profile.deck, _zero_cost, point_limit, minimum_ratio, point_limit_bonus
	) as DeckBuilder
	_minimum_points = int(ceilf(float(point_limit + point_limit_bonus) * minimum_ratio))
	_create_rows(_zero_cost)
	_save_button.pressed.connect(_save_and_return)
	_back_button.pressed.connect(_return_to_menu)
	_update_view()
	if not _add_buttons.is_empty():
		_add_buttons[0].grab_focus()


func _create_rows(zero_cost: int) -> void:
	_collection_column.add_child(_make_heading("Coleção"))
	_deck_column.add_child(_make_heading("Deck"))
	for number: int in range(10):
		var card: Card = CardScript.new(number)
		var collection_row: HBoxContainer = HBoxContainer.new()
		collection_row.custom_minimum_size.y = 38
		var collection_label: Label = _make_row_label()
		collection_row.add_child(collection_label)
		var add_button: Button = _make_card_button("+")
		add_button.pressed.connect(_add_card.bind(number, card.deck_cost(zero_cost)))
		collection_row.add_child(add_button)
		_collection_column.add_child(collection_row)
		_collection_labels.append(collection_label)
		_add_buttons.append(add_button)

		var deck_row: HBoxContainer = HBoxContainer.new()
		deck_row.custom_minimum_size.y = 38
		var deck_label: Label = _make_row_label()
		deck_row.add_child(deck_label)
		var remove_button: Button = _make_card_button("−")
		remove_button.pressed.connect(_remove_card.bind(number))
		deck_row.add_child(remove_button)
		_deck_column.add_child(deck_row)
		_deck_labels.append(deck_label)
		_remove_buttons.append(remove_button)


func _make_heading(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.custom_minimum_size.y = 34
	label.add_theme_color_override("font_color", Color(0.686, 0.9, 0.961, 1.0))
	label.add_theme_font_size_override("font_size", 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _make_row_label() -> Label:
	var label: Label = Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_font_size_override("font_size", 17)
	return label


func _make_card_button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(54, 38)
	button.add_theme_font_size_override("font_size", 20)
	return button


func _add_card(number: int, cost: int) -> void:
	if _builder.count_in_deck(number) >= _builder.count_in_collection(number):
		_set_notice("Não há cópias dessa carta disponíveis.", false)
		return
	if _builder.points() + cost > _builder.limit():
		_set_notice("Limite de %d pontos atingido. A carta não foi adicionada." % _builder.limit(), true)
		return
	if not _builder.add(number):
		_set_notice("Não foi possível adicionar essa carta.", true)
		return
	_set_notice("", false)
	_update_view()


func _remove_card(number: int) -> void:
	if _builder.remove(number):
		_set_notice("", false)
		_update_view()


func _update_view() -> void:
	var total_cards: int = 0
	for number: int in range(10):
		var owned: int = _builder.count_in_collection(number)
		var in_deck: int = _builder.count_in_deck(number)
		var card: Card = CardScript.new(number)
		var cost: int = card.deck_cost(_zero_cost)
		_collection_labels[number].text = "%d   custo %d   coleção %d" % [number, cost, owned]
		_deck_labels[number].text = "%d   no deck %d/%d" % [number, in_deck, owned]
		_add_buttons[number].disabled = in_deck >= owned
		_remove_buttons[number].disabled = in_deck <= 0
		total_cards += in_deck
	_points_label.text = "Pontos: %d/%d (mín. %d)   •   Cartas: %d" % [
		_builder.points(), _builder.limit(), _minimum_points, total_cards,
	]
	_save_button.disabled = not _builder.can_battle()
	if not _builder.can_battle() and _notice_label.text.is_empty():
		if _builder.points() > _builder.limit():
			_notice_label.text = "Remova cartas até ficar dentro de %d pontos." % _builder.limit()
		else:
			_notice_label.text = "Adicione cartas até alcançar o mínimo para batalhar."
		_notice_label.add_theme_color_override("font_color", MUTED_COLOR)


func _set_notice(message: String, is_error: bool) -> void:
	_notice_label.text = message
	_notice_label.add_theme_color_override("font_color", ERROR_COLOR if is_error else MUTED_COLOR)
	_points_label.add_theme_color_override("font_color", ERROR_COLOR if is_error else TEXT_COLOR)


func _save_and_return() -> void:
	if not _builder.can_battle():
		return
	var previous_deck: Array[String] = _profile.deck.duplicate()
	_profile.deck = _builder.to_counts()
	var error: Error = _profile.save()
	if error != OK:
		_profile.deck = previous_deck
		_set_notice("Falha ao salvar o deck: %s" % error_string(error), true)
		return
	_leave_editor()


func _return_to_menu() -> void:
	_leave_editor()


func _leave_editor() -> void:
	var destination: String = return_scene_path
	return_scene_path = MAIN_MENU_SCENE
	get_tree().change_scene_to_file(destination)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var viewport: Viewport = get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()
		_return_to_menu()
