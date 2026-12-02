class_name BattleDecks
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")


static func starting(counts: Dictionary) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for key: String in counts:
		for index: int in range(int(counts[key])):
			cards.append(CardScript.new(int(key)))
	return cards


static func common_enemy(
	rng: RandomNumberGenerator, deck_min: int, deck_max: int, number_min: int, number_max: int
) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for index: int in range(rng.randi_range(deck_min, deck_max)):
		cards.append(CardScript.new(rng.randi_range(number_min, number_max)))
	return cards
