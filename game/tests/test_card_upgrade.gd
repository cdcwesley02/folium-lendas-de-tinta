extends RefCounted

const UpgradeScript = preload("res://scripts/rules/card_upgrade.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const BalanceScript = preload("res://scripts/rules/balance.gd")
const DeckBuilderScript = preload("res://scripts/rules/deck_builder.gd")
var _runner: SceneTree
var _balance: BalanceScript

func _init(runner: SceneTree) -> void:
	_runner = runner
	_balance = BalanceScript.new()

func test_upgrade_cost_and_wallet_rules() -> void:
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	var five_id: String = _find_id(profile, 5)
	profile.ink_wallet = 18
	_runner.assert_eq(UpgradeScript.cost(5, _balance), 18, "Upgrade 5 para 6 custa 18")
	_runner.assert_true(UpgradeScript.apply(profile, five_id, _balance), "Compra melhoria com saldo")
	_runner.assert_eq(_number_for(profile, five_id), 6, "Carta passa de 5 para 6")
	_runner.assert_eq(profile.ink_wallet, 0, "Desconta custo da carteira")
	profile.ink_wallet = 17
	_runner.assert_true(not UpgradeScript.apply(profile, _find_id(profile, 6), _balance), "Saldo insuficiente recusa")
	var nine_id: String = _find_id(profile, 9)
	_runner.assert_eq(UpgradeScript.cost(9, _balance), -1, "Carta 9 nao melhora")
	_runner.assert_true(not UpgradeScript.apply(profile, nine_id, _balance), "Carta 9 nao melhora")
	var zero_id: String = _find_id(profile, 0)
	_runner.assert_eq(UpgradeScript.cost(0, _balance), 3, "Carta zero para um custa 3")
	profile.ink_wallet = 3
	_runner.assert_true(UpgradeScript.apply(profile, zero_id, _balance), "Carta zero pode melhorar")
	_runner.assert_eq(_number_for(profile, zero_id), 1, "Carta zero passa a um")

func test_upgraded_deck_can_become_over_limit_and_repaired() -> void:
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	var builder: DeckBuilder = DeckBuilderScript.new(profile.collection, profile.deck, 10, 120) as DeckBuilder
	_runner.assert_true(builder.add(9), "Acrescenta a carta 9 para fechar o limite")
	profile.deck = builder.to_counts()
	var five_in_deck: String = ""
	for card_id: String in profile.deck:
		if _number_for(profile, card_id) == 5:
			five_in_deck = card_id
	profile.ink_wallet = 18
	_runner.assert_true(UpgradeScript.apply(profile, five_in_deck, _balance), "Melhora carta que esta no deck")
	builder = DeckBuilderScript.new(profile.collection, profile.deck, 10, 120) as DeckBuilder
	_runner.assert_true(not builder.can_battle(), "Deck excede limite apos melhoria")
	_runner.assert_true(builder.remove(5), "Remove carta para corrigir deck")
	_runner.assert_true(builder.can_battle(), "Deck volta a poder batalhar")

func _find_id(profile: ProfileScript, number: int) -> String:
	for card: Dictionary in profile.collection:
		if int(card["number"]) == number:
			return str(card["id"])
	return ""

func _number_for(profile: ProfileScript, card_id: String) -> int:
	for card: Dictionary in profile.collection:
		if str(card["id"]) == card_id:
			return int(card["number"])
	return -1
