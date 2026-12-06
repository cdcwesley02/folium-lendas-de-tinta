extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const PenVisualScript = preload("res://scripts/battle/pen_visual.gd")
const CardScript = preload("res://scripts/rules/card.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const HUDScript = preload("res://scripts/ui/hud.gd")
const FighterScript = preload("res://scripts/rules/battle_fighter.gd")
const CardLingerScript = preload("res://scripts/rules/card_linger.gd")
const BattleScript = preload("res://scripts/battle/battle.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_pen_visual_reads_balance_and_cleans_configured_splashes() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var visual: PenVisualScript = PenVisualScript.new()
	_runner.root.add_child(visual)
	visual.configure(balance, 0.25)
	_runner.assert_eq(visual.pen_color, Color(str(balance.get_value("pen.color"))), "Cor neutra da pena vem do Balance")
	_runner.assert_eq(visual.ink_color, Color(str(balance.get_value("pen.ink_color"))), "Cor dos respingos vem do Balance")
	_runner.assert_eq(visual.splash_count, int(balance.get_value("pen.splash_count")), "Quantidade de respingos vem do Balance")
	_runner.assert_eq(visual.splash_seconds, float(balance.get_value("pen.splash_seconds")), "Duração dos respingos vem do Balance")
	_runner.assert_true(visual.splash_count >= 3 and visual.splash_count <= 6, "Balance configura de 3 a 6 respingos")
	_runner.assert_eq(visual.shake_seconds, 0.25, "Sacudida dura os 0,25 s existentes")
	_runner.assert_eq(float(balance.get_value("timing.card_linger_seconds")), 0.6, "Permanência da carta continua em 0,6 s")
	_runner.assert_eq(float(balance.get_value("timing.stun_seconds")), 0.8, "Atordoamento continua em 0,8 s")
	visual.set_pose(Vector2(100.0, 200.0), Vector2.RIGHT)
	visual.advance_effects(0.05)
	_runner.assert_eq(visual.get_node("Quill").rotation, 0.0, "Pena não sacode ao iniciar a batalha")
	visual.strike(Vector2.RIGHT)
	_runner.assert_true(visual.splash_node_count() <= visual.splash_count, "Golpe não excede a quantidade configurada")
	_runner.assert_eq(visual.splash_node_count(), visual.splash_count, "Golpe cria a quantidade configurada")
	var first_splash_position: Vector2 = (visual.get_node("InkSplash0") as Polygon2D).position
	visual.set_pose(Vector2(400.0, 500.0), Vector2.DOWN)
	visual.advance_effects(0.1)
	var moved_splash_position: Vector2 = (visual.get_node("InkSplash0") as Polygon2D).position
	_runner.assert_true(moved_splash_position.x > first_splash_position.x, "Respingos seguem a direção original do golpe")
	_runner.assert_true(moved_splash_position.x < 200.0, "Respingos não acompanham a pena pela arena")
	visual.advance_effects(visual.splash_seconds)
	_runner.assert_eq(visual.splash_node_count(), 0, "Respingo remove todos os nós ao terminar")
	_runner.assert_true(visual.combo_splash_count > visual.splash_count, "Combo lança mais respingos que carta única")
	visual.combo_strike(Vector2.RIGHT, "Finis", true)
	_runner.assert_eq(visual.splash_node_count(), visual.finis_splash_count, "Finis usa seu jato maior")
	_runner.assert_true(visual.finis_splash_count > visual.combo_splash_count, "Finis tem mais respingos que os outros combos")
	_runner.assert_true(visual.finis_splash_size > visual.combo_splash_size, "Finis tem respingos maiores")
	_runner.assert_true(visual.finis_splash_speed > visual.combo_splash_speed, "Jato de Finis avança mais rápido")
	visual.advance_effects(visual.shake_seconds * 0.5)
	_runner.assert_true(absf(visual.get_node("Quill").rotation) > 3.0, "Finis completa o giro da pena")
	_runner.assert_true((visual.get_node("InkSplash0") as Polygon2D).color != visual.ink_color, "Tinta de três cartas iguais brilha")
	visual.advance_effects(visual.splash_seconds)
	_runner.root.remove_child(visual)
	visual.free()


func test_combo_steps_vary_direction_and_cancel_resets_pen_and_ink() -> void:
	var visual: PenVisualScript = PenVisualScript.new()
	_runner.root.add_child(visual)
	visual.configure(BalanceScript.new(), 0.25)
	visual.set_pose(Vector2(200.0, 180.0), Vector2.RIGHT)
	visual.combo_strike_step(Vector2.RIGHT, "Folium", false, 0, 0.2)
	var first_rotation: float = visual.get_node("Quill").rotation
	var first_position: Vector2 = visual.get_node("Quill").position
	_runner.assert_true(is_equal_approx(first_rotation, -0.12), "Golpe zero inclina um pouco para cima")
	visual.set_pose(Vector2(200.0, 180.0), Vector2.RIGHT)
	_runner.assert_true(is_equal_approx(visual.get_node("Quill").position.y, first_position.y), "Atualizar pose conserva deslocamento do golpe atual")
	visual.combo_strike_step(Vector2.RIGHT, "Folium", false, 2, 0.2)
	_runner.assert_true(visual.get_node("Quill").rotation > first_rotation, "Golpe dois aponta para um ângulo diferente")
	_runner.assert_true(visual.get_node("Quill").position.y > first_position.y, "Golpe dois se desloca abaixo do primeiro")
	_runner.assert_eq(visual.shake_seconds, 0.25, "Duração padrão segue intacta para os outros golpes")
	visual.combo_strike_step(Vector2.RIGHT, "Folium", false, 1, 0.3)
	visual.advance_effects(0.25)
	_runner.assert_true(visual._shake_active, "Golpe configurado para 0,30 s continua ativo aos 0,25 s")
	visual.advance_effects(0.05)
	_runner.assert_true(not visual._shake_active, "Golpe configurado termina aos 0,30 s")
	visual.combo_strike_step(Vector2.RIGHT, "Folium", false, 2, 0.2)
	_runner.assert_true(visual.splash_node_count() > 0, "Último golpe deixa respingos durante a animação")
	visual.finish_combo_sequence()
	_runner.assert_eq(visual.splash_node_count(), 0, "Término da sequência limpa todos os respingos")
	visual.cancel_strike()
	_runner.assert_true(not visual._shake_active, "Cancelamento interrompe a animação da pena")
	_runner.assert_eq(visual.splash_node_count(), 0, "Cancelamento remove respingos")
	_runner.assert_true(is_equal_approx(visual.get_node("Quill").rotation, 0.0), "Cancelamento restaura a rotação")
	_runner.assert_true(is_equal_approx(visual.get_node("Quill").position.y, 180.0), "Cancelamento restaura a posição")
	_runner.root.remove_child(visual)
	visual.free()


func test_combo_name_reveal_uses_the_combo_band_name_and_clears() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var cases: Array[Array] = [
		["Folium", [1, 0, 0]],
		["Atramentum", [4, 4, 4]],
		["Tempestas", [7, 7, 7]],
		["Finis", [9, 9, 9]],
		["Vacuum", [0, 0, 0]],
	]
	var name_seconds: float = float(balance.get_value("pen.name_seconds"))
	for entry: Array in cases:
		var cards: Array[CardScript] = []
		for number: int in entry[1]:
			cards.append(CardScript.new(number))
		var combo: ComboScript.Result = ComboScript.evaluate(cards, balance.get_value("combos"), 2.0, 1.5, 18.0)
		_runner.assert_eq(combo.name, str(entry[0]), "Faixa resolve o nome esperado")
		var reveal = HUDScript.ComboNameReveal.new()
		reveal.begin(combo.name)
		_runner.assert_eq(reveal.visible_text.length(), 0, "Revelação começa sem letras")
		reveal.tick(name_seconds * 0.5, name_seconds, 0.3)
		_runner.assert_true(reveal.visible_text.length() <= combo.name.length(), "Revelação nunca excede o nome")
		reveal.tick(name_seconds * 0.5, name_seconds, 0.3)
		_runner.assert_eq(reveal.visible_text, combo.name, "Texto revelado é igual ao nome do combo")
		reveal.finish()
		_runner.assert_eq(reveal.visible_text, combo.name, "Golpe termina a revelação se ainda estiver escrevendo")
		_runner.assert_true(reveal.tick(0.3, name_seconds, 0.3), "Texto some depois do fade configurado")
		reveal.clear()
		_runner.assert_eq(reveal.visible_text, "", "Limpeza remove o nome em vencer, perder ou sair")
	var ink: Color = Color(str(balance.get_value("pen.ink_color")))
	var bright_name: Color = HUDScript.triple_name_color(ink, 1.0)
	_runner.assert_true(bright_name.r > ink.r and bright_name.g > ink.g and bright_name.b > ink.b, "Pulso do nome de trio clareia a tinta")


func test_real_battle_combo_launch_and_negated_names() -> void:
	var battle: Node2D = BattleScript.new()
	var player_state: FighterScript = FighterScript.new(100.0)
	var enemy_state: FighterScript = FighterScript.new(100.0)
	var player_node: Node2D = Node2D.new()
	var enemy_node: Node2D = Node2D.new()
	player_node.position = Vector2(320.0, 360.0)
	enemy_node.position = Vector2(960.0, 360.0)
	var hud: HUDScript = HUDScript.new()
	hud.size = Vector2(1280.0, 720.0)
	_runner.root.add_child(hud)
	var pen_visual: PenVisualScript = PenVisualScript.new()
	pen_visual.configure(BalanceScript.new(), 0.25)
	battle.set("return_scene_path", "res://scenes/explore/explore.tscn")
	battle.set("_player_state", player_state)
	battle.set("_enemy_state", enemy_state)
	battle.set("_player_actor_node", player_node)
	battle.set("_enemy_actor_node", enemy_node)
	var player_linger: CardLingerScript = CardLingerScript.new()
	battle.set("_player_linger", player_linger)
	battle.set("_enemy_linger", CardLingerScript.new())
	battle.set("_hud", hud)
	battle.set("_pen_visual", pen_visual)
	battle.set("_combo_bands", BalanceScript.new().get_value("combos"))
	battle.set("_combo_multiplier", 2.0)
	battle.set("_triple_bonus", 1.5)
	battle.set("_vacuum_damage", 18.0)
	battle.set("_combo_seconds", 1.2)
	battle.set("_stun_seconds", 0.8)
	battle.set("_pen_name_seconds", 0.5)
	battle.set("_pen_name_fade_seconds", 0.3)
	var player_combo: Array[CardScript] = [CardScript.new(4), CardScript.new(4), CardScript.new(4)]
	var enemy_combo: Array[CardScript] = [CardScript.new(4), CardScript.new(4), CardScript.new(4)]
	battle.call("_play_cards", player_state, enemy_state, player_combo)
	_runner.assert_eq(player_state.airborne_cards.size(), 3, "Lançamento real inicia o combo do jogador")
	_runner.assert_eq(hud.combo_name_count(), 1, "Lançamento real mostra o nome")
	battle.call("_play_cards", enemy_state, player_state, enemy_combo)
	_runner.assert_true(player_state.airborne_cards.is_empty(), "Empate anula combo do jogador")
	_runner.assert_true(enemy_state.airborne_cards.is_empty(), "Empate anula combo do inimigo")
	_runner.assert_eq(hud.combo_name_count(), 0, "Empate limpa os nomes dos dois combos")
	var folium_combo: Array[CardScript] = [CardScript.new(1), CardScript.new(2), CardScript.new(3)]
	battle.call("_play_cards", player_state, enemy_state, folium_combo)
	_runner.assert_eq(hud.combo_name_count(), 1, "Folium aparece antes de receber um choque")
	var single_six: Array[CardScript] = [CardScript.new(6)]
	battle.call("_play_cards", enemy_state, player_state, single_six)
	_runner.assert_true(player_state.airborne_cards.is_empty(), "Carta única empata e anula Folium")
	_runner.assert_eq(hud.combo_name_count(), 0, "Choque de combo contra carta única limpa o nome")
	player_state.struck.connect(Callable(battle, "_start_card_linger").bind(player_linger, true))
	var atramentum: Array[CardScript] = [CardScript.new(4), CardScript.new(4), CardScript.new(4)]
	battle.call("_play_cards", player_state, enemy_state, atramentum)
	player_state.advance(1.2, enemy_state, true, 2.0)
	_runner.assert_true(hud.combo_name_fading(false), "Golpe resolvido inicia o fade do nome")
	battle.call("_play_cards", enemy_state, player_state, atramentum)
	_runner.assert_eq(hud.combo_name_count(), 2, "Novo combo preserva o fade do golpe anterior")
	_runner.assert_true(hud.combo_name_fading(false), "Fade do golpe anterior continua ativo")
	hud.clear_combo_names()
	_runner.root.remove_child(hud)
	hud.free()
	pen_visual.free()
	player_node.free()
	enemy_node.free()
	battle.free()
