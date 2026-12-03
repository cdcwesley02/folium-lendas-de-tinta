class_name CardSlots
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")

var _cards: Array[CardScript] = []


func can_store(card: CardScript) -> bool:
	return not is_full() and card != null and card.type == CardScript.Type.ATTACK


func store(card: CardScript) -> bool:
	if not can_store(card):
		return false
	_cards.append(card)
	return true


func is_full() -> bool:
	return _cards.size() == ComboScript.CARD_COUNT


func peek(index: int) -> CardScript:
	return _cards[index] if index >= 0 and index < _cards.size() else null


func take_all() -> Array[CardScript]:
	var cards: Array[CardScript] = _cards
	_cards = []
	return cards
