class_name EnemyActionTiming
extends RefCounted

enum Action { WAIT, PLAY_CARD, PLAY_COMBO, FINISH_RELOAD }

var is_reloading: bool = false
var _rng: RandomNumberGenerator
var _pause_min: float
var _pause_max: float
var _reload_seconds: float
var _remaining: float
var _combo_every_seconds: float
var _combo_elapsed: float = 0.0
var _combo_due: bool = false


func _init(
	rng: RandomNumberGenerator, pause_min: float, pause_max: float, reload_seconds: float,
	combo_every_seconds: float = 0.0
) -> void:
	_rng = rng
	_pause_min = pause_min
	_pause_max = pause_max
	_reload_seconds = reload_seconds
	_combo_every_seconds = maxf(combo_every_seconds, 0.0)
	_wait_for_next_card()


func advance(delta: float, deck_empty: bool, can_play: bool, stunned: bool = false) -> Action:
	if stunned:
		is_reloading = false
		return Action.WAIT

	var was_reloading: bool = is_reloading
	if deck_empty and not is_reloading:
		is_reloading = true
		_remaining = _reload_seconds
	if _combo_every_seconds > 0.0 and not deck_empty and not was_reloading and not _combo_due:
		_combo_elapsed += delta
		if _combo_elapsed >= _combo_every_seconds:
			_combo_due = true
	if not deck_empty and not can_play:
		return Action.WAIT

	_remaining -= delta
	if _remaining > 0.0:
		return Action.WAIT

	is_reloading = false
	_wait_for_next_card()
	if deck_empty:
		return Action.FINISH_RELOAD
	if _combo_due:
		return Action.PLAY_COMBO
	return Action.PLAY_CARD


func consume_scheduled_combo() -> void:
	_combo_due = false
	_combo_elapsed = 0.0


func _wait_for_next_card() -> void:
	_remaining = _rng.randf_range(_pause_min, _pause_max)
