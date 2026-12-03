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


func test_peek_reads_neighbors_without_rotating() -> void:
	var cards: Array[CardScript] = _make_cards(3)
	var deck: DeckScript = DeckScript.new(cards, CARDS_LOST, MIN_CARDS)
	_runner.assert_eq(deck.peek_prev(), cards[2], "Vizinha anterior dá a volta")
	_runner.assert_eq(deck.peek_next(), cards[1], "Vizinha seguinte")
	_runner.assert_eq(deck.top(), cards[0], "Consultar vizinhas preserva o topo")
	_runner.assert_eq(deck.size(), 3, "Consultar vizinhas preserva a contagem")

	deck.prev()
	_runner.assert_eq(deck.peek_prev(), cards[1], "Vizinha anterior após girar")
	_runner.assert_eq(deck.peek_next(), cards[0], "Vizinha seguinte dá a volta")
	_runner.assert_eq(deck.use_top(), cards[2], "Consultar vizinhas preserva a ordem")
	_runner.assert_eq(deck.size(), 2, "A contagem diminui ao usar a carta")


func test_peek_has_no_neighbor_with_at_most_one_card() -> void:
	var deck: DeckScript = DeckScript.new(_make_cards(1), CARDS_LOST, MIN_CARDS)
	_runner.assert_eq(deck.peek_prev(), null, "Carta única não se repete na lateral anterior")
	_runner.assert_eq(deck.peek_next(), null, "Carta única não se repete na lateral seguinte")
	deck.use_top()
	_runner.assert_eq(deck.peek_prev(), null, "Deck vazio não tem carta anterior")
	_runner.assert_eq(deck.peek_next(), null, "Deck vazio não tem carta seguinte")
	_runner.assert_eq(deck.size(), 0, "Deck vazio tem zero cartas")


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


func test_reserved_card_is_not_reloaded_until_marked_used() -> void:
	var cards: Array[CardScript] = _make_cards(4)
	var deck: DeckScript = DeckScript.new(cards, 0, MIN_CARDS)
	var reserved: CardScript = deck.take_top()
	_runner.assert_eq(reserved, cards[0], "Reserva retira o topo")
	_runner.assert_eq(deck.top(), cards[1], "Topo avança ao reservar")
	_use_all(deck)
	deck.reload()
	_runner.assert_eq(_use_all(deck), cards.slice(1), "Recarga exclui a carta ainda guardada")
	deck.restore_all()
	_runner.assert_eq(_use_all(deck), cards.slice(1), "Elixir também exclui a carta ainda guardada")
	deck.mark_used([reserved])
	deck.mark_used([reserved])
	deck.reload()
	_runner.assert_eq(
		_use_all(deck), [cards[1], cards[2], cards[3], reserved],
		"Carta jogada entra nas usadas uma vez, após as demais"
	)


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
