class_name BattleFighter
extends RefCounted

signal struck(cards: Array[CardScript], hit: bool, damage_type: int)
signal card_broken(cards: Array[CardScript], progress: float)

const CardScript = preload("res://scripts/rules/card.gd")
const ClashScript = preload("res://scripts/rules/clash.gd")
const StunScript = preload("res://scripts/rules/stun.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const DamageTypeScript = preload("res://scripts/rules/damage_type.gd")

var hp: float
var damage: float
var airborne_cards: Array[CardScript] = []
var airborne_combo: ComboScript.Result
var stun: StunScript = StunScript.new()
var _air_time: float = 0.0
var _air_duration: float = 0.0


func _init(starting_hp: float, starting_damage: float = 0.0) -> void:
	hp = starting_hp
	damage = starting_damage


func is_stunned() -> bool:
	return stun.is_stunned()


func can_play() -> bool:
	return not is_stunned() and airborne_cards.is_empty()


func airborne_progress() -> float:
	if airborne_cards.is_empty() or _air_duration <= 0.0:
		return 0.0
	return clampf(1.0 - _air_time / _air_duration, 0.0, 1.0)


func play(card: CardScript, opponent: BattleFighter, card_seconds: float, stun_seconds: float) -> void:
	if card == null or not can_play():
		return
	_launch([card], opponent, card_seconds, stun_seconds)


func play_combo(
	cards: Array[CardScript], combo: ComboScript.Result, opponent: BattleFighter,
	combo_seconds: float, stun_seconds: float
) -> void:
	if not can_play() or cards.size() != ComboScript.CARD_COUNT or combo == null:
		return
	airborne_combo = combo
	_launch(cards, opponent, combo_seconds, stun_seconds)


func _launch(cards: Array[CardScript], opponent: BattleFighter, seconds: float, stun_seconds: float) -> void:
	airborne_cards = cards.duplicate()
	_air_time = seconds
	_air_duration = seconds
	if opponent.airborne_cards.is_empty():
		return

	match ClashScript.resolve(opponent.airborne_cards, airborne_cards):
		ClashScript.INCOMING_WINS:
			opponent.card_broken.emit(opponent.airborne_cards.duplicate(), opponent.airborne_progress())
			opponent._cancel_card()
			opponent.stun.apply(stun_seconds)
		ClashScript.ACTIVE_WINS:
			card_broken.emit(airborne_cards.duplicate(), airborne_progress())
			_cancel_card()
			stun.apply(stun_seconds)
		ClashScript.NEGATE:
			_cancel_card()
			opponent._cancel_card()


func advance(delta: float, opponent: BattleFighter, in_reach: bool, damage_multiplier: float) -> void:
	stun.tick(delta)
	if airborne_cards.is_empty():
		return

	_air_time -= delta
	if _air_time > 0.0:
		return
	var cards: Array[CardScript] = airborne_cards
	if in_reach:
		var hit_damage: float = airborne_combo.damage if airborne_combo != null else damage + cards[0].number * damage_multiplier
		opponent.hp = maxf(opponent.hp - hit_damage, 0.0)
	_cancel_card()
	var damage_type: int = DamageTypeScript.PHYSICAL
	if cards.size() == 1 and cards[0].type == CardScript.Type.MAGIC:
		damage_type = DamageTypeScript.MAGICAL
	struck.emit(cards, in_reach, damage_type)


func _cancel_card() -> void:
	airborne_cards = []
	airborne_combo = null
	_air_time = 0.0
	_air_duration = 0.0
