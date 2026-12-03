class_name BattleDecks
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")


static func starting(deck_ids: Array[String], collection: Array[Dictionary]) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for card_id: String in deck_ids:
		for owned_card: Dictionary in collection:
			if str(owned_card["id"]) == card_id:
				cards.append(CardScript.new(int(owned_card["number"])))
				break
	return cards


static func common_enemy(
	rng: RandomNumberGenerator, deck_min: int, deck_max: int, number_min: int, number_max: int
) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for index: int in range(rng.randi_range(deck_min, deck_max)):
		cards.append(CardScript.new(rng.randi_range(number_min, number_max)))
	return cards
