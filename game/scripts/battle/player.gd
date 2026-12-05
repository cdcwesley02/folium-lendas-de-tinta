extends Node2D

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const StunScript = preload("res://scripts/rules/stun.gd")
const CardSlotsScript = preload("res://scripts/rules/card_slots.gd")

var deck: DeckScript
var card_slots: CardSlotsScript = CardSlotsScript.new()
var move_speed: float
var reload_hold_seconds: float
var _held_seconds: float = 0.0


func reload_progress() -> float:
	return _held_seconds / reload_hold_seconds if reload_hold_seconds > 0.0 else 0.0


func cancel_reload() -> void:
	_held_seconds = 0.0


func step(
	delta: float, arena: Rect2, stun: StunScript, can_play: bool, combo_released: bool = true
) -> Array[CardScript]:
	if stun.is_stunned():
		return []

	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	position = (position + direction * move_speed * delta).clamp(arena.position, arena.end)
	if Input.is_action_just_pressed("deck_prev"):
		deck.prev()
	if Input.is_action_just_pressed("deck_next"):
		deck.next()
	return process_actions(
		delta,
		can_play,
		Input.is_action_just_pressed("store_card"),
		Input.is_action_pressed("attack"),
		Input.is_action_just_pressed("attack"),
		combo_released
	)


func process_actions(
	delta: float, can_play: bool, store_pressed: bool, attack_held: bool, attack_pressed: bool,
	combo_released: bool = true
) -> Array[CardScript]:
	var holding_reload: bool = deck.is_empty_slot() and attack_held
	if not holding_reload:
		cancel_reload()

	if store_pressed:
		var stored_or_played: Array[CardScript] = store_or_play(can_play, combo_released)
		if not stored_or_played.is_empty():
			return stored_or_played

	if holding_reload:
		_held_seconds += delta
		if _held_seconds >= reload_hold_seconds:
			deck.reload()
			cancel_reload()
		return []

	if can_play and attack_pressed:
		return [deck.use_top()]
	return []


func store_or_play(can_play: bool, combo_released: bool = true) -> Array[CardScript]:
	if card_slots.is_full():
		if not can_play or not combo_released:
			return []
		var combo_cards: Array[CardScript] = card_slots.take_all()
		deck.mark_used(combo_cards)
		return combo_cards
	if card_slots.can_store(deck.top()):
		card_slots.store(deck.take_top())
	return []
