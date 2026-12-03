extends RefCounted

const InkScript = preload("res://scripts/rules/ink.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const BalanceScript = preload("res://scripts/rules/balance.gd")
var _runner: SceneTree
var _balance: BalanceScript

func _init(runner: SceneTree) -> void:
	_runner = runner
	_balance = BalanceScript.new()

func test_drop_loss_replacement_and_recovery() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 30
	var drop: int = InkScript.drop(rng, _balance, false)
	_runner.assert_true(drop >= 3 and drop <= 5, "Drop comum entre 3 e 5")
	_runner.assert_eq(InkScript.drop(rng, _balance, true), 30, "Chefe solta 30")
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	profile.ink_wallet = 11
	_runner.assert_eq(InkScript.apply_loss(profile, _balance, 2, Vector2(40, 50)), 5, "Perde metade arredondada para baixo")
	_runner.assert_eq(profile.ink_wallet, 6, "Carteira descontada")
	_runner.assert_eq(InkScript.apply_loss(profile, _balance, 3, Vector2(60, 70)), 3, "Nova queda substitui a anterior")
	_runner.assert_eq(profile.ink_puddle["room"], 3, "Poça anterior substituída")
	_runner.assert_eq(InkScript.recover(profile), 3, "Recupera valor da poça")
	_runner.assert_eq(profile.ink_wallet, 6, "Tinta volta à carteira")
	_runner.assert_true(profile.ink_puddle.is_empty(), "Poça removida")
	profile.ink_wallet = 0
	_runner.assert_eq(InkScript.apply_loss(profile, _balance, 1, Vector2.ZERO), 0, "Carteira vazia não perde Tinta")
	_runner.assert_true(profile.ink_puddle.is_empty(), "Carteira vazia não cria poça")
