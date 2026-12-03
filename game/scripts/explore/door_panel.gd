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
	for card: DoorCardScript in _hand.cards():
		var choice: Button = Button.new()
		choice.text = card.room_name()
		choice.custom_minimum_size = Vector2(390, 46)
		choice.add_theme_font_size_override("font_size", 19)
		choice.pressed.connect(_select_card.bind(card))
		_cards_container.add_child(choice)
		if _cards_container.get_child_count() == 1:
			choice.grab_focus()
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
	var destination: Variant = _door.confirm(_selected, _boss_route)
	if destination == null:
		return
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
