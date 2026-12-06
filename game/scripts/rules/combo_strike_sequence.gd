class_name ComboStrikeSequence
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const CARD_COUNT: int = 3
const TIME_EPSILON: float = 0.000001

var strike_duration: float = 0.2
var _cards: Array[CardScript] = []
var _elapsed: float = 0.0
var _index: int = -1
var _running: bool = false
var _start_pending: bool = false


func configure(seconds_per_strike: float) -> void:
	strike_duration = maxf(seconds_per_strike, 0.0)


func start(cards: Array[CardScript]) -> bool:
	cancel()
	if cards.size() != CARD_COUNT or strike_duration <= 0.0:
		return false
	_cards = cards.duplicate()
	_elapsed = 0.0
	_index = 0
	_running = true
	_start_pending = true
	return true


func advance(delta: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not _running:
		return events
	if _start_pending:
		events.append(_strike_event(0))
		_start_pending = false
	_elapsed = maxf(_elapsed + maxf(delta, 0.0), 0.0)
	while _running and _elapsed + TIME_EPSILON >= float(_index + 1) * strike_duration:
		if _index < CARD_COUNT - 1:
			_index += 1
			events.append(_strike_event(_index))
		else:
			_running = false
			_start_pending = false
			events.append({"type": "finished"})
	return events


func cancel() -> void:
	_cards.clear()
	_elapsed = 0.0
	_index = -1
	_running = false
	_start_pending = false


func is_running() -> bool:
	return _running


func current_index() -> int:
	return _index


func current_card() -> CardScript:
	if _index < 0 or _index >= _cards.size():
		return null
	return _cards[_index]


func _strike_event(index: int) -> Dictionary:
	return {"type": "strike_started", "index": index, "card": _cards[index]}
