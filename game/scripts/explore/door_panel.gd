class_name DoorPanel
extends Control

const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const DoorScript = preload("res://scripts/rules/door.gd")

signal confirmed(destination: Dictionary)

@onready var _cards_container: VBoxContainer = $Center/Panel/Content/Cards
@onready var _preview_label: Label = $Center/Panel/Content/Preview
@onready var _confirm_button: Button = $Center/Panel/Content/Actions/Confirm
@onready var _cancel_button: Button = $Center/Panel/Content/Actions/Cancel

var _hand: DoorHandScript
var _door: DoorScript
var _selected: DoorCardScript
var _boss_route: bool = false


func configure(hand: DoorHandScript, boss_route: bool = false) -> void:
	_hand = hand
	_boss_route = boss_route


func _ready() -> void:
	_door = DoorScript.new(_hand)
	var card_index: int = 0
	for card: DoorCardScript in _hand.cards():
		var page: Control = Control.new()
		page.name = "Page%d" % card_index
		page.custom_minimum_size = Vector2(390.0, 58.0)
		var paper: ColorRect = ColorRect.new()
		paper.name = "Paper"
		paper.position = Vector2(5.0, 4.0)
		paper.size = Vector2(380.0, 50.0)
		paper.color = Color("#eee2c8")
		paper.pivot_offset = paper.size * 0.5
		paper.rotation_degrees = -1.5 if card_index % 2 == 0 else 1.5
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(paper)

		var choice: Button = Button.new()
		choice.name = "Choice"
		choice.text = card.room_name()
		choice.custom_minimum_size = Vector2(390, 54)
		choice.add_theme_font_size_override("font_size", 21)
		choice.add_theme_color_override("font_color", Color("#382f25"))
		choice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var transparent: StyleBoxEmpty = StyleBoxEmpty.new()
		choice.add_theme_stylebox_override("normal", transparent)
		choice.add_theme_stylebox_override("hover", transparent)
		choice.add_theme_stylebox_override("pressed", transparent)
		var focus_outline: StyleBoxFlat = StyleBoxFlat.new()
		focus_outline.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		focus_outline.border_color = Color("#6f8759")
		focus_outline.set_border_width_all(2)
		choice.add_theme_stylebox_override("focus", focus_outline)
		choice.pressed.connect(_select_card.bind(card))
		page.add_child(choice)
		_cards_container.add_child(page)
		if _cards_container.get_child_count() == 1:
			choice.grab_focus()
		card_index += 1
	_confirm_button.pressed.connect(_confirm_selection)
	_cancel_button.pressed.connect(_cancel_selection)


func _select_card(card: DoorCardScript) -> void:
	_selected = card
	var destination: Variant = _door.preview(card, _boss_route)
	if destination == null:
		_selected = null
		_preview_label.text = "Esta carta não está mais na mão."
		_confirm_button.disabled = true
		return
	_preview_label.text = "Destino: %s" % destination["text"]
	_confirm_button.disabled = false
	_confirm_button.grab_focus()


func _confirm_selection() -> void:
	if _selected == null:
		return
	var card_name: String = _selected.room_name()
	var destination: Variant = _door.confirm(_selected, _boss_route)
	if destination == null:
		return
	destination["card_name"] = card_name
	confirmed.emit(destination)
	queue_free()


func _cancel_selection() -> void:
	_door.cancel()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var viewport: Viewport = get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()
		_cancel_selection()
