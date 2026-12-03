class_name Combo
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const CARD_COUNT: int = 3


class Result extends RefCounted:
	var name: String
	var total: int
	var is_triple: bool
	var triple_bonus: float = 1.0
	var damage: float


static func evaluate(
	cards: Array[CardScript], bands: Dictionary, multiplier: float, triple_bonus: float, vacuum_damage: float
) -> Result:
	assert(cards.size() == CARD_COUNT, "Um combo precisa de três cartas.")
	var result: Result = Result.new()
	for card: CardScript in cards:
		result.total += card.number
	var first: int = cards[0].number
	result.is_triple = first != 0 and first == cards[1].number and first == cards[2].number

	for band: String in bands:
		var bounds: Array = bands[band]
		if result.total >= int(bounds[0]) and result.total <= int(bounds[1]):
			result.name = band.capitalize()
			break

	if result.total == 0:
		result.damage = vacuum_damage
	else:
		result.triple_bonus = triple_bonus if result.is_triple else 1.0
		result.damage = result.total * multiplier * result.triple_bonus
	return result
