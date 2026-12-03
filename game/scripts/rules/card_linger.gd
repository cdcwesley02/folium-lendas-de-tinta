class_name CardLinger
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const TIME_EPSILON: float = 0.000001

var _cards: Array[CardScript] = []
var _remaining: float = 0.0


func start(cards: Array[CardScript], seconds: float) -> void:
	if cards.is_empty() or seconds <= 0.0:
		cancel()
		return
	_cards = cards.duplicate()
	_remaining = seconds


func tick(delta: float) -> void:
	if not is_active():
		return
	_remaining = maxf(_remaining - maxf(delta, 0.0), 0.0)
	if _remaining <= TIME_EPSILON:
		cancel()


func cards() -> Array[CardScript]:
	return _cards.duplicate()


func is_active() -> bool:
	return not _cards.is_empty() and _remaining > 0.0


func cancel() -> void:
	_cards.clear()
	_remaining = 0.0
