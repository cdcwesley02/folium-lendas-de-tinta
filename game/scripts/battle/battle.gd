extends Node2D

const BalanceScript = preload("res://scripts/rules/balance.gd")
const BattleDecksScript = preload("res://scripts/rules/battle_decks.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const CardLingerScript = preload("res://scripts/rules/card_linger.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const ComboExecutionScript = preload("res://scripts/rules/combo_execution.gd")
const ComboStrikeSequenceScript = preload("res://scripts/rules/combo_strike_sequence.gd")
const FighterScript = preload("res://scripts/rules/battle_fighter.gd")
const DeckScript = preload("res://scripts/rules/deck.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const LevelingScript = preload("res://scripts/rules/leveling.gd")
const InkScript = preload("res://scripts/rules/ink.gd")
const PlayerScript = preload("res://scripts/battle/player.gd")
const EnemyScript = preload("res://scripts/battle/enemy.gd")
const PenVisualScript = preload("res://scripts/battle/pen_visual.gd")
const EnemyAIScript = preload("res://scripts/battle/enemy_ai.gd")
const HUDScript = preload("res://scripts/ui/hud.gd")
const HUDScene: PackedScene = preload("res://scenes/battle/hud.tscn")
const LevelUpPanelScene: PackedScene = preload("res://scenes/battle/level_up_panel.tscn")
const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const EXPLORE_SCENE: String = "res://scenes/explore/explore.tscn"
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const STUN_TINT: Color = Color(0.85, 0.5, 1.0)
const STRIKE_DISTANCE: float = 50.0
const STRIKE_SECONDS: float = 0.25
const HIT_FLASH_SECONDS: float = 0.15
const HIT_FLASH_COLOR: Color = Color(1.0, 0.19, 0.19)

# A pendência acompanha o perfil compartilhado ao reiniciar a arena.
static var _discovery_save_pending: bool = false

@export var attack_reach: float = 110.0
@export_file("*.tscn") var return_scene_path: String = MAIN_MENU_SCENE


static func starting_player_hp(max_hp: float, battle_return_path: String, run_hp: float) -> float:
	if battle_return_path == EXPLORE_SCENE:
		return clampf(run_hp, 0.0, max_hp)
	return max_hp


static func resolve_enemy_config(balance: BalanceScript, overrides: Dictionary = {}) -> Dictionary:
	var deck_min: int = int(balance.get_value("enemy.common.deck_min"))
	var deck_max: int = int(balance.get_value("enemy.common.deck_max"))
	if overrides.has("deck_size"):
		deck_min = int(overrides["deck_size"])
		deck_max = deck_min
	return {
		"name": str(overrides.get("name", "Inimigo")),
		"hp": float(overrides.get("hp", balance.get_value("enemy.common.hp"))),
		"damage": float(overrides.get("damage", balance.get_value("enemy.common.damage"))),
		"deck_min": deck_min,
		"deck_max": deck_max,
		"number_min": int(overrides.get("number_min", balance.get_value("enemy.common.number_min"))),
		"number_max": int(overrides.get("number_max", balance.get_value("enemy.common.number_max"))),
		"combo_chance": float(overrides.get("combo_chance", balance.get_value("enemy.common.combo_chance"))),
		"combo_every_seconds": float(overrides.get("combo_every_seconds", 0.0)),
	}


static func generate_enemy_deck(rng: RandomNumberGenerator, config: Dictionary) -> Array[CardScript]:
	return BattleDecksScript.common_enemy(
		rng,
		int(config["deck_min"]),
		int(config["deck_max"]),
		int(config["number_min"]),
		int(config["number_max"])
	)

@onready var _player: PlayerScript = $Player
@onready var _enemy: EnemyScript = $Enemy
@onready var _player_shape: Polygon2D = $Player/Shape
@onready var _player_card: Label = $Player/Card
@onready var _enemy_card: Label = $Enemy/Card
@onready var _player_card_offset: Vector2 = _player_card.position
@onready var _enemy_card_offset: Vector2 = _enemy_card.position
@onready var _hud_layer: CanvasLayer = $HUD
@onready var _result: ColorRect = $HUD/Result
@onready var _result_title: Label = $HUD/Result/Title
@onready var _result_restart: Label = $HUD/Result/Restart

var _player_state: FighterScript
var _enemy_state: FighterScript
var _profile: ProfileScript
var _level_up_panel: Control
var _hud: HUDScript
var _player_linger: CardLingerScript
var _enemy_linger: CardLingerScript
var _player_linger_combo: ComboScript.Result
var _enemy_linger_combo: ComboScript.Result
var _player_combo_sequence: ComboStrikeSequenceScript
var _player_combo_sequence_cards: Array[CardScript] = []
var _player_combo_sequence_result: ComboScript.Result
var _player_combo_sequence_hit: bool = false
var _player_combo_sequence_target: CanvasItem
var _player_combo_sequence_target_color: Color
var _player_combo_sequence_duration: float = 0.0
var _card_seconds: float
var _card_linger_seconds: float
var _combo_seconds: float
var _stun_seconds: float
var _pen_name_seconds: float
var _pen_name_fade_seconds: float
var _damage_multiplier: float
var _combo_bands: Dictionary
var _combo_multiplier: float
var _triple_bonus: float
var _vacuum_damage: float
var _strike_tweens: Dictionary[CanvasItem, Tween] = {}
var _player_combo_strike: Tween
var _flash_tweens: Dictionary[CanvasItem, Tween] = {}
var _enemy_config: Dictionary = {}
var _enemy_max_hp: float
var _victory_xp_awarded: bool = false
var _victory_animation_active: bool = false
var _awaiting_attack_release: bool = false
var _pen_visual: PenVisualScript
var _player_actor_node: Node2D
var _enemy_actor_node: Node2D


func configure_enemy(
	hp: float, deck_size: int, number_min: int, number_max: int,
	combo_every_seconds: float, damage: float, enemy_name: String = "Curupira"
) -> void:
	_enemy_config = {
		"name": enemy_name,
		"hp": hp,
		"deck_size": deck_size,
		"number_min": number_min,
		"number_max": number_max,
		"combo_every_seconds": combo_every_seconds,
		"damage": damage,
	}


func _ready() -> void:
	_player_actor_node = _player
	_enemy_actor_node = _enemy
	var balance: BalanceScript = BalanceScript.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()

	_profile = ProfileScript.shared()
	var player_max_hp: float = _profile.max_hp(balance)
	var player_damage: float = _profile.damage_value(balance)
	var player_hp: float = starting_player_hp(
		player_max_hp,
		return_scene_path if ExploreRunScript.active else MAIN_MENU_SCENE,
		ExploreRunScript.player_hp
	)
	var enemy_setup: Dictionary = resolve_enemy_config(balance, _enemy_config)
	var enemy_hp: float = float(enemy_setup["hp"])
	_enemy_max_hp = enemy_hp
	_player_state = FighterScript.new(player_hp, player_damage)
	_enemy_state = FighterScript.new(enemy_hp, float(enemy_setup["damage"]))
	_player_linger = CardLingerScript.new()
	_enemy_linger = CardLingerScript.new()
	_player_state.struck.connect(_animate_strike.bind(_player, _enemy, _player_shape, _enemy, _enemy.color))
	_enemy_state.struck.connect(_animate_strike.bind(_enemy, _player, _enemy, _player_shape, _player_shape.color))
	_player_state.struck.connect(_start_card_linger.bind(_player_linger, true))
	_enemy_state.struck.connect(_start_card_linger.bind(_enemy_linger, false))
	_card_seconds = float(balance.get_value("timing.card_seconds"))
	_card_linger_seconds = float(balance.get_value("timing.card_linger_seconds"))
	_player_combo_sequence = ComboStrikeSequenceScript.new()
	_player_combo_sequence_duration = _card_linger_seconds / float(ComboScript.CARD_COUNT)
	_player_combo_sequence.configure(_player_combo_sequence_duration)
	_combo_seconds = float(balance.get_value("timing.combo_seconds"))
	_stun_seconds = float(balance.get_value("timing.stun_seconds"))
	_damage_multiplier = float(balance.get_value("damage.single_multiplier"))
	_combo_bands = balance.get_value("combos")
	_combo_multiplier = float(balance.get_value("damage.combo_multiplier"))
	_triple_bonus = float(balance.get_value("damage.triple_bonus"))
	_vacuum_damage = float(balance.get_value("damage.vacuum"))
	var hold_seconds: float = float(balance.get_value("reload.hold_seconds"))
	var cards_lost: int = int(balance.get_value("reload.cards_lost"))
	var min_cards: int = int(balance.get_value("reload.min_cards"))

	_player.deck = DeckScript.new(BattleDecksScript.starting(_profile.deck, _profile.collection), cards_lost, min_cards)
	_player.move_speed = float(balance.get_value("player.move_speed"))
	_player.reload_hold_seconds = hold_seconds

	var enemy_cards: Array[CardScript] = generate_enemy_deck(rng, enemy_setup)
	_enemy.deck = DeckScript.new(enemy_cards, cards_lost, min_cards)
	_enemy.move_speed = float(balance.get_value("enemy.common.move_speed"))
	_enemy.ai = EnemyAIScript.new(
		rng,
		float(balance.get_value("enemy.common.pause_min")),
		float(balance.get_value("enemy.common.pause_max")),
		hold_seconds,
		float(enemy_setup["combo_chance"]),
		float(enemy_setup["combo_every_seconds"])
	)
	$HUD/PlayerHP.queue_free()
	$HUD/EnemyHP.queue_free()
	$HUD/DeckTop.queue_free()
	_hud = HUDScene.instantiate() as HUDScript
	_hud_layer.add_child(_hud)
	_hud_layer.move_child(_hud, 0)
	_player_state.card_broken.connect(_on_player_card_broken)
	_player_state.card_broken.connect(_on_combo_card_broken.bind(false))
	_enemy_state.card_broken.connect(_on_combo_card_broken.bind(true))
	_pen_visual = PenVisualScript.new()
	_pen_visual.configure(balance, STRIKE_SECONDS)
	_pen_visual.z_index = 2
	add_child(_pen_visual)
	_pen_name_seconds = float(balance.get_value("pen.name_seconds"))
	_pen_name_fade_seconds = float(balance.get_value("pen.name_fade_seconds"))
	_hud.victory_xp_animation_finished.connect(_on_victory_xp_animation_finished)
	_hud.set_max_hp(player_max_hp, enemy_hp)
	_hud.set_enemy_name(str(enemy_setup["name"]))
	_hud.set_boss_mode(ExploreRunScript.active and ExploreRunScript.boss_room)
	_update_view()


func _physics_process(delta: float) -> void:
	_player_linger.tick(delta)
	_enemy_linger.tick(delta)
	_advance_player_combo_sequence(delta)
	if _result.visible:
		_cancel_player_combo_sequence()
		if _victory_animation_active or is_instance_valid(_level_up_panel):
			return
		if _awaiting_attack_release:
			if not AttackGuard.is_pressed():
				_awaiting_attack_release = false
			return
		if AttackGuard.just_pressed():
			var explore_battle: bool = return_scene_path == EXPLORE_SCENE
			if explore_battle:
				ExploreRunScript.finish_battle(_enemy_state.hp <= 0.0, _player_state.hp)
			var show_defeat_summary: bool = explore_battle and ExploreRunScript.defeat_summary_pending
			var destination_scene: String = "res://scenes/explore/summary.tscn" if show_defeat_summary else return_scene_path
			get_tree().change_scene_to_file(destination_scene)
		else:
			_update_view()
		return

	var in_reach: bool = _player.position.distance_to(_enemy.position) <= attack_reach
	_player_state.advance(delta, _enemy_state, in_reach, _damage_multiplier)
	_enemy_state.advance(delta, _player_state, in_reach, _damage_multiplier)
	if _enemy_state.hp == 0.0 or _player_state.hp == 0.0:
		_cancel_player_combo_sequence()
		var victory: bool = _enemy_state.hp == 0.0
		_hud.clear_combo_names()
		if not victory and return_scene_path == EXPLORE_SCENE:
			ExploreRunScript.register_defeat()
		_result_title.text = "Vitória" if victory else "Derrota"
		_result.show()
		if victory and not _victory_xp_awarded:
			_award_victory_xp()
		_update_view()
		return

	var arena: Rect2 = get_viewport_rect().grow(-EnemyScript.BODY_RADIUS)
	var player_cards: Array[CardScript] = _player.step(
		delta, arena, _player_state.stun, _player_state.can_play(), not _player_combo_is_active()
	)
	_play_cards(_player_state, _enemy_state, player_cards)

	var enemy_cards: Array[CardScript] = _enemy.step(
		delta, _player.position, _enemy_state.stun, _enemy_state.can_play()
	)
	_play_cards(_enemy_state, _player_state, enemy_cards)
	if _player_state.is_stunned():
		_player.cancel_reload()
		_cancel_player_combo_sequence()
	_update_view()


func _exit_tree() -> void:
	_cancel_player_combo_sequence()


func _process(_delta: float) -> void:
	_sync_pen_pose()


func _play_cards(attacker: FighterScript, target: FighterScript, cards: Array[CardScript]) -> void:
	var attacker_cards_before: Array[CardScript] = attacker.airborne_cards.duplicate()
	var target_cards_before: Array[CardScript] = target.airborne_cards.duplicate()
	if cards.size() == 1 and cards[0] != null and attacker.can_play():
		if attacker == _player_state:
			_cancel_player_combo_sequence()
		_cancel_linger_for(attacker)
		attacker.play(cards[0], target, _card_seconds, _stun_seconds)
		_clear_cancelled_combo_names(attacker, target, cards, attacker_cards_before, target_cards_before)
	elif cards.size() == ComboScript.CARD_COUNT and attacker.can_play():
		_cancel_linger_for(attacker)
		var combo: ComboScript.Result = ComboScript.evaluate(
			cards, _combo_bands, _combo_multiplier, _triple_bonus, _vacuum_damage
		)
		var attacker_node: Node2D = _enemy_actor_node if attacker == _enemy_state else _player_actor_node
		_hud.show_combo_name(
			combo.name, combo.is_triple, _pen_visual.ink_color, attacker_node.position,
			attacker == _enemy_state, _pen_name_seconds, _pen_name_fade_seconds
		)
		attacker.play_combo(cards, combo, target, _combo_seconds, _stun_seconds)
		_clear_cancelled_combo_names(attacker, target, cards, attacker_cards_before, target_cards_before)
		if attacker == _player_state and return_scene_path != EXPLORE_SCENE and _record_discovery(combo.name):
			_hud.show_discovery(combo.name)


func _player_combo_is_active() -> bool:
	if _player_state == null or _player_linger == null:
		return false
	return ComboExecutionScript.is_active(
		_player_state.airborne_combo != null,
		_player_linger_combo != null and _player_linger.is_active(),
		_player_combo_sequence != null and _player_combo_sequence.is_running(),
		not _result.visible
	)


func _clear_cancelled_combo_names(
	attacker: FighterScript, target: FighterScript, launched_cards: Array[CardScript],
	attacker_cards_before: Array[CardScript], target_cards_before: Array[CardScript]
) -> void:
	if launched_cards.size() == ComboScript.CARD_COUNT and attacker_cards_before.is_empty() and attacker.airborne_cards.is_empty():
		_hud.cancel_combo_name(attacker == _enemy_state)
	if target_cards_before.size() == ComboScript.CARD_COUNT and target.airborne_cards.is_empty():
		_hud.cancel_combo_name(target == _enemy_state)


func _start_card_linger(
	cards: Array[CardScript], _hit: bool, _damage_type: int, linger: CardLingerScript, from_player: bool
) -> void:
	linger.start(cards, _card_linger_seconds)
	var combo: ComboScript.Result
	if cards.size() == ComboScript.CARD_COUNT:
		combo = ComboScript.evaluate(
			cards, _combo_bands, _combo_multiplier, _triple_bonus, _vacuum_damage
		)
		_hud.finish_combo_name(not from_player)
	if from_player:
		_player_linger_combo = combo
	else:
		_enemy_linger_combo = combo


func _cancel_linger_for(attacker: FighterScript) -> void:
	if attacker == _player_state:
		_player_linger.cancel()
		_player_linger_combo = null
	else:
		_enemy_linger.cancel()
		_enemy_linger_combo = null


func _record_discovery(combo_name: String) -> bool:
	var is_new: bool = _profile.discover(combo_name.to_lower())
	if is_new or _discovery_save_pending:
		var save_error: Error = _profile.save()
		_discovery_save_pending = save_error != OK
		if _discovery_save_pending:
			push_warning("Não foi possível gravar a descoberta no perfil: %s." % error_string(save_error))
	return is_new


func _award_victory_xp() -> void:
	_victory_xp_awarded = true
	var balance: BalanceScript = BalanceScript.new()
	var xp_path: String = "xp.common"
	if ExploreRunScript.active and ExploreRunScript.boss_room:
		xp_path = "xp.boss"
	var amount: int = int(balance.get_value(xp_path))
	var ink_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	ink_rng.randomize()
	var ink_amount: int = InkScript.drop(ink_rng, balance, ExploreRunScript.active and ExploreRunScript.boss_room)
	_profile.ink_wallet += ink_amount
	var award: Dictionary = LevelingScript.award_xp(_profile, amount, balance)
	if ExploreRunScript.active and return_scene_path == EXPLORE_SCENE:
		ExploreRunScript.record_battle_rewards(amount, ink_amount)
	var save_error: Error = _profile.save()
	if save_error != OK:
		push_warning("Não foi possível gravar a experiência: %s." % error_string(save_error))
	_victory_animation_active = true
	_result_restart.text = "Aguarde a experiência e escolha sua melhoria"
	_hud.show_victory_xp(
		int(award["previous_xp"]),
		int(award["starting_threshold"]),
		int(award["xp"]),
		int(award["xp_to_next"]),
		amount,
		int(award["levels_gained"])
	)
	_hud.show_victory_ink(ink_amount)


func _on_victory_xp_animation_finished() -> void:
	_victory_animation_active = false
	if _profile.pending_levels > 0:
		_show_level_up_panel()
	else:
		_awaiting_attack_release = true
		_result_restart.text = "J / A para continuar"


func _show_level_up_panel() -> void:
	var panel: Control = LevelUpPanelScene.instantiate() as Control
	panel.connect("upgrade_chosen", _on_level_up_chosen)
	_level_up_panel = panel
	_hud_layer.add_child(panel)
	panel.call("configure", BalanceScript.new())


func _on_level_up_chosen(upgrade: int) -> void:
	if not LevelingScript.choose_upgrade(_profile, upgrade):
		return
	var balance: BalanceScript = BalanceScript.new()
	if bool(balance.get_value("level.full_heal_on_level_up")):
		var max_hp: float = _profile.max_hp(balance)
		_player_state.hp = max_hp
		if ExploreRunScript.active:
			ExploreRunScript.player_hp = max_hp
		_hud.set_max_hp(max_hp, _enemy_max_hp)
	var save_error: Error = _profile.save()
	if save_error != OK:
		push_warning("Não foi possível gravar a melhoria: %s." % error_string(save_error))
	_level_up_panel.queue_free()
	_level_up_panel = null
	_update_view()
	if _profile.pending_levels > 0:
		_show_level_up_panel()
	else:
		_awaiting_attack_release = true
		_result_restart.text = "J / A para continuar"


func _animate_strike(
	_cards: Array[CardScript], hit: bool, _damage_type: int, attacker: Node2D, target: Node2D,
	attacker_body: CanvasItem, target_body: CanvasItem, target_color: Color
) -> void:
	if attacker == _player and _cards.size() == ComboScript.CARD_COUNT:
		_start_player_combo_sequence(_cards, hit, target_body, target_color)
		return
	var direction: Vector2 = attacker.position.direction_to(target.position)
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT if attacker == _player else Vector2.LEFT
	if attacker == _player and is_instance_valid(_pen_visual):
		_pen_visual.strike(direction)

	var previous_strike: Tween = _strike_tweens.get(attacker_body)
	if previous_strike != null:
		previous_strike.kill()
	var strike: Tween = create_tween()
	_strike_tweens[attacker_body] = strike
	strike.tween_property(attacker_body, "offset", direction * STRIKE_DISTANCE, STRIKE_SECONDS * 0.5)
	strike.tween_property(attacker_body, "offset", Vector2.ZERO, STRIKE_SECONDS * 0.5)

	if hit:
		var previous_flash: Tween = _flash_tweens.get(target_body)
		if previous_flash != null:
			previous_flash.kill()
		target_body.set("color", HIT_FLASH_COLOR)
		var flash: Tween = create_tween()
		_flash_tweens[target_body] = flash
		flash.tween_interval(HIT_FLASH_SECONDS)
		flash.tween_callback(target_body.set.bind("color", target_color))


func _start_player_combo_sequence(cards: Array[CardScript], hit: bool, target_body: CanvasItem, target_color: Color) -> void:
	if _player_combo_sequence == null:
		_player_combo_sequence = ComboStrikeSequenceScript.new()
		_player_combo_sequence_duration = _card_linger_seconds / float(ComboScript.CARD_COUNT)
		_player_combo_sequence.configure(_player_combo_sequence_duration)
	if not _player_combo_sequence.start(cards):
		return
	_player_combo_sequence_cards = cards.duplicate()
	_player_combo_sequence_result = ComboScript.evaluate(
		cards, _combo_bands, _combo_multiplier, _triple_bonus, _vacuum_damage
	)
	_player_combo_sequence_hit = hit
	_player_combo_sequence_target = target_body
	_player_combo_sequence_target_color = target_color
	_handle_player_combo_sequence_events(_player_combo_sequence.advance(0.0))


func _advance_player_combo_sequence(delta: float) -> void:
	if _player_combo_sequence == null or not _player_combo_sequence.is_running():
		return
	_handle_player_combo_sequence_events(_player_combo_sequence.advance(delta))


func _handle_player_combo_sequence_events(events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		if str(event.get("type", "")) == "strike_started":
			_start_player_combo_visual(int(event["index"]))
		elif str(event.get("type", "")) == "finished":
			_finish_player_combo_sequence()


func _start_player_combo_visual(index: int) -> void:
	if index < 0 or index >= _player_combo_sequence_cards.size() or not is_instance_valid(_player_actor_node) or not is_instance_valid(_enemy_actor_node):
		return
	var direction: Vector2 = _player_actor_node.position.direction_to(_enemy_actor_node.position)
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	if is_instance_valid(_pen_visual):
		_pen_visual.combo_strike_step(
			direction, _player_combo_sequence_result.name, _player_combo_sequence_result.is_triple,
			index, _player_combo_sequence_duration
		)
	if is_instance_valid(_player_shape):
		var previous_strike: Tween = _strike_tweens.get(_player_shape)
		if previous_strike != null:
			previous_strike.kill()
		var strike: Tween = create_tween()
		_strike_tweens[_player_shape] = strike
		var varied_direction: Vector2 = direction.rotated(float(index - 1) * 0.12)
		strike.tween_property(_player_shape, "offset", varied_direction * STRIKE_DISTANCE, _player_combo_sequence_duration * 0.5)
		strike.tween_property(_player_shape, "offset", Vector2.ZERO, _player_combo_sequence_duration * 0.5)
	if _player_combo_sequence_hit and is_instance_valid(_player_combo_sequence_target):
		var previous_flash: Tween = _flash_tweens.get(_player_combo_sequence_target)
		if previous_flash != null:
			previous_flash.kill()
		_player_combo_sequence_target.set("color", HIT_FLASH_COLOR)
		var flash: Tween = create_tween()
		_flash_tweens[_player_combo_sequence_target] = flash
		flash.tween_interval(HIT_FLASH_SECONDS)
		flash.tween_callback(_player_combo_sequence_target.set.bind("color", _player_combo_sequence_target_color))


func _finish_player_combo_sequence() -> void:
	if is_instance_valid(_player_shape):
		_player_shape.offset = Vector2.ZERO
	if is_instance_valid(_pen_visual):
		_pen_visual.finish_combo_sequence()
	_clear_player_combo_sequence_state()


func _cancel_player_combo_sequence() -> void:
	if _player_combo_sequence == null or (_player_combo_sequence_cards.is_empty() and not _player_combo_sequence.is_running()):
		return
	_player_combo_sequence.cancel()
	if is_instance_valid(_player_linger):
		_player_linger.cancel()
	_player_linger_combo = null
	var strike: Tween = _strike_tweens.get(_player_shape)
	if strike != null:
		strike.kill()
		_strike_tweens.erase(_player_shape)
	if is_instance_valid(_player_shape):
		_player_shape.offset = Vector2.ZERO
	if is_instance_valid(_pen_visual):
		_pen_visual.cancel_strike()
	if is_instance_valid(_player_combo_sequence_target):
		var flash: Tween = _flash_tweens.get(_player_combo_sequence_target)
		if flash != null:
			flash.kill()
			_flash_tweens.erase(_player_combo_sequence_target)
		_player_combo_sequence_target.set("color", _player_combo_sequence_target_color)
	_clear_player_combo_sequence_state()


func _clear_player_combo_sequence_state() -> void:
	_player_combo_sequence_cards.clear()
	_player_combo_sequence_result = null
	_player_combo_sequence_hit = false
	_player_combo_sequence_target = null
	_player_combo_sequence_target_color = Color.WHITE


func _on_player_card_broken(cards: Array[CardScript], progress: float) -> void:
	if is_instance_valid(_hud) and cards.size() == 1:
		_hud.smear_broken_card(cards[0], progress)


func _on_combo_card_broken(cards: Array[CardScript], _progress: float, from_enemy: bool) -> void:
	if is_instance_valid(_hud) and cards.size() == ComboScript.CARD_COUNT:
		_hud.cancel_combo_name(from_enemy)


func _update_view() -> void:
	_sync_pen_pose()
	var reload_progress: float = 0.0 if _result.visible else _player.reload_progress()
	_hud.show_deck(_player.deck, reload_progress)
	_hud.show_slots(_player.card_slots)
	_hud.show_airborne(
		_player_state.airborne_cards, _player_state.airborne_combo, _player_state.airborne_progress(),
		_enemy_state.airborne_cards, _enemy_state.airborne_combo, _enemy_state.airborne_progress(),
		_player_linger, _player_linger_combo, _enemy_linger, _enemy_linger_combo
	)
	_hud.show_hp(_player_state.hp, _enemy_state.hp, _enemy.get_global_transform_with_canvas().origin)
	_player_shape.self_modulate = STUN_TINT if _player_state.is_stunned() else Color.WHITE
	_enemy.self_modulate = STUN_TINT if _enemy_state.is_stunned() else Color.WHITE
	_player_card.text = "Atordoado" if _player_state.is_stunned() else ""
	_enemy_card.text = "Atordoado" if _enemy_state.is_stunned() else ""
	if not _enemy_state.is_stunned() and _enemy.ai.is_reloading:
		_enemy_card.text = "Recarga"
	_position_card_label(_player_card, _player.position, _player_card_offset)
	_position_card_label(_enemy_card, _enemy.position, _enemy_card_offset)


func _sync_pen_pose() -> void:
	if not is_instance_valid(_pen_visual):
		return
	_pen_visual.set_pose(
		_player.position + _player_shape.offset + Vector2(3.0, -4.0),
		_enemy.position - _player.position
	)


func _position_card_label(label: Label, actor_position: Vector2, offset: Vector2) -> void:
	var viewport: Rect2 = get_viewport_rect()
	var label_position: Vector2 = actor_position + offset
	if label_position.y < viewport.position.y:
		label_position.y = actor_position.y + EnemyScript.BODY_RADIUS
	label.position = label_position.clamp(viewport.position, viewport.end - label.size) - actor_position
