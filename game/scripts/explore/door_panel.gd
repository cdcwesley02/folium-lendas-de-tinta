class_name DoorPanel
extends Control

const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const DoorScript = preload("res://scripts/rules/door.gd")
const TYPE_ORDER: Array[int] = [
	DoorCardScript.RoomType.BATTLE,
	DoorCardScript.RoomType.TREASURE,
	DoorCardScript.RoomType.REST,
	DoorCardScript.RoomType.SHOP,
]
const CARD_SIZE: Vector2 = Vector2(142.0, 142.0)

signal confirmed(destination: Dictionary)

@onready var _cards_container: GridContainer = $Center/Panel/Content/Cards
@onready var _preview_label: Label = $Center/Panel/Content/Preview
@onready var _help_label: Label = $Center/Panel/Content/Help
@onready var _cancel_button: Button = $Center/Panel/Content/Actions/Cancel

var _hand: DoorHandScript
var _door: DoorScript
var _boss_route: bool = false
var _entries: Array[Dictionary] = []
var _card_buttons: Array[Button] = []
var _focused_index: int = -1
var _mouse_focus_only_index: int = -1
var _closed: bool = false


func configure(hand: DoorHandScript, boss_route: bool = false) -> void:
	_hand = hand
	_boss_route = boss_route


static func grid_entries(hand: DoorHandScript) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for room_type: int in TYPE_ORDER:
		var amount: int = hand.count(room_type) if hand != null else 0
		result.append({
			"room_type": room_type,
			"count": amount,
			"card": hand.first_of(room_type) if amount > 0 else null,
			"selectable": amount > 0,
		})
	return result


static func first_selectable(entries: Array[Dictionary]) -> int:
	for index: int in range(entries.size()):
		if bool(entries[index].get("selectable", false)):
			return index
	return -1


static func preview_entry(hand: DoorHandScript, door: DoorScript, entry: Dictionary, boss_route: bool) -> Variant:
	if hand == null or door == null or not bool(entry.get("selectable", false)):
		return null
	var card: DoorCardScript = entry.get("card") as DoorCardScript
	return door.preview(card, boss_route)


static func confirm_entry(hand: DoorHandScript, door: DoorScript, entry: Dictionary, boss_route: bool) -> Variant:
	if hand == null or door == null or not bool(entry.get("selectable", false)):
		return null
	var card: DoorCardScript = entry.get("card") as DoorCardScript
	if card == null or not hand.contains(card):
		return null
	var destination: Variant = door.confirm(card, boss_route)
	if destination != null:
		destination["card_name"] = card.room_name()
		destination["origin_id"] = card.origin_id
	return destination


static func missing_card_message() -> String:
	return "Esta carta n" + String.chr(227) + "o est" + String.chr(225) + " mais na m" + String.chr(227) + "o."


static func neighbor(entries: Array[Dictionary], index: int, direction: Vector2i) -> int:
	if entries.is_empty():
		return -1
	if index < 0 or index >= entries.size():
		return first_selectable(entries)
	if not bool(entries[index].get("selectable", false)):
		return first_selectable(entries)
	if direction == Vector2i.ZERO:
		return index
	var origin: Vector2i = Vector2i(index % 2, index / 2)
	var best_index: int = index
	var best_score: int = 2147483647
	for candidate: int in range(entries.size()):
		if candidate == index or not bool(entries[candidate].get("selectable", false)):
			continue
		var offset: Vector2i = Vector2i(candidate % 2, candidate / 2) - origin
		var forward: int = offset.x * direction.x + offset.y * direction.y
		if forward <= 0:
			continue
		var lateral: int = absi(offset.x * direction.y - offset.y * direction.x)
		var score: int = forward * 100 + lateral * 10 + absi(offset.x) + absi(offset.y)
		if score < best_score:
			best_score = score
			best_index = candidate
	return best_index


func _ready() -> void:
	_door = DoorScript.new(_hand)
	_cancel_button.pressed.connect(_cancel_selection)
	_entries = grid_entries(_hand)
	for index: int in range(_entries.size()):
		_add_card_button(index, _entries[index])
	_focused_index = first_selectable(_entries)
	if _focused_index >= 0:
		_set_focus(_focused_index)
		call_deferred("_refresh_focus_visual_after_layout")
	else:
		_preview_label.text = "Destino: —\nEstoque: 0 → 0"
		_cancel_button.grab_focus()


func _input(event: InputEvent) -> void:
	if _closed:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		_cancel_selection()
		get_viewport().set_input_as_handled()
		return
	var direction: Vector2i = Vector2i.ZERO
	if event.is_action_pressed("ui_left"):
		direction = Vector2i.LEFT
	elif event.is_action_pressed("ui_right"):
		direction = Vector2i.RIGHT
	elif event.is_action_pressed("ui_up"):
		direction = Vector2i.UP
	elif event.is_action_pressed("ui_down"):
		direction = Vector2i.DOWN
	if direction != Vector2i.ZERO:
		if _focused_index >= 0:
			_set_focus(neighbor(_entries, _focused_index, direction))
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("attack"):
		if _focused_index >= 0:
			AttackGuard.consume_event(event)
			_confirm_selection()
		get_viewport().set_input_as_handled()


