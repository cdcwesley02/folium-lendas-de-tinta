extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const ClashScript = preload("res://scripts/rules/clash.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_higher_value_wins() -> void:
	_assert_clash([3], [7], ClashScript.INCOMING_WINS)
	_assert_clash([7], [3], ClashScript.ACTIVE_WINS)
	_assert_clash([5], [5], ClashScript.NEGATE)


func test_incoming_zero_wins() -> void:
	_assert_clash([9], [0], ClashScript.INCOMING_WINS)
	_assert_clash([5, 5, 5], [0], ClashScript.INCOMING_WINS)


func test_active_zero_loses() -> void:
	_assert_clash([0], [2], ClashScript.INCOMING_WINS)
	_assert_clash([0], [1, 1, 1], ClashScript.INCOMING_WINS)


func test_zero_against_zero_negates() -> void:
	_assert_clash([0], [0], ClashScript.NEGATE)
	_assert_clash([0, 0, 0], [0], ClashScript.NEGATE)


func test_combo_values_are_summed() -> void:
	_assert_clash([4, 4, 3], [5, 5, 5], ClashScript.INCOMING_WINS)


func test_card_deck_cost() -> void:
	var zero_cost: int = 10
	_runner.assert_eq(CardScript.new(0).deck_cost(zero_cost), 10, "Custo da carta 0")
	_runner.assert_eq(CardScript.new(7).deck_cost(zero_cost), 7, "Custo da carta 7")
	_runner.assert_eq(CardScript.new(0).deck_cost(13), 13, "Custo do zero fornecido pelo chamador")


func _assert_clash(active_numbers: Array[int], incoming_numbers: Array[int], expected: int) -> void:
	var active: Array[CardScript] = _cards(active_numbers)
	var incoming: Array[CardScript] = _cards(incoming_numbers)
	var result: int = ClashScript.resolve(active, incoming)
	_runner.assert_eq(result, expected, "%s → %s" % [active_numbers, incoming_numbers])


func _cards(numbers: Array[int]) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for number: int in numbers:
		cards.append(CardScript.new(number))
	return cards
