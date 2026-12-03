extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const PlayerScript = preload("res://scripts/battle/player.gd")
const StunScript = preload("res://scripts/rules/stun.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_store_action_stores_under_three_and_plays_when_full() -> void:
	var player: PlayerScript = PlayerScript.new()
	var cards: Array[CardScript] = [CardScript.new(1), CardScript.new(2), CardScript.new(3), CardScript.new(4)]
	player.deck = DeckScript.new(cards, 2, 5)
	_runner.assert_true(player.store_or_play(false).is_empty(), "K stores while another card is airborne")
	_runner.assert_true(player.store_or_play(true).is_empty(), "K stores the second card")
	_runner.assert_true(player.store_or_play(true).is_empty(), "K stores the third card")
	_runner.assert_true(player.card_slots.is_full(), "Three K presses fill the combo slots")
	var blocked_combo: Array[CardScript] = player.store_or_play(false)
	_runner.assert_true(blocked_combo.is_empty(), "Combo waits until player can act")
	_runner.assert_true(player.card_slots.is_full(), "Blocked combo keeps all three cards")
	var played_combo: Array[CardScript] = player.store_or_play(true)
	_runner.assert_eq(played_combo, cards.slice(0, 3), "K plays all stored cards in order")
	_runner.assert_true(not player.card_slots.is_full(), "Playing clears the slots")
	player.free()


func test_combo_action_was_removed_from_input_map() -> void:
	_runner.assert_true(InputMap.has_action("store_card"), "K/B shares the store action")
	_runner.assert_true(not InputMap.has_action("combo"), "Old combo action is removed")


func test_stun_keeps_three_stored_cards() -> void:
	var player: PlayerScript = PlayerScript.new()
	player.deck = DeckScript.new([CardScript.new(4)], 2, 5)
	for number: int in [1, 2, 3]:
		player.card_slots.store(CardScript.new(number))
	var stun: StunScript = StunScript.new()
	stun.apply(1.0)
	var played: Array[CardScript] = player.step(0.016, Rect2(Vector2.ZERO, Vector2(100, 100)), stun, false)
	_runner.assert_true(played.is_empty(), "Stunned player does not play the combo")
	_runner.assert_true(player.card_slots.is_full(), "Stun keeps all three cards")
	player.free()


func test_releasing_attack_on_combo_frame_cancels_reload() -> void:
	var player: PlayerScript = PlayerScript.new()
	var empty_deck: Array[CardScript] = []
	player.deck = DeckScript.new(empty_deck, 2, 5)
	player.reload_hold_seconds = 1.5
	for number: int in [1, 2, 3]:
		player.card_slots.store(CardScript.new(number))
	var combo: Array[CardScript] = player.process_actions(1.0, true, false, true, false)
	_runner.assert_true(player.reload_progress() > 0.66, "One second of J builds reload progress")
	combo = player.process_actions(0.0, true, true, false, false)
	_runner.assert_eq(combo.size(), 3, "K plays while J is released in the same frame")
	_runner.assert_eq(player.reload_progress(), 0.0, "Release clears reload before combo returns")
	player.process_actions(0.55, true, false, true, true)
	_runner.assert_true(player.deck.is_empty_slot(), "A new 0.55 second J hold does not finish reload")
	player.process_actions(0.0, true, false, false, false)
	player.free()
