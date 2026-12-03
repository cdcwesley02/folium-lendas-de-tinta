extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const BANDS: Dictionary = {
	"folium": [1, 9], "atramentum": [10, 20], "tempestas": [21, 26],
	"finis": [27, 27], "vacuum": [0, 0],
}

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_combo_names_cover_band_boundaries() -> void:
	_check_band([0, 0, 1], 1, "Folium")
	_check_band([1, 2, 6], 9, "Folium")
	_check_band([0, 1, 9], 10, "Atramentum")
	_check_band([2, 9, 9], 20, "Atramentum")
	_check_band([5, 7, 9], 21, "Tempestas")
	_check_band([8, 9, 9], 26, "Tempestas")
	_check_band([9, 9, 9], 27, "Finis")
	_check_band([0, 0, 0], 0, "Vacuum")


func test_sum_damage_is_independent_of_order() -> void:
	var first: ComboScript.Result = _evaluate([2, 4, 9])
	var reordered: ComboScript.Result = _evaluate([9, 2, 4])
	_runner.assert_eq(first.name, "Atramentum", "Faixa da soma 15")
	_runner.assert_eq(first.damage, 30.0, "Soma 15 causa 30")
	_runner.assert_eq(reordered.total, first.total, "Ordem não muda a soma")
	_runner.assert_eq(reordered.name, first.name, "Ordem não muda o nome")
	_runner.assert_eq(reordered.damage, first.damage, "Ordem não muda o dano")


func test_triple_and_vacuum_damage() -> void:
	var triple: ComboScript.Result = _evaluate([7, 7, 7])
	_runner.assert_true(triple.is_triple, "Três setes ativam o bônus")
	_runner.assert_eq(triple.name, "Tempestas", "Três setes somam 21")
	_runner.assert_eq(triple.damage, 63.0, "21 × 2 × 1,5")
	var vacuum: ComboScript.Result = _evaluate([0, 0, 0])
	_runner.assert_true(not vacuum.is_triple, "Vacuum não recebe bônus de tripla")
	_runner.assert_eq(vacuum.damage, 18.0, "Vacuum usa dano fixo")


func _check_band(numbers: Array[int], total: int, expected_name: String) -> void:
	var result: ComboScript.Result = _evaluate(numbers)
	_runner.assert_eq(result.total, total, "Soma do combo")
	_runner.assert_eq(result.name, expected_name, "Nome do combo de soma %d" % total)


func _evaluate(numbers: Array[int]) -> ComboScript.Result:
	var cards: Array[CardScript] = []
	for number: int in numbers:
		cards.append(CardScript.new(number))
	return ComboScript.evaluate(cards, BANDS, 2.0, 1.5, 18.0)
