class_name Deck
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")

var _cards: Array[CardScript]
var _restorable: Array[CardScript]
var _used: Array[CardScript] = []
var _initial_size: int
var _cards_lost: int
var _min_cards: int
var _reload_count: int = 0


func _init(cards: Array[CardScript], cards_lost: int, min_cards: int) -> void:
	_cards = cards.duplicate()
	_restorable = cards.duplicate()
	_initial_size = cards.size()
	_cards_lost = cards_lost
	_min_cards = min_cards


func top() -> CardScript:
	return null if is_empty_slot() else _cards.front()


func peek_prev() -> CardScript:
	return _cards.back() if size() > 1 else null


func peek_next() -> CardScript:
	return _cards[1] if size() > 1 else null


func size() -> int:
	return _cards.size()


func is_empty_slot() -> bool:
	return _cards.is_empty()


func next() -> void:
	if not is_empty_slot():
		_cards.push_back(_cards.pop_front())


func prev() -> void:
	if not is_empty_slot():
		_cards.push_front(_cards.pop_back())


func use_top() -> CardScript:
	if is_empty_slot():
		return null

	var card: CardScript = _cards.pop_front()
	if card.type == CardScript.Type.ITEM:
		_restorable.erase(card)
	else:
		_used.append(card)
	return card


func reload() -> void:
	if not is_empty_slot() or _used.is_empty():
		return

	_reload_count += 1
	var target: int = maxi(_initial_size - _reload_count * _cards_lost, _min_cards)
	_cards = _used.slice(0, target)
	_used.clear()


func restore_all() -> void:
	_cards = _restorable.duplicate()
	_used.clear()
	_reload_count = 0
