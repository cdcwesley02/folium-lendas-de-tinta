extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const CARDS_LOST: int = 2
const MIN_CARDS: int = 5

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_carousel_wraps_both_ways() -> void:
	var cards: Array[CardScript] = _make_cards(3)
	var deck: DeckScript = DeckScript.new(cards, CARDS_LOST, MIN_CARDS)
	_runner.assert_eq(deck.top(), cards[0], "Topo inicial")
	deck.next()
	_runner.assert_eq(deck.top(), cards[1], "Avança o topo")
	deck.prev()
	_runner.assert_eq(deck.top(), cards[0], "Volta ao topo inicial")
	deck.prev()
	_runner.assert_eq(deck.top(), cards[2], "Volta do primeiro ao último")
	deck.next()
	_runner.assert_eq(deck.top(), cards[0], "Avança do último ao primeiro")


func test_using_all_cards_leaves_empty_slot() -> void:
	var cards: Array[CardScript] = _make_cards(2)
	var deck: DeckScript = DeckScript.new(cards, CARDS_LOST, MIN_CARDS)
	_runner.assert_eq(deck.use_top(), cards[0], "Usa o topo")
	_runner.assert_eq(deck.use_top(), cards[1], "Usa a carta seguinte")
	deck.next()
	deck.prev()
	_runner.assert_true(deck.is_empty_slot(), "Posição vazia")
	_runner.assert_eq(deck.top(), null, "Topo vazio")
	_runner.assert_eq(deck.use_top(), null, "Não há carta para usar")


func test_reload_keeps_first_used_cards() -> void:
	var cards: Array[CardScript] = _make_cards(20)
	var deck: DeckScript = DeckScript.new(cards, CARDS_LOST, MIN_CARDS)
	deck.next()
	var used: Array[CardScript] = _use_all(deck)

	deck.reload()
	_runner.assert_eq(_use_all(deck), used.slice(0, 18), "Primeira recarga repõe as 18 primeiras usadas")
	deck.reload()
	_runner.assert_eq(_use_all(deck), used.slice(0, 16), "Segunda recarga repõe as 16 primeiras usadas")


func test_reload_only_from_empty_slot() -> void:
	var deck: DeckScript = DeckScript.new(_make_cards(6), CARDS_LOST, MIN_CARDS)
	deck.use_top()
	var next_card: CardScript = deck.top()
	deck.reload()
	_runner.assert_eq(deck.top(), next_card, "Recarga não muda o topo de um deck com cartas")
	_runner.assert_eq(_use_all(deck).size(), 5, "Recarga antecipada não repõe cartas usadas")


func test_reload_respects_minimum() -> void:
	var deck: DeckScript = DeckScript.new(_make_cards(6), CARDS_LOST, MIN_CARDS)
	_use_all(deck)
	deck.reload()
	_runner.assert_eq(_use_all(deck).size(), 5, "Primeira recarga respeita o mínimo de 5")
	deck.reload()
	_runner.assert_eq(_use_all(deck).size(), 5, "Segunda recarga mantém o mínimo de 5")


func test_used_item_stays_out() -> void:
	var cards: Array[CardScript] = _make_cards(5)
	var item: CardScript = CardScript.new(3, CardScript.Type.ITEM)
	cards.push_front(item)
	var deck: DeckScript = DeckScript.new(cards, CARDS_LOST, MIN_CARDS)
	deck.next()
	deck.use_top()
	deck.restore_all()
	_runner.assert_eq(deck.use_top(), item, "Item pode ser usado")
	_use_all(deck)
	deck.reload()
	var non_items: Array[CardScript] = cards.slice(1)
	_runner.assert_eq(_use_all(deck), non_items, "Item usado não volta pela recarga")
	deck.restore_all()
	_runner.assert_eq(_use_all(deck), non_items, "Item usado não volta pelo elixir")


func test_restore_all_restores_original_cards_and_reload_count() -> void:
	var cards: Array[CardScript] = _make_cards(20)
	var deck: DeckScript = DeckScript.new(cards, CARDS_LOST, MIN_CARDS)
	_use_all(deck)
	deck.reload()
	_use_all(deck)
	deck.reload()
	deck.use_top()
	deck.restore_all()
	_runner.assert_eq(_use_all(deck), cards, "Elixir restaura as 20 cartas")
	deck.reload()
	_runner.assert_eq(_use_all(deck).size(), 18, "Elixir zera a contagem de recargas")


func _make_cards(count: int) -> Array[CardScript]:
	var cards: Array[CardScript] = []
	for index: int in range(count):
		cards.append(CardScript.new(index % 10))
	return cards


func _use_all(deck: DeckScript) -> Array[CardScript]:
	var used: Array[CardScript] = []
	while not deck.is_empty_slot():
		used.append(deck.use_top())
	return used
