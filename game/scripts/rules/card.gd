class_name Card
extends RefCounted

enum Type { ATTACK, MAGIC, ITEM }

var number: int
var type: Type


func _init(card_number: int, card_type: Type = Type.ATTACK) -> void:
	assert(card_number >= 0 and card_number <= 9, "O número da carta deve estar entre 0 e 9.")
	number = card_number
	type = card_type


func deck_cost(zero_cost: int) -> int:
	return zero_cost if number == 0 else number
