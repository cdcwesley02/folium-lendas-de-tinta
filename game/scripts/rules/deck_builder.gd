class_name DeckBuilder
extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")

var _collection: Array[Dictionary] = []
var _deck: Array[String] = []
var _zero_cost: int
var _limit: int
var _minimum_points: float

func _init(collection: Variant, deck: Variant, zero_cost: int, point_limit: int, min_points_ratio: float = -1.0, point_limit_bonus: int = 0) -> void:
	_zero_cost = zero_cost
	_limit = point_limit + point_limit_bonus
	if min_points_ratio < 0.0:
		min_points_ratio = float(BalanceScript.new().get_value("deck.min_points_ratio"))
	_minimum_points = float(_limit) * min_points_ratio
	_collection = _normalize_collection(collection)
	_deck = _normalize_deck(deck, _collection)

func add(number: int) -> bool:
	if number < 0 or number > 9 or count_in_deck(number) >= count_in_collection(number):
		return false
	if points() + CardScript.new(number).deck_cost(_zero_cost) > _limit:
		return false
	for card: Dictionary in _collection:
		var card_id: String = str(card["id"])
		if int(card["number"]) == number and not _deck.has(card_id):
			_deck.append(card_id)
			return true
	return false

func remove(number: int) -> bool:
	for index: int in range(_deck.size() - 1, -1, -1):
		if _number_for_id(_deck[index]) == number:
			_deck.remove_at(index)
			return true
	return false

func count_in_deck(number: int) -> int:
	var count: int = 0
	for card_id: String in _deck:
		if _number_for_id(card_id) == number:
			count += 1
	return count

func count_in_collection(number: int) -> int:
	var count: int = 0
	for card: Dictionary in _collection:
		if int(card["number"]) == number:
			count += 1
	return count

func points() -> int:
	return ProfileScript.deck_points(_deck, _zero_cost, _collection)

func limit() -> int:
	return _limit

func can_battle() -> bool:
	return not _deck.is_empty() and float(points()) >= _minimum_points and points() <= _limit

func to_counts() -> Array[String]:
	return _deck.duplicate()

func _number_for_id(card_id: String) -> int:
	for card: Dictionary in _collection:
		if str(card["id"]) == card_id:
			return int(card["number"])
	return -1

func _normalize_collection(value: Variant) -> Array[Dictionary]:
	if value is Array:
		return value.duplicate(true)
	var result: Array[Dictionary] = []
	if value is Dictionary:
		for number: String in value:
			for _copy: int in range(int(value[number])):
				result.append({"id": "card_%06d" % (result.size() + 1), "number": int(number)})
	return result

func _normalize_deck(value: Variant, cards: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for card_id: Variant in value:
			if card_id is String:
				result.append(card_id)
	elif value is Dictionary:
		for number: String in value:
			var added: int = 0
			for card: Dictionary in cards:
				if int(card["number"]) == int(number) and added < int(value[number]):
					result.append(str(card["id"]))
					added += 1
	return result
