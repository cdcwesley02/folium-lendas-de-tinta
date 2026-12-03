class_name BattleFighter
extends RefCounted

signal struck(card: CardScript, hit: bool)

const CardScript = preload("res://scripts/rules/card.gd")
const ClashScript = preload("res://scripts/rules/clash.gd")
const StunScript = preload("res://scripts/rules/stun.gd")

var hp: float
var airborne_card: CardScript
var stun: StunScript = StunScript.new()
var _air_time: float = 0.0


func _init(starting_hp: float) -> void:
	hp = starting_hp


func is_stunned() -> bool:
	return stun.is_stunned()


func can_play() -> bool:
	return not is_stunned() and airborne_card == null


func airborne_progress(card_seconds: float) -> float:
	if airborne_card == null or card_seconds <= 0.0:
		return 0.0
	return clampf(1.0 - _air_time / card_seconds, 0.0, 1.0)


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
			opponent.stun.apply(stun_seconds)
		ClashScript.ACTIVE_WINS:
			_cancel_card()
			stun.apply(stun_seconds)
		ClashScript.NEGATE:
			_cancel_card()
			opponent._cancel_card()


func advance(delta: float, opponent: BattleFighter, in_reach: bool, damage_multiplier: float) -> void:
	stun.tick(delta)
	if airborne_card == null:
		return

	_air_time -= delta
	if _air_time > 0.0:
		return
	var card: CardScript = airborne_card
	if in_reach:
		opponent.hp = maxf(opponent.hp - card.number * damage_multiplier, 0.0)
	_cancel_card()
	struck.emit(card, in_reach)


func _cancel_card() -> void:
	airborne_card = null
	_air_time = 0.0
