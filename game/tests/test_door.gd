extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const DoorScript = preload("res://scripts/rules/door.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_new_hand_starts_with_battle_and_does_not_change_combat_or_profile() -> void:
	var balance: Balance = BalanceScript.new()
	var profile: Profile = ProfileScript.new_default(balance)
	var profile_before: Dictionary = profile.to_dict()
	var combat_deck: Array[CardScript] = [CardScript.new(2), CardScript.new(8)]
	var hand: DoorHand = DoorHandScript.new(balance)
	_runner.assert_eq(hand.size(), 1, "A mão deve começar com uma carta")
	_runner.assert_eq(hand.cards()[0].room_type, DoorCard.RoomType.BATTLE, "A carta inicial deve ser Batalha")
	var door: Door = DoorScript.new(hand)
	var destination: Variant = door.confirm(hand.cards()[0])
	_runner.assert_eq(destination["room_type"], DoorCard.RoomType.BATTLE, "A carta deve confirmar seu destino")
	_runner.assert_eq(combat_deck[0].number, 2, "Primeira carta de combate não deve mudar")
	_runner.assert_eq(combat_deck[1].number, 8, "Segunda carta de combate não deve mudar")
	_runner.assert_eq(profile.to_dict(), profile_before, "Perfil não deve mudar ao usar uma porta")


func test_preview_cancel_and_confirm_consume_exactly_one_matching_card() -> void:
	var hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var first_treasure: DoorCard = DoorCardScript.new(DoorCard.RoomType.TREASURE)
	var second_treasure: DoorCard = DoorCardScript.new(DoorCard.RoomType.TREASURE)
	hand.add(first_treasure)
	hand.add(second_treasure)
	var door: Door = DoorScript.new(hand)
	var size_before: int = hand.size()
	var preview: Variant = door.preview(first_treasure)
	_runner.assert_eq(preview["room_type"], DoorCard.RoomType.TREASURE, "Preview deve mostrar tipo de sala")
	_runner.assert_eq(preview["text"], "Tesouro garantido", "Preview deve informar o destino")
	_runner.assert_eq(hand.size(), size_before, "Preview não deve gastar a carta")
	door.cancel()
	_runner.assert_eq(hand.size(), size_before, "Cancelar não deve gastar a carta")
	var confirmed: Variant = door.confirm(first_treasure)
	_runner.assert_eq(confirmed["text"], "Tesouro garantido", "Confirm deve devolver o destino")
	_runner.assert_eq(hand.size(), size_before - 1, "Confirm deve gastar uma carta")
	_runner.assert_true(not hand.contains(first_treasure), "A carta confirmada deve sair da mão")
	_runner.assert_true(hand.contains(second_treasure), "A carta igual restante deve permanecer")


func test_battle_door_preview_has_battle_reward_text() -> void:
	var hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var door: Door = DoorScript.new(hand)
	var preview: Variant = door.preview(hand.cards()[0])
	_runner.assert_eq(preview["room_type"], DoorCard.RoomType.BATTLE, "Preview deve revelar Batalha")
	_runner.assert_eq(preview["text"], "Batalha, recompensa maior", "Preview deve informar recompensa maior")


func test_rest_door_preview_explains_healing() -> void:
	var hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var rest_card: DoorCard = DoorCardScript.new(DoorCard.RoomType.REST)
	hand.add(rest_card)
	var preview: Variant = DoorScript.new(hand).preview(rest_card)
	_runner.assert_eq(preview["text"], "Descanso: recupera vida", "Preview informa a cura")


func test_boss_door_forces_preview_and_consumes_one_card_on_confirm() -> void:
	var hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var rest_card: DoorCard = DoorCardScript.new(DoorCard.RoomType.REST)
	hand.add(rest_card)
	var door: Door = DoorScript.new(hand)
	var size_before: int = hand.size()
	var preview: Variant = door.preview(rest_card, true)
	_runner.assert_eq(preview["text"], "Chefe", "Porta final sempre mostra Chefe")
	_runner.assert_true(bool(preview["boss"]), "Preview marca destino de chefe")
	_runner.assert_eq(hand.size(), size_before, "Preview de chefe nao gasta a carta")
	door.cancel()
	_runner.assert_eq(hand.size(), size_before, "Cancelar porta do chefe nao gasta")
	var destination: Variant = door.confirm(rest_card, true)
	_runner.assert_eq(destination["text"], "Chefe", "Confirmacao preserva destino forçado")
	_runner.assert_eq(hand.size(), size_before - 1, "Confirmar chefe consome uma carta qualquer")


func test_card_not_in_hand_is_rejected_without_mutation() -> void:
	var hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var door: Door = DoorScript.new(hand)
	var outsider: DoorCard = DoorCardScript.new(DoorCard.RoomType.BATTLE)
	var before: Array[DoorCardScript] = hand.cards()
	_runner.assert_eq(door.preview(outsider), null, "Preview deve recusar carta que não está na mão")
	_runner.assert_eq(door.confirm(outsider), null, "Confirm deve recusar carta que não está na mão")
	_runner.assert_eq(hand.cards(), before, "Recusa não deve alterar a mão")


func test_first_room_drop_is_opposite_and_later_drops_are_seeded() -> void:
	var hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var initial_card: DoorCard = hand.cards()[0]
	var first_drop: DoorCard = hand.drop_for_room(true, initial_card, null)
	_runner.assert_eq(first_drop.room_type, DoorCard.RoomType.TREASURE, "Primeira queda deve ser oposta à carta inicial")
	var first_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	first_rng.seed = 1717
	var second_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	second_rng.seed = 1717
	var first_hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var second_hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var first_later: DoorCard = first_hand.drop_for_room(false, first_hand.cards()[0], first_rng)
	var second_later: DoorCard = second_hand.drop_for_room(false, second_hand.cards()[0], second_rng)
	_runner.assert_eq(first_later.room_type, second_later.room_type, "Mesma semente deve repetir o sorteio")
	_runner.assert_true(
		first_later.room_type == DoorCard.RoomType.TREASURE
		or first_later.room_type == DoorCard.RoomType.BATTLE
		or first_later.room_type == DoorCard.RoomType.REST
		or first_later.room_type == DoorCard.RoomType.SHOP,
		"Queda posterior deve sortear um dos tipos permitidos"
	)
	_runner.assert_eq(first_hand.size(), 2, "Queda posterior deve entrar direto na mão")


func test_seeded_later_drops_can_return_all_four_room_types() -> void:
	var seen: Dictionary = {}
	for seed: int in range(64):
		var hand: DoorHand = DoorHandScript.new(BalanceScript.new())
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = seed
		var dropped: DoorCard = hand.drop_for_room(false, hand.cards()[0], rng)
		seen[dropped.room_type] = true
	_runner.assert_eq(seen.size(), 4, "Sementes fixas podem sortear todos os tipos de porta")


func test_ensure_not_stuck_grants_emergency_battle_card_only_when_needed() -> void:
	var empty_hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	empty_hand.remove(empty_hand.cards()[0])
	_runner.assert_true(Door.ensure_not_stuck(empty_hand, true), "Mão vazia sem saída deve receber carta de emergência")
	_runner.assert_eq(empty_hand.size(), 1, "Deve conceder uma carta")
	_runner.assert_eq(empty_hand.cards()[0].room_type, DoorCard.RoomType.BATTLE, "Emergência deve ser Batalha")
	_runner.assert_true(not Door.ensure_not_stuck(empty_hand, true), "Mão com carta não deve receber outra")
	_runner.assert_eq(empty_hand.size(), 1, "Mão já abastecida deve permanecer igual")
	var room_with_source: DoorHand = DoorHandScript.new(BalanceScript.new())
	room_with_source.remove(room_with_source.cards()[0])
	_runner.assert_true(not Door.ensure_not_stuck(room_with_source, false), "Sala com fonte de carta não deve conceder emergência")
	_runner.assert_true(room_with_source.is_empty(), "Mão sem concessão deve permanecer vazia")


func test_shop_preview_explains_purchase_and_upgrade() -> void:
	var hand: DoorHand = DoorHandScript.new(BalanceScript.new())
	var shop_card: DoorCard = DoorCardScript.new(DoorCard.RoomType.SHOP)
	hand.add(shop_card)
	var preview: Variant = DoorScript.new(hand).preview(shop_card)
	_runner.assert_eq(preview["room_type"], DoorCard.RoomType.SHOP, "Preview aponta para Loja")
	_runner.assert_eq(preview["text"], "Loja: compre e melhore cartas", "Preview explica as opcoes da loja")
	_runner.assert_eq(DoorCardScript.from_name("loja").room_name(), "Loja", "Carta Loja pode ser criada pelo nome")
