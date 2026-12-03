class_name DeckBuilder
extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")

var _collection: Dictionary
var _deck: Dictionary
var _zero_cost: int
var _limit: int
var _minimum_points: float


func _init(
	collection: Dictionary,
	deck: Dictionary,
	zero_cost: int,
	point_limit: int,
	min_points_ratio: float = -1.0,
	point_limit_bonus: int = 0
) -> void:
	_collection = collection.duplicate()
	_deck = deck.duplicate()
	_zero_cost = zero_cost
	_limit = point_limit + point_limit_bonus
	if min_points_ratio < 0.0:
		var balance: BalanceScript = BalanceScript.new()
		min_points_ratio = float(balance.get_value("deck.min_points_ratio"))
	_minimum_points = float(_limit) * min_points_ratio


func add(number: int) -> bool:
	if number < 0 or number > 9:
		return false
	var key: String = str(number)
	var current_count: int = count_in_deck(number)
	if current_count >= count_in_collection(number):
		return false
	var card: CardScript = CardScript.new(number)
	if points() + card.deck_cost(_zero_cost) > _limit:
		return false
	_deck[key] = current_count + 1
	return true


func remove(number: int) -> bool:
	if number < 0 or number > 9:
		return false
	var key: String = str(number)
	var current_count: int = count_in_deck(number)
	if current_count <= 0:
		return false
	if current_count == 1:
		_deck.erase(key)
	else:
		_deck[key] = current_count - 1
	return true


func count_in_deck(number: int) -> int:
	return int(_deck.get(str(number), 0))


func count_in_collection(number: int) -> int:
	return int(_collection.get(str(number), 0))


func points() -> int:
	return ProfileScript.deck_points(_deck, _zero_cost)


func limit() -> int:
	return _limit


func can_battle() -> bool:
	var has_card: bool = false
	for count: Variant in _deck.values():
		if int(count) > 0:
			has_card = true
			break
	return has_card and float(points()) >= _minimum_points and points() <= _limit


func to_counts() -> Dictionary:
	return _deck.duplicate()
