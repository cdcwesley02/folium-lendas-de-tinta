extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const TimingScript = preload("res://scripts/rules/enemy_action_timing.gd")
const StunScript = preload("res://scripts/rules/stun.gd")

var is_reloading: bool:
	get:
		return _timing.is_reloading

var _timing: TimingScript
var _rng: RandomNumberGenerator
var _combo_chance: float


func _init(
	rng: RandomNumberGenerator, pause_min: float, pause_max: float, reload_seconds: float, combo_chance: float
) -> void:
	_timing = TimingScript.new(rng, pause_min, pause_max, reload_seconds)
	_rng = rng
	_combo_chance = combo_chance


func ready_to_play(delta: float, deck: DeckScript, can_play: bool, stun: StunScript) -> bool:
	var action: TimingScript.Action = _timing.advance(delta, deck.is_empty_slot(), can_play, stun.is_stunned())
	if action == TimingScript.Action.FINISH_RELOAD:
		deck.restore_all()
	return action == TimingScript.Action.PLAY_CARD


func take_play(deck: DeckScript) -> Array[CardScript]:
	if deck.is_empty_slot():
		return []

	var count: int = 1
	if deck.size() >= ComboScript.CARD_COUNT:
		var roll: float = _rng.randf()
		if roll < _combo_chance or _combo_chance >= 1.0:
			count = ComboScript.CARD_COUNT

	var cards: Array[CardScript] = []
	for index: int in range(count):
		cards.append(deck.use_top())
	return cards
