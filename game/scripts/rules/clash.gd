class_name Clash
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")

enum { INCOMING_WINS, ACTIVE_WINS, NEGATE }


static func resolve(active: Array[CardScript], incoming: Array[CardScript]) -> int:
	var active_value: int = _total(active)
	var incoming_value: int = _total(incoming)
	var active_is_zero: bool = _is_zero(active.size(), active_value)
	var incoming_is_zero: bool = _is_zero(incoming.size(), incoming_value)

	if active_is_zero and incoming_is_zero:
		return NEGATE
	if active_is_zero or incoming_is_zero or incoming_value > active_value:
		return INCOMING_WINS
	if active_value > incoming_value:
		return ACTIVE_WINS
	return NEGATE


static func _total(cards: Array[CardScript]) -> int:
	var total: int = 0
	for card: CardScript in cards:
		total += card.number
	return total


static func _is_zero(card_count: int, total: int) -> bool:
	return total == 0 and (card_count == 1 or card_count == 3)
