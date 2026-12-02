extends Node2D

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")

var deck: DeckScript
var move_speed: float
var reload_hold_seconds: float
var _held_seconds: float = 0.0


func reload_progress() -> float:
	return _held_seconds / reload_hold_seconds if reload_hold_seconds > 0.0 else 0.0


func step(delta: float, arena: Rect2, can_move: bool, can_play: bool) -> CardScript:
	if not can_move:
		_held_seconds = 0.0
		return null

	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	position = (position + direction * move_speed * delta).clamp(arena.position, arena.end)
	if Input.is_action_just_pressed("deck_prev"):
		deck.prev()
	if Input.is_action_just_pressed("deck_next"):
		deck.next()

	if deck.is_empty_slot() and Input.is_action_pressed("attack"):
		_held_seconds += delta
		if _held_seconds >= reload_hold_seconds:
			deck.reload()
			_held_seconds = 0.0
		return null

	_held_seconds = 0.0
	if can_play and Input.is_action_just_pressed("attack"):
		return deck.use_top()
	return null
