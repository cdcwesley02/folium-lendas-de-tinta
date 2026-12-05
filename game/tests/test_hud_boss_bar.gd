extends RefCounted

const CardScript = preload("res://scripts/rules/card.gd")
const ComboScript = preload("res://scripts/rules/combo.gd")
const HudScene: PackedScene = preload("res://scenes/battle/hud.tscn")
const HudScript = preload("res://scripts/ui/hud.gd")
const VIEWPORT_SIZE: Vector2 = Vector2(1280.0, 720.0)

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_boss_show_hp_keeps_real_bar_rect_fixed_with_combos_and_enemy_positions() -> void:
	var hud: Control = _new_hud()
	hud.call("set_boss_mode", true)
	var cards: Array[CardScript] = [CardScript.new(2), CardScript.new(3), CardScript.new(4)]
	var combo: ComboScript.Result = ComboScript.Result.new()
	combo.name = "Sequência"
	hud.call("show_airborne", cards, combo, 1.0, cards, combo, 1.0, null, combo, null, combo)
	var player_group: Control = hud.get_node("ComboAirborne") as Control
	var enemy_group: Control = hud.get_node("EnemyComboAirborne") as Control
	_place_top_combo(player_group, 180.0)
	_place_top_combo(enemy_group, 800.0)
	hud.call("_move_combo_below_boss_bar", player_group, hud.get("_combo_cards"), hud.get("_combo_title"))
	hud.call("_move_combo_below_boss_bar", enemy_group, hud.get("_enemy_combo_cards"), hud.get("_enemy_combo_title"))
	hud.call("show_combo_name", "Combo jogador", false, Color.WHITE, Vector2(320.0, 30.0), false, 0.2, 1.0)
	hud.call("show_combo_name", "Combo inimigo", false, Color.WHITE, Vector2(960.0, 30.0), true, 0.2, 1.0)
	var health: Control = hud.get_node("EnemyHealth") as Control
	var fixed_rect: Rect2 = health.get_rect()
	_runner.assert_eq(fixed_rect, HudScript.boss_bar_rect(VIEWPORT_SIZE), "Nó real da barra usa o retângulo fixo")
	var bar: ProgressBar = health.get_node("Bar") as ProgressBar
	var name_label: Label = health.get_node("Name") as Label
	var hp_label: Label = health.get_node("HP") as Label
	var bar_rect: Rect2 = Rect2(health.position + bar.position, bar.size)
	var name_rect: Rect2 = Rect2(health.position + name_label.position, name_label.size)
	var hp_rect: Rect2 = Rect2(health.position + hp_label.position, hp_label.size)
	var name_text_bottom: float = name_rect.position.y + name_label.get_theme_font("font").get_height(name_label.get_theme_font_size("font_size"))
	var hp_text_bottom: float = hp_rect.position.y + hp_label.get_theme_font("font").get_height(hp_label.get_theme_font_size("font_size"))
	_runner.assert_true(name_text_bottom < bar_rect.position.y, "Glyphs do nome do chefe terminam antes da faixa")
	_runner.assert_true(hp_text_bottom < bar_rect.position.y, "Glyphs do HP terminam antes da faixa")
	for enemy_position: Vector2 in [Vector2.ZERO, Vector2(1280.0, 0.0), Vector2(0.0, 720.0), Vector2(1280.0, 720.0), VIEWPORT_SIZE * 0.5]:
		hud.call("show_hp", 80.0, 250.0, enemy_position)
		_runner.assert_eq(health.get_rect(), fixed_rect, "Posições extremas e combos não movem a barra")
	_assert_bar_clear_of_combo_nodes(hud, health)
	var player_health: Control = hud.get_node("PlayerHealth") as Control
	var carousel: Control = hud.get_node("Carousel") as Control
	_runner.assert_true(not fixed_rect.intersects(player_health.get_rect()), "Barra não cruza vida do jogador")
	for node_path: String in ["Previous", "Top", "Next", "CardCount", "ReloadHint", "Stored/First", "Stored/Second", "Stored/Third"]:
		var carousel_node: Control = carousel.get_node(node_path) as Control
		_runner.assert_true(
			not fixed_rect.intersects(_node_rect_in_hud(carousel_node, hud)),
			"Barra não cruza o elemento %s do carrossel" % node_path
		)
	hud.free()


func test_common_enemy_bar_still_floats_and_clears_combo_space() -> void:
	var hud: Control = _new_hud()
	hud.call("set_boss_mode", false)
	var health: Control = hud.get_node("EnemyHealth") as Control
	hud.call("show_hp", 80.0, 200.0, Vector2(640.0, 130.0))
	_runner.assert_eq(health.position.y, 18.0, "Inimigo comum mantém posição flutuante original")
	var player_group: Control = hud.get_node("ComboAirborne") as Control
	var enemy_group: Control = hud.get_node("EnemyComboAirborne") as Control
	_place_top_combo(player_group, 570.0)
	_place_top_combo(enemy_group, 800.0)
	hud.call("show_hp", 80.0, 200.0, Vector2(640.0, 130.0))
	_runner.assert_eq(health.position.y, 0.0, "Clearance ainda sobe a barra comum para o combo")
	hud.free()


func _new_hud() -> Control:
	var hud: Control = HudScene.instantiate() as Control
	hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud.size = VIEWPORT_SIZE
	hud.notification(Node.NOTIFICATION_READY)
	hud.call("set_max_hp", 80.0, 300.0)
	hud.call("set_enemy_name", "Curupira")
	return hud


func _place_top_combo(group: Control, start_x: float) -> void:
	group.visible = true
	for index: int in range(3):
		var card: ColorRect = group.get_node(["First", "Second", "Third"][index]) as ColorRect
		card.position = Vector2(start_x + float(index) * 54.0, 42.0)
		card.size = Vector2(50.0, 50.0)
	var title: Label = group.get_node("Title") as Label
	title.position = Vector2(start_x - 22.0, 0.0)
	title.size = Vector2(212.0, 42.0)
	title.text = "Combo"


func _assert_bar_clear_of_combo_nodes(hud: Control, health: Control) -> void:
	var fixed_rect: Rect2 = health.get_rect()
	for group_name: String in ["ComboAirborne", "EnemyComboAirborne"]:
		var group: Control = hud.get_node(group_name) as Control
		var title: Label = group.get_node("Title") as Label
		_runner.assert_true(
			not fixed_rect.intersects(_node_rect_in_hud(title, hud)),
			"Barra não cruza título do combo"
		)
		for card_name: String in ["First", "Second", "Third"]:
			var card: ColorRect = group.get_node(card_name) as ColorRect
			if card.visible:
				_runner.assert_true(
					not fixed_rect.intersects(_node_rect_in_hud(card, hud)),
					"Barra não cruza cartas do combo"
				)
	for combo_name: String in ["PlayerComboName", "EnemyComboName"]:
		var label: Label = hud.get_node(combo_name) as Label
		_runner.assert_true(not fixed_rect.intersects(label.get_rect()), "Barra não cruza o nome do combo")


func _node_rect_in_hud(node: Control, hud: Control) -> Rect2:
	var origin: Vector2 = node.position
	var parent: Node = node.get_parent()
	while parent != null and parent != hud:
		if parent is Control:
			origin += (parent as Control).position
		parent = parent.get_parent()
	return Rect2(origin, node.size)
