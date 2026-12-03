extends Control

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")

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
@onready var _player_airborne_number: Label = $PlayerAirborne/Number
@onready var _enemy_airborne: ColorRect = $EnemyAirborne
@onready var _enemy_airborne_number: Label = $EnemyAirborne/Number


func set_max_hp(player_hp: float, enemy_hp: float) -> void:
	_player_bar.max_value = player_hp
	_enemy_bar.max_value = enemy_hp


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


func show_airborne(
	player_card: CardScript, player_progress: float, enemy_card: CardScript, enemy_progress: float
) -> void:
	_show_flying_card(
		player_card, player_progress, _top_slot, _player_airborne, _player_airborne_number,
		size * Vector2(0.445, 0.4)
	)
	_show_flying_card(
		enemy_card, enemy_progress, _enemy_slot, _enemy_airborne, _enemy_airborne_number,
		size * Vector2(0.555, 0.4)
	)


func _show_flying_card(
	card: CardScript, progress: float, slot: ColorRect, copy: ColorRect, number_label: Label, destination: Vector2
) -> void:
	copy.visible = card != null
	if card == null:
		return

	copy.size = slot.size
	var origin: Vector2 = slot.get_global_rect().get_center() - global_position
	copy.position = origin.lerp(destination, progress) - copy.size * 0.5
	number_label.text = _card_text(card)


func show_hp(player_hp: float, enemy_hp: float, enemy_position: Vector2) -> void:
	_player_bar.value = player_hp
	_player_hp.text = "HP %s/%s" % [_hp_amount(player_hp), _hp_amount(_player_bar.max_value)]
	_enemy_bar.value = enemy_hp
	_enemy_hp.text = "HP %s/%s" % [_hp_amount(enemy_hp), _hp_amount(_enemy_bar.max_value)]

	var origin: Vector2 = enemy_position - Vector2(_enemy_health.size.x * 0.5, 112.0)
	_enemy_health.position = origin.clamp(Vector2.ZERO, (size - _enemy_health.size).max(Vector2.ZERO))


func _card_text(card: CardScript) -> String:
	if card == null:
		return ""
	return "I" if card.type == CardScript.Type.ITEM else str(card.number)


func _hp_amount(value: float) -> String:
	return str(int(value)) if value == floorf(value) else str(value)
