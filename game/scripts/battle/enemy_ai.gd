extends RefCounted

const DeckScript = preload("res://scripts/rules/deck.gd")
const TimingScript = preload("res://scripts/rules/enemy_action_timing.gd")
const StunScript = preload("res://scripts/rules/stun.gd")

var is_reloading: bool:
	get:
		return _timing.is_reloading

var _timing: TimingScript


func _init(rng: RandomNumberGenerator, pause_min: float, pause_max: float, reload_seconds: float) -> void:
	_timing = TimingScript.new(rng, pause_min, pause_max, reload_seconds)


func ready_to_play(delta: float, deck: DeckScript, can_play: bool, stun: StunScript) -> bool:
	var action: TimingScript.Action = _timing.advance(delta, deck.is_empty_slot(), can_play, stun.is_stunned())
	if action == TimingScript.Action.FINISH_RELOAD:
		deck.restore_all()
	return action == TimingScript.Action.PLAY_CARD
