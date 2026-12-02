class_name BattleFighter
extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const ClashScript = preload("res://scripts/rules/clash.gd")

var hp: float
var airborne_card: CardScript
var _air_time: float = 0.0
var _stun_time: float = 0.0


func _init(starting_hp: float) -> void:
	hp = starting_hp


func is_stunned() -> bool:
	return _stun_time > 0.0


func can_play() -> bool:
	return not is_stunned() and airborne_card == null


func play(card: CardScript, opponent: BattleFighter, card_seconds: float, stun_seconds: float) -> void:
	if card == null or not can_play():
		return

	airborne_card = card
	_air_time = card_seconds
	if opponent.airborne_card == null:
		return

	match ClashScript.resolve([opponent.airborne_card], [card]):
		ClashScript.INCOMING_WINS:
			opponent._cancel_card()
			opponent._stun_time = stun_seconds
		ClashScript.ACTIVE_WINS:
			_cancel_card()
			_stun_time = stun_seconds
		ClashScript.NEGATE:
			_cancel_card()
			opponent._cancel_card()


func advance(delta: float, opponent: BattleFighter, in_reach: bool, damage_multiplier: float) -> void:
	_stun_time = maxf(_stun_time - delta, 0.0)
	if airborne_card == null:
		return

	_air_time -= delta
	if _air_time > 0.0:
		return
	if in_reach:
		opponent.hp = maxf(opponent.hp - airborne_card.number * damage_multiplier, 0.0)
	_cancel_card()


func _cancel_card() -> void:
	airborne_card = null
	_air_time = 0.0
