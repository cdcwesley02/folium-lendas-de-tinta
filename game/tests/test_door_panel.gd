extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const DoorPanelScript = preload("res://scripts/explore/door_panel.gd")
const DoorScript = preload("res://scripts/rules/door.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_grid_always_lists_four_types_with_hand_counts() -> void:
	var hand: DoorHandScript = DoorHandScript.new(BalanceScript.new())
	hand.add(DoorCardScript.new(DoorCardScript.RoomType.BATTLE))
	hand.add(DoorCardScript.new(DoorCardScript.RoomType.SHOP))
	var entries: Array[Dictionary] = DoorPanelScript.grid_entries(hand)
	_runner.assert_eq(entries.size(), 4, "Grade sempre apresenta quatro tipos")
	_runner.assert_eq(entries[0]["room_type"], DoorCardScript.RoomType.BATTLE, "Batalha é a primeira carta")
	_runner.assert_eq(entries[0]["count"], 2, "Batalha mostra duas cartas")
	_runner.assert_true(entries[0]["selectable"], "Estoque positivo selecionável")
	_runner.assert_eq(entries[1]["room_type"], DoorCardScript.RoomType.TREASURE, "Tesouro permanece visível")
	_runner.assert_eq(entries[1]["count"], 0, "Tesouro mostra estoque zerado")
	_runner.assert_true(not entries[1]["selectable"], "Estoque zero desabilitado")
	_runner.assert_eq(entries[2]["count"], 0, "Descanso mostra estoque zerado")
	_runner.assert_eq(entries[3]["count"], 1, "Loja mostra uma carta")


func test_grid_navigation_skips_empty_cards_and_stays_in_bounds() -> void:
	var hand: DoorHandScript = DoorHandScript.new(BalanceScript.new())
	hand.add(DoorCardScript.new(DoorCardScript.RoomType.SHOP))
	var entries: Array[Dictionary] = DoorPanelScript.grid_entries(hand)
	_runner.assert_eq(DoorPanelScript.first_selectable(entries), 0, "Foco inicial é a primeira carta disponível")
	_runner.assert_eq(DoorPanelScript.neighbor(entries, 0, Vector2i.RIGHT), 3, "Direita pula a carta vazia")
	_runner.assert_eq(DoorPanelScript.neighbor(entries, 0, Vector2i.DOWN), 3, "Baixo vai à carta disponível mais próxima")
	_runner.assert_eq(DoorPanelScript.neighbor(entries, 3, Vector2i.LEFT), 0, "Esquerda retorna à carta disponível")
	_runner.assert_eq(DoorPanelScript.neighbor(entries, 0, Vector2i.LEFT), 0, "Não dá a volta para a outra coluna")
	_runner.assert_eq(DoorPanelScript.neighbor(entries, 3, Vector2i.RIGHT), 3, "Não sai pela borda da grade")
	var only_one: Array[Dictionary] = entries.duplicate(true)
	for index: int in range(only_one.size()):
		only_one[index]["selectable"] = index == 2
	_runner.assert_eq(DoorPanelScript.neighbor(only_one, 2, Vector2i.UP), 2, "Uma carta disponível mantém o foco")
	for entry: Dictionary in only_one:
		entry["selectable"] = false
	_runner.assert_eq(DoorPanelScript.first_selectable(only_one), -1, "Mão vazia não tem foco")
	_runner.assert_eq(DoorPanelScript.neighbor(only_one, -1, Vector2i.DOWN), -1, "Mão vazia retorna sem foco")


func test_confirm_by_type_consumes_one_card_and_preserves_other_types() -> void:
	var hand: DoorHandScript = DoorHandScript.new(BalanceScript.new())
	hand.add(DoorCardScript.new(DoorCardScript.RoomType.BATTLE))
	hand.add(DoorCardScript.new(DoorCardScript.RoomType.SHOP))
	var door: DoorScript = DoorScript.new(hand)
	var entries: Array[Dictionary] = DoorPanelScript.grid_entries(hand)
	var destination: Variant = DoorPanelScript.confirm_entry(hand, door, entries[0], false)
	_runner.assert_eq(destination["card_name"], "Batalha", "Confirma carta do tipo escolhido")
	_runner.assert_eq(hand.count(DoorCardScript.RoomType.BATTLE), 1, "Consome apenas uma Batalha")
	_runner.assert_eq(hand.count(DoorCardScript.RoomType.SHOP), 1, "Mantém as outras cartas")
	_runner.assert_eq(hand.count(DoorCardScript.RoomType.TREASURE), 0, "Não altera tipos sem estoque")


func test_boss_preview_accepts_any_stocked_type_and_stale_card_is_rejected() -> void:
	var hand: DoorHandScript = DoorHandScript.new(BalanceScript.new())
	hand.add(DoorCardScript.new(DoorCardScript.RoomType.SHOP))
	var door: DoorScript = DoorScript.new(hand)
	var entries: Array[Dictionary] = DoorPanelScript.grid_entries(hand)
	var shop_entry: Dictionary = entries[3]
	var preview: Variant = DoorPanelScript.preview_entry(hand, door, shop_entry, true)
	_runner.assert_eq(preview["text"], "Chefe", "Qualquer tipo em estoque prevê o chefe")
	var destination: Variant = DoorPanelScript.confirm_entry(hand, door, shop_entry, true)
	_runner.assert_eq(destination["room_type"], DoorCardScript.RoomType.BATTLE, "Carta de Loja leva ao chefe")
	_runner.assert_eq(destination["card_name"], "Loja", "Destino guarda a carta gasta")
	_runner.assert_eq(DoorPanelScript.confirm_entry(hand, door, shop_entry, true), null, "Carta removida da mão é recusada")
	_runner.assert_eq(DoorPanelScript.preview_entry(hand, door, entries[1], true), null, "Tipo sem estoque não pode ser usado")
	_runner.assert_eq(
		DoorPanelScript.missing_card_message(),
		"Esta carta n" + String.chr(227) + "o est" + String.chr(225) + " mais na m" + String.chr(227) + "o.",
		"Mensagem de carta removida preserva acentos"
	)
