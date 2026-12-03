extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DeckBuilderScript = preload("res://scripts/rules/deck_builder.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_starting_deck_accepts_one_nine_and_rejects_next_over_limit() -> void:
	var profile: Profile = ProfileScript.new_default(BalanceScript.new())
	var builder: DeckBuilder = _builder(profile.collection, profile.deck)
	_runner.assert_eq(builder.points(), 111, "O deck inicial deve custar 111 pontos")
	_runner.assert_true(builder.add(9), "Deve aceitar um 9 até o limite")
	_runner.assert_eq(builder.points(), 120, "O deck deve chegar a 120 pontos")
	_runner.assert_true(not builder.add(9), "Deve recusar carta que excede o limite")
	_runner.assert_eq(builder.points(), 120, "Recusa não deve alterar o deck")


func test_zero_cost_card_uses_configured_cost_and_collection_limit() -> void:
	var builder: DeckBuilder = _builder({"0": 2}, {})
	_runner.assert_true(builder.add(0), "Deve aceitar carta zero disponível")
	_runner.assert_eq(builder.points(), 10, "Carta zero deve custar 10 pontos")
	_runner.assert_true(builder.add(0), "Deve aceitar a segunda cópia disponível")
	_runner.assert_true(not builder.add(0), "Não deve exceder a coleção")
	_runner.assert_eq(builder.count_in_deck(0), 2, "A quantidade deve respeitar a coleção")


func test_remove_subtracts_points_and_empty_remove_changes_nothing() -> void:
	var builder: DeckBuilder = _builder({"4": 2}, {"4": 1})
	_runner.assert_eq(builder.points(), 4, "O deck deve refletir seu custo")
	_runner.assert_true(builder.remove(4), "Deve remover carta presente")
	_runner.assert_eq(builder.points(), 0, "Remover deve subtrair pontos")
	_runner.assert_true(not builder.remove(4), "Remover carta ausente deve falhar")
	_runner.assert_eq(builder.to_counts(), {}, "Remoção vazia não deve alterar contagens")


func test_can_battle_requires_half_limit_and_at_least_one_card() -> void:
	var below: DeckBuilder = _builder({"9": 6, "5": 1}, {"9": 6, "5": 1})
	_runner.assert_eq(below.points(), 59, "O deck de teste deve ter 59 pontos")
	_runner.assert_true(not below.can_battle(), "59 pontos não deve permitir batalha")
	var enough: DeckBuilder = _builder({"6": 10}, {"6": 10})
	_runner.assert_eq(enough.points(), 60, "O deck de teste deve ter 60 pontos")
	_runner.assert_true(enough.can_battle(), "60 pontos deve permitir batalha")
	var empty: DeckBuilder = _builder({}, {})
	_runner.assert_true(not empty.can_battle(), "Deck vazio nunca deve permitir batalha")
	var zero_copy: DeckBuilder = DeckBuilderScript.new({"0": 1}, {"0": 0}, 10, 120, 0.0) as DeckBuilder
	_runner.assert_true(not zero_copy.can_battle(), "Contagem zero não deve satisfazer o piso de uma carta")


func test_over_limit_loaded_deck_cannot_battle_but_can_be_repaired() -> void:
	var profile: Profile = ProfileScript.new_default(BalanceScript.new())
	var loaded_deck: Dictionary = profile.deck.duplicate()
	loaded_deck["9"] = 3
	var builder: DeckBuilder = _builder(profile.collection, loaded_deck)
	_runner.assert_eq(builder.points(), 129, "Deck carregado deve reproduzir o excesso")
	_runner.assert_true(not builder.can_battle(), "Deck acima do limite não pode batalhar")
	_runner.assert_true(builder.remove(9), "Deve permitir corrigir removendo carta")
	_runner.assert_eq(builder.points(), 120, "Remoção deve reduzir o deck até o limite")
	_runner.assert_true(builder.can_battle(), "Deck corrigido pode batalhar")


func test_to_counts_returns_profile_format_without_exposing_state() -> void:
	var builder: DeckBuilder = _builder({"2": 3}, {"2": 2})
	var counts: Dictionary = builder.to_counts()
	_runner.assert_eq(counts, {"2": 2}, "Contagens devem usar chaves textuais")
	counts["2"] = 0
	_runner.assert_eq(builder.count_in_deck(2), 2, "Contagens retornadas não devem expor o estado")


func test_builder_applies_level_point_limit_bonus() -> void:
	var builder: DeckBuilder = DeckBuilderScript.new({"9": 15}, {}, 10, 120, 0.0, 10) as DeckBuilder
	_runner.assert_eq(builder.limit(), 130, "Limite inclui bônus de nível")
	for _copy: int in range(14):
		_runner.assert_true(builder.add(9), "Bônus permite chegar a 126 pontos")
	_runner.assert_true(not builder.add(9), "Limite efetivo recusa passar de 130 pontos")


func _builder(collection: Dictionary, deck: Dictionary) -> DeckBuilder:
	return DeckBuilderScript.new(collection, deck, 10, 120) as DeckBuilder
