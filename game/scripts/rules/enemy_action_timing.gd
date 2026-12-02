class_name EnemyActionTiming
extends RefCounted

enum Action { WAIT, PLAY_CARD, FINISH_RELOAD }

var is_reloading: bool = false
var _rng: RandomNumberGenerator
var _pause_min: float
var _pause_max: float
var _reload_seconds: float
var _remaining: float


func _init(rng: RandomNumberGenerator, pause_min: float, pause_max: float, reload_seconds: float) -> void:
	_rng = rng
	_pause_min = pause_min
	_pause_max = pause_max
	_reload_seconds = reload_seconds
	_wait_for_next_card()


func advance(delta: float, deck_empty: bool, can_play: bool, stunned: bool = false) -> Action:
	if stunned:
		is_reloading = false
		return Action.WAIT

	if deck_empty and not is_reloading:
		is_reloading = true
		_remaining = _reload_seconds
	if not deck_empty and not can_play:
		return Action.WAIT

	_remaining -= delta
	if _remaining > 0.0:
		return Action.WAIT

	is_reloading = false
	_wait_for_next_card()
	return Action.FINISH_RELOAD if deck_empty else Action.PLAY_CARD


func _wait_for_next_card() -> void:
	_remaining = _rng.randf_range(_pause_min, _pause_max)
