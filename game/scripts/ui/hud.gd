extends Control

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const CardSlotsScript = preload("res://scripts/rules/card_slots.gd")
const COMBO_CARD_GAP: float = 8.0
const TRIPLE_COLOR: Color = Color(1.0, 0.87, 0.4)
const DISCOVERY_NOTICE_SECONDS: float = 1.5

@onready var _previous: ColorRect = $Carousel/Previous
@onready var _previous_number: Label = $Carousel/Previous/Number
@onready var _top_slot: ColorRect = $Carousel/Top
@onready var _top_number: Label = $Carousel/Top/Number
@onready var _next: ColorRect = $Carousel/Next
@onready var _next_number: Label = $Carousel/Next/Number
@onready var _card_count: Label = $Carousel/CardCount
@onready var _reload: ProgressBar = $Carousel/Reload
@onready var _reload_hint: Label = $Carousel/ReloadHint
@onready var _player_bar: ProgressBar = $PlayerHealth/Bar
@onready var _player_hp: Label = $PlayerHealth/HP
@onready var _enemy_health: Control = $EnemyHealth
@onready var _enemy_bar: ProgressBar = $EnemyHealth/Bar
@onready var _enemy_hp: Label = $EnemyHealth/HP
@onready var _enemy_slot: ColorRect = $EnemyDeck
@onready var _player_airborne: ColorRect = $PlayerAirborne
@onready var _enemy_airborne: ColorRect = $EnemyAirborne
@onready var _stored_slots: Array[ColorRect] = [$Carousel/Stored/First, $Carousel/Stored/Second, $Carousel/Stored/Third]
@onready var _combo_airborne: Control = $ComboAirborne
@onready var _combo_cards: Array[ColorRect] = [$ComboAirborne/First, $ComboAirborne/Second, $ComboAirborne/Third]
@onready var _combo_title: Label = $ComboAirborne/Title
@onready var _discovery_notice: Label = $DiscoveryNotice
@onready var _discovery_timer: Timer = $DiscoveryTimer


func set_max_hp(player_hp: float, enemy_hp: float) -> void:
	_player_bar.max_value = player_hp
	_enemy_bar.max_value = enemy_hp


func show_discovery(combo_name: String) -> void:
	_discovery_notice.text = "Combo descoberto!\n%s" % combo_name
	_discovery_notice.show()
	_discovery_timer.start(DISCOVERY_NOTICE_SECONDS)


func show_deck(deck: DeckScript, reload_progress: float) -> void:
	var previous: CardScript = deck.peek_prev()
	var top: CardScript = deck.top()
	var next: CardScript = deck.peek_next()
	_previous.visible = previous != null
	_previous_number.text = _card_text(previous)
	_top_number.text = "VAZIA" if top == null else _card_text(top)
	_next.visible = next != null
	_next_number.text = _card_text(next)
	_card_count.text = "Cartas: %d" % deck.size()
	_reload_hint.visible = top == null
	_reload.value = reload_progress
	_reload.visible = top == null and reload_progress > 0.0


func show_slots(slots: CardSlotsScript) -> void:
	for index: int in range(_stored_slots.size()):
		var number_label: Label = _stored_slots[index].get_node("Number")
		number_label.text = _card_text(slots.peek(index))


func show_airborne(
	player_cards: Array[CardScript], player_combo: ComboScript.Result, player_progress: float,
	enemy_cards: Array[CardScript], enemy_combo: ComboScript.Result, enemy_progress: float
) -> void:
	_show_flying_card(
		player_cards[0] if player_cards.size() == 1 else null,
		player_progress, _player_airborne, _top_slot.size, _slot_center(_top_slot),
		size * Vector2(0.445, 0.4)
	)
	_show_flying_card(
		enemy_cards[0] if enemy_cards.size() == 1 else null,
		enemy_progress, _enemy_airborne, _enemy_slot.size, _slot_center(_enemy_slot),
		size * Vector2(0.555, 0.4)
	)
	# O choque deixa no máximo um lance no ar.
	if enemy_combo != null:
		_show_combo(enemy_cards, enemy_combo, enemy_progress, true)
	else:
		_show_combo(player_cards, player_combo, player_progress, false)


