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
var _combo_every_seconds: float
var _scheduled_combo: bool = false


func _init(
	rng: RandomNumberGenerator, pause_min: float, pause_max: float, reload_seconds: float,
	combo_chance: float, combo_every_seconds: float = 0.0
) -> void:
	_timing = TimingScript.new(rng, pause_min, pause_max, reload_seconds, combo_every_seconds)
	_rng = rng
	_combo_chance = combo_chance
	_combo_every_seconds = maxf(combo_every_seconds, 0.0)


func ready_to_play(delta: float, deck: DeckScript, can_play: bool, stun: StunScript) -> bool:
	var action: TimingScript.Action = _timing.advance(delta, deck.is_empty_slot(), can_play, stun.is_stunned())
	if action == TimingScript.Action.FINISH_RELOAD:
		deck.restore_all()
	_scheduled_combo = action == TimingScript.Action.PLAY_COMBO and deck.size() >= ComboScript.CARD_COUNT
	return action == TimingScript.Action.PLAY_CARD or action == TimingScript.Action.PLAY_COMBO


func take_play(deck: DeckScript) -> Array[CardScript]:
	if deck.is_empty_slot():
		return []

	var count: int = 1
	if deck.size() >= ComboScript.CARD_COUNT and _combo_every_seconds > 0.0:
		count = ComboScript.CARD_COUNT if _scheduled_combo else 1
	elif deck.size() >= ComboScript.CARD_COUNT:
		var roll: float = _rng.randf()
		if roll < _combo_chance or _combo_chance >= 1.0:
			count = ComboScript.CARD_COUNT

	var cards: Array[CardScript] = []
	for index: int in range(count):
		cards.append(deck.use_top())
	if _scheduled_combo:
		_timing.consume_scheduled_combo()
		_scheduled_combo = false
	return cards
