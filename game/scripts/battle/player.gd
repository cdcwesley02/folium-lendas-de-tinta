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


func step(delta: float, arena: Rect2, stun: StunScript, can_play: bool) -> Array[CardScript]:
	if stun.is_stunned():
		return []

	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	position = (position + direction * move_speed * delta).clamp(arena.position, arena.end)
	if Input.is_action_just_pressed("deck_prev"):
		deck.prev()
	if Input.is_action_just_pressed("deck_next"):
		deck.next()

	if Input.is_action_just_pressed("store_card") and card_slots.can_store(deck.top()):
		card_slots.store(deck.take_top())

	var holding_reload: bool = deck.is_empty_slot() and Input.is_action_pressed("attack")
	if not holding_reload:
		cancel_reload()

	if can_play and card_slots.is_full() and Input.is_action_just_pressed("combo"):
		var cards: Array[CardScript] = card_slots.take_all()
		deck.mark_used(cards)
		return cards

	if holding_reload:
		_held_seconds += delta
		if _held_seconds >= reload_hold_seconds:
			deck.reload()
			cancel_reload()
		return []

	if can_play and Input.is_action_just_pressed("attack"):
		return [deck.use_top()]
	return []
