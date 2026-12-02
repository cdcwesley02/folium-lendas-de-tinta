extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_player_starting_hp() -> void:
	var balance: BalanceScript = BalanceScript.new()
	_runner.assert_eq(balance.get_value("player.hp_start"), 80, "Vida inicial do jogador")


func test_missing_key() -> void:
	var balance: BalanceScript = BalanceScript.new()
	_runner.assert_true(not balance.has_value("player.missing"), "Chave inexistente")
	_runner.assert_true(not balance.has_value("player.hp_start.missing"), "Segmento intermediário não é um objeto")