func _show_combo(cards: Array[CardScript], combo: ComboScript.Result, progress: float, from_enemy: bool) -> void:
	_combo_airborne.visible = combo != null
	if combo == null:
		return

	var destination: Vector2 = size * Vector2(0.58 if from_enemy else 0.42, 0.4)
	var card_color: Color = _enemy_airborne.color if from_enemy else _player_airborne.color
	var card_size: Vector2 = _stored_slots[0].size
	var middle_index: int = floori(ComboScript.CARD_COUNT * 0.5)
	var card_stride: float = card_size.x + COMBO_CARD_GAP
	var enemy_origin: Vector2 = _slot_center(_enemy_slot)
	enemy_origin.x = minf(enemy_origin.x, size.x - card_size.x * 0.5 - card_stride * middle_index)

	for index: int in range(_combo_cards.size()):
		var offset: Vector2 = Vector2((index - middle_index) * card_stride, 0.0)
		var origin: Vector2 = enemy_origin + offset if from_enemy else _slot_center(_stored_slots[index])
		var copy: ColorRect = _combo_cards[index]
		copy.color = card_color
		_show_flying_card(cards[index], progress, copy, card_size, origin, destination + offset)
	var middle: ColorRect = _combo_cards[middle_index]
	_combo_title.text = "%s  x%s" % [combo.name, _hp_amount(combo.triple_bonus)] if combo.is_triple else combo.name
	_combo_title.modulate = TRIPLE_COLOR if combo.is_triple else Color.WHITE
	_combo_title.position = middle.position + Vector2((middle.size.x - _combo_title.size.x) * 0.5, -_combo_title.size.y)


func _show_flying_card(
	card: CardScript, progress: float, copy: ColorRect, card_size: Vector2, origin: Vector2, destination: Vector2
) -> void:
	copy.visible = card != null
	if card == null:
		return

	copy.size = card_size
	copy.position = origin.lerp(destination, progress) - card_size * 0.5
	var number_label: Label = copy.get_node("Number")
	number_label.text = _card_text(card)


func _slot_center(slot: ColorRect) -> Vector2:
	return slot.get_global_rect().get_center() - global_position


func show_hp(player_hp: float, enemy_hp: float, enemy_position: Vector2) -> void:
	_player_bar.value = player_hp
	_player_hp.text = "HP %s/%s" % [_hp_amount(player_hp), _hp_amount(_player_bar.max_value)]
	_enemy_bar.value = enemy_hp
	_enemy_hp.text = "HP %s/%s" % [_hp_amount(enemy_hp), _hp_amount(_enemy_bar.max_value)]

	var origin: Vector2 = enemy_position - Vector2(_enemy_health.size.x * 0.5, 112.0)
	_enemy_health.position = origin.clamp(Vector2.ZERO, (size - _enemy_health.size).max(Vector2.ZERO))
	if _combo_airborne.visible:
		var combo_bounds: Rect2 = _combo_title.get_global_rect()
		combo_bounds = combo_bounds.merge(_combo_cards.front().get_global_rect())
		combo_bounds = combo_bounds.merge(_combo_cards.back().get_global_rect())
		if combo_bounds.intersects(_enemy_health.get_global_rect()):
			_enemy_health.position.y = maxf(
				combo_bounds.position.y - global_position.y - _enemy_health.size.y - COMBO_CARD_GAP, 0.0
			)


func _card_text(card: CardScript) -> String:
	if card == null:
		return ""
	return "I" if card.type == CardScript.Type.ITEM else str(card.number)


func _hp_amount(value: float) -> String:
	return str(int(value)) if value == floorf(value) else str(value)
