extends Node2D

const BalanceScript = preload("res://scripts/rules/balance.gd")
const BattleDecksScript = preload("res://scripts/rules/battle_decks.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const FighterScript = preload("res://scripts/rules/battle_fighter.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const PlayerScript = preload("res://scripts/battle/player.gd")
const EnemyScript = preload("res://scripts/battle/enemy.gd")
const EnemyAIScript = preload("res://scripts/battle/enemy_ai.gd")
const HUDScript = preload("res://scripts/ui/hud.gd")
const HUDScene: PackedScene = preload("res://scenes/battle/hud.tscn")

@export var attack_reach: float = 110.0

@onready var _player: PlayerScript = $Player
@onready var _enemy: EnemyScript = $Enemy
@onready var _player_card: Label = $Player/Card
@onready var _enemy_card: Label = $Enemy/Card
@onready var _hud_layer: CanvasLayer = $HUD
@onready var _result: ColorRect = $HUD/Result
@onready var _result_title: Label = $HUD/Result/Title

var _player_state: FighterScript
var _enemy_state: FighterScript
var _hud: HUDScript
var _card_seconds: float
var _stun_seconds: float
var _damage_multiplier: float


func _ready() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()

	var player_hp: float = float(balance.get_value("player.hp_start"))
	var enemy_hp: float = float(balance.get_value("enemy.common.hp"))
	_player_state = FighterScript.new(player_hp)
	_enemy_state = FighterScript.new(enemy_hp)
	_card_seconds = float(balance.get_value("timing.card_seconds"))
	_stun_seconds = float(balance.get_value("timing.stun_seconds"))
	_damage_multiplier = float(balance.get_value("damage.single_multiplier"))
	var hold_seconds: float = float(balance.get_value("reload.hold_seconds"))
	var cards_lost: int = int(balance.get_value("reload.cards_lost"))
	var min_cards: int = int(balance.get_value("reload.min_cards"))

	var starting_counts: Dictionary = balance.get_value("starting_deck")
	_player.deck = DeckScript.new(BattleDecksScript.starting(starting_counts), cards_lost, min_cards)
	_player.move_speed = float(balance.get_value("player.move_speed"))
	_player.reload_hold_seconds = hold_seconds

	var enemy_cards: Array[CardScript] = BattleDecksScript.common_enemy(
		rng,
		int(balance.get_value("enemy.common.deck_min")),
		int(balance.get_value("enemy.common.deck_max")),
		int(balance.get_value("enemy.common.number_min")),
		int(balance.get_value("enemy.common.number_max"))
	)
	_enemy.deck = DeckScript.new(enemy_cards, cards_lost, min_cards)
	_enemy.move_speed = float(balance.get_value("enemy.common.move_speed"))
	_enemy.ai = EnemyAIScript.new(
		rng,
		float(balance.get_value("enemy.common.pause_min")),
		float(balance.get_value("enemy.common.pause_max")),
		hold_seconds
	)
	$HUD/PlayerHP.queue_free()
	$HUD/EnemyHP.queue_free()
	$HUD/DeckTop.queue_free()
	_hud = HUDScene.instantiate() as HUDScript
	_hud_layer.add_child(_hud)
	_hud_layer.move_child(_hud, 0)
	_hud.set_max_hp(player_hp, enemy_hp)
	_update_view()


func _physics_process(delta: float) -> void:
	if _result.visible:
		if Input.is_action_just_pressed("attack"):
			get_tree().reload_current_scene()
		return

	var in_reach: bool = _player.position.distance_to(_enemy.position) <= attack_reach
	_player_state.advance(delta, _enemy_state, in_reach, _damage_multiplier)
	_enemy_state.advance(delta, _player_state, in_reach, _damage_multiplier)
	if _enemy_state.hp == 0.0 or _player_state.hp == 0.0:
		_result_title.text = "Vitória" if _enemy_state.hp == 0.0 else "Derrota"
		_result.show()
		_update_view()
		return

	var arena: Rect2 = get_viewport_rect().grow(-EnemyScript.BODY_RADIUS)
	var player_card: CardScript = _player.step(
		delta, arena, not _player_state.is_stunned(), _player_state.can_play()
	)
	_player_state.play(player_card, _enemy_state, _card_seconds, _stun_seconds)

	var enemy_card: CardScript = _enemy.step(
		delta, _player.position, not _enemy_state.is_stunned(), _enemy_state.can_play()
	)
	_enemy_state.play(enemy_card, _player_state, _card_seconds, _stun_seconds)
	_update_view()


func _update_view() -> void:
	var reload_progress: float = 0.0 if _result.visible else _player.reload_progress()
	_hud.show_deck(_player.deck, reload_progress)
	_hud.show_hp(_player_state.hp, _enemy_state.hp, _enemy.get_global_transform_with_canvas().origin)
	_player_card.text = _airborne_text(_player_state)
	_enemy_card.text = _airborne_text(_enemy_state)
	if _enemy_card.text.is_empty() and _enemy.ai.is_reloading:
		_enemy_card.text = "Recarga"


func _airborne_text(fighter: FighterScript) -> String:
	if fighter.airborne_card != null:
		return str(fighter.airborne_card.number)
	return "Atordoado" if fighter.is_stunned() else ""