func _add_card_button(index: int, entry: Dictionary) -> void:
	var room_type: int = int(entry["room_type"])
	var amount: int = int(entry["count"])
	var button: Button = Button.new()
	button.name = "Card%d" % index
	button.custom_minimum_size = CARD_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = amount == 0
	button.modulate = Color(1.0, 1.0, 1.0, 1.0 if amount > 0 else 0.4)
	button.add_theme_stylebox_override("normal", _card_style(Color("#eee2c8"), Color("#87765f"), 2))
	button.add_theme_stylebox_override("hover", _card_style(Color("#f5ebd8"), Color("#b49a70"), 2))
	button.add_theme_stylebox_override("pressed", _card_style(Color("#e5d6b8"), Color("#b49a70"), 2))
	button.add_theme_stylebox_override("disabled", _card_style(Color("#eee2c8"), Color("#87765f"), 2))
	button.button_down.connect(_on_card_button_down.bind(index))
	button.pressed.connect(_on_card_pressed.bind(index))
	_cards_container.add_child(button)
	_card_buttons.append(button)

	var banner: ColorRect = ColorRect.new()
	banner.position = Vector2(2.0, 2.0)
	banner.size = Vector2(CARD_SIZE.x - 4.0, 25.0)
	banner.color = _type_color(room_type)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(banner)

	var title: Label = Label.new()
	title.text = _type_name(room_type)
	title.position = Vector2(5.0, 48.0)
	title.size = Vector2(CARD_SIZE.x - 10.0, 48.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#302b25"))
	title.add_theme_font_size_override("font_size", 19)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title)

	var badge: Panel = Panel.new()
	badge.position = Vector2(CARD_SIZE.x - 45.0, 4.0)
	badge.size = Vector2(37.0, 37.0)
	var badge_style: StyleBoxFlat = StyleBoxFlat.new()
	badge_style.bg_color = Color("#42372b")
	badge_style.set_corner_radius_all(20)
	badge.add_theme_stylebox_override("panel", badge_style)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var count_label: Label = Label.new()
	count_label.text = str(amount)
	count_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_label.add_theme_color_override("font_color", Color.WHITE)
	count_label.add_theme_font_size_override("font_size", 19)
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(count_label)
	button.add_child(badge)


func _card_style(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(5)
	return style


func _set_focus(index: int) -> void:
	if index < 0 or index >= _entries.size() or not bool(_entries[index]["selectable"]):
		return
	_focused_index = index
	_update_focus_visuals()
	_update_preview()


func _update_focus_visuals() -> void:
	for button_index: int in range(_card_buttons.size()):
		var button: Button = _card_buttons[button_index]
		var selected: bool = button_index == _focused_index
		button.pivot_offset = CARD_SIZE * 0.5
		button.scale = Vector2.ONE * (1.04 if selected else 1.0)
		var border: Color = Color("#f4d66d") if selected else Color("#87765f")
		var border_width: int = 5 if selected else 2
		button.add_theme_stylebox_override("normal", _card_style(Color("#eee2c8"), border, border_width))
		button.add_theme_stylebox_override("hover", _card_style(Color("#f5ebd8"), border, border_width))
		button.add_theme_stylebox_override("pressed", _card_style(Color("#e5d6b8"), border, border_width))


func _refresh_focus_visual_after_layout() -> void:
	await get_tree().process_frame
	if is_inside_tree() and _focused_index >= 0:
		_update_focus_visuals()


func _update_preview() -> void:
	if _focused_index < 0:
		_preview_label.text = "Destino: —\nEstoque: 0 → 0"
		return
	var entry: Dictionary = _entries[_focused_index]
	var amount: int = _hand.count(int(entry["room_type"]))
	var destination: Variant = preview_entry(_hand, _door, entry, _boss_route)
	if destination == null:
		_preview_label.text = missing_card_message()
		return
	_preview_label.text = "Destino: %s\nEstoque: %d → %d" % [destination["text"], amount, amount - 1]


func _on_card_button_down(index: int) -> void:
	if _closed or index < 0 or index >= _entries.size() or not bool(_entries[index]["selectable"]):
		return
	_mouse_focus_only_index = index if index != _focused_index else -1
	if index != _focused_index:
		_set_focus(index)


func _on_card_pressed(index: int) -> void:
	if _closed or index < 0 or index >= _entries.size() or not bool(_entries[index]["selectable"]):
		return
	if _mouse_focus_only_index == index:
		_mouse_focus_only_index = -1
		_set_focus(index)
		return
	if index != _focused_index:
		_set_focus(index)
		return
	_confirm_selection()


func _confirm_selection() -> void:
	if _closed or _focused_index < 0:
		return
	var destination: Variant = confirm_entry(_hand, _door, _entries[_focused_index], _boss_route)
	if destination == null:
		_update_preview()
		return
	_closed = true
	confirmed.emit(destination)
	queue_free()


func _type_name(room_type: int) -> String:
	match room_type:
		DoorCardScript.RoomType.TREASURE:
			return "Tesouro"
		DoorCardScript.RoomType.REST:
			return "Descanso"
		DoorCardScript.RoomType.SHOP:
			return "Loja"
		_:
			return "Batalha"


func _type_color(room_type: int) -> Color:
	match room_type:
		DoorCardScript.RoomType.TREASURE:
			return Color("#d1a83f")
		DoorCardScript.RoomType.REST:
			return Color("#4e9b68")
		DoorCardScript.RoomType.SHOP:
			return Color("#4e7fc2")
		_:
			return Color("#c64d49")


func _cancel_selection() -> void:
	if _closed:
		return
	_closed = true
	_door.cancel()
	queue_free()


