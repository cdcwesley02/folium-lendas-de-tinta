extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const PenVisualScript = preload("res://scripts/battle/pen_visual.gd")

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
	_runner.root.remove_child(visual)
	visual.free()
