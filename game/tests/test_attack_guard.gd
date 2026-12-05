extends RefCounted

const AttackGuardScript = preload("res://scripts/rules/attack_guard.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_input_map_keeps_existing_accept_keys_and_adds_j() -> void:
	var has_j: bool = false
	var has_enter: bool = false
	var has_keypad_enter: bool = false
	var has_space: bool = false
	var has_a_button: bool = false
	for event: InputEvent in InputMap.action_get_events("ui_accept"):
		if event is InputEventKey:
			var key: InputEventKey = event as InputEventKey
			has_j = has_j or key.physical_keycode == KEY_J
			has_enter = has_enter or key.keycode == KEY_ENTER
			has_keypad_enter = has_keypad_enter or key.keycode == KEY_KP_ENTER
			has_space = has_space or key.keycode == KEY_SPACE
		elif event is InputEventJoypadButton:
			has_a_button = has_a_button or event.button_index == JOY_BUTTON_A
	_runner.assert_true(has_j, "ui_accept inclui J físico")
	_runner.assert_true(has_enter, "ui_accept mantém Enter")
	_runner.assert_true(has_keypad_enter, "ui_accept mantém Enter do teclado numérico")
	_runner.assert_true(has_space, "ui_accept mantém Espaço")
	_runner.assert_true(has_a_button, "ui_accept mantém A do controle")
	var has_attack_j: bool = false
	var has_attack_a: bool = false
	for event: InputEvent in InputMap.action_get_events("attack"):
		if event is InputEventKey:
			has_attack_j = has_attack_j or (event as InputEventKey).physical_keycode == KEY_J
		elif event is InputEventJoypadButton:
			has_attack_a = has_attack_a or event.button_index == JOY_BUTTON_A
	_runner.assert_true(has_attack_j and has_attack_a, "attack conserva J e A")


func test_guard_consumes_focused_attack_until_release_and_ignores_echo() -> void:
	var state: AttackGuardScript.GuardState = AttackGuardScript.GuardState.new()
	state.observe(true, false, false)
	_runner.assert_true(state.can_read_attack(true), "Toque sem interface focada continua sendo ataque")
	state.observe(true, false, true)
	_runner.assert_true(state.is_blocked(), "Interface focada consome o toque de ataque")
	_runner.assert_true(not state.can_read_attack(true), "Jogo não lê o toque consumido")
	state.observe(true, false, true, true)
	_runner.assert_true(state.is_blocked(), "Eco não cria novo toque nem libera a guarda")
	state.observe(false, true, true)
	_runner.assert_true(state.is_blocked(), "Soltar mantém o toque consumido até fechar o quadro")
	state.after_physics_frame(state.pending_release_generation())
	_runner.assert_true(not state.is_blocked(), "Soltura libera a guarda depois do quadro do toque")
	_runner.assert_true(state.can_read_attack(true), "Novo toque depois de soltar passa")
	state.observe(true, false, true, true)
	_runner.assert_true(not state.is_blocked(), "Eco de J não confirma como novo toque")
	state.observe(true, false, false)
	_runner.assert_true(not state.is_blocked(), "Ataque sem interface focada não aciona a guarda")


func test_press_and_release_before_physics_still_consumes_the_same_touch() -> void:
	var state: AttackGuardScript.GuardState = AttackGuardScript.GuardState.new()
	var down: InputEventKey = InputEventKey.new()
	down.physical_keycode = KEY_J
	down.pressed = true
	var up: InputEventKey = InputEventKey.new()
	up.physical_keycode = KEY_J
	up.pressed = false
	state.observe(down.is_action_pressed("attack"), down.is_action_released("attack"), true, down.echo)
	state.observe(up.is_action_pressed("attack"), up.is_action_released("attack"), true, up.echo)
	_runner.assert_true(not state.can_read_attack(true), "Soltar no mesmo quadro não devolve o toque ao jogo")
	state.after_physics_frame(state.pending_release_generation())
	_runner.assert_true(state.can_read_attack(true), "Novo pressionamento depois desse quadro funciona")


func test_real_j_and_a_events_match_both_actions_and_release() -> void:
	var key_down: InputEventKey = InputEventKey.new()
	key_down.physical_keycode = KEY_J
	key_down.pressed = true
	var key_up: InputEventKey = InputEventKey.new()
	key_up.physical_keycode = KEY_J
	key_up.pressed = false
	_runner.assert_true(key_down.is_action_pressed("ui_accept"), "Evento J confirma o botão em foco")
	_runner.assert_true(key_down.is_action_pressed("attack"), "Evento J continua sendo ataque")
	_runner.assert_true(key_up.is_action_released("attack"), "Soltar J libera a guarda")

	var button_down: InputEventJoypadButton = InputEventJoypadButton.new()
	button_down.button_index = JOY_BUTTON_A
	button_down.pressed = true
	var button_up: InputEventJoypadButton = InputEventJoypadButton.new()
	button_up.button_index = JOY_BUTTON_A
	button_up.pressed = false
	_runner.assert_true(button_down.is_action_pressed("ui_accept"), "Evento A confirma o botão em foco")
	_runner.assert_true(button_down.is_action_pressed("attack"), "Evento A continua sendo ataque")
	_runner.assert_true(button_up.is_action_released("attack"), "Soltar A libera a guarda")


func test_manual_interface_handler_can_consume_attack_event() -> void:
	var guard: Node = AttackGuardScript.new()
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_J
	event.pressed = true
	guard.call("consume_event", event)
	_runner.assert_true(bool(guard.call("is_blocked")), "Grade de portas pode consumir J antes de confirmar")
	var release: InputEventKey = InputEventKey.new()
	release.physical_keycode = KEY_J
	release.pressed = false
	guard.call("_input", release)
	_runner.assert_true(bool(guard.call("is_blocked")), "Soltura não expõe o mesmo toque no quadro atual")
	var state: AttackGuardScript.GuardState = guard.get("_state") as AttackGuardScript.GuardState
	state.after_physics_frame(state.pending_release_generation())
	_runner.assert_true(not bool(guard.call("is_blocked")), "O quadro seguinte libera novo toque manual")
	var a_down: InputEventJoypadButton = InputEventJoypadButton.new()
	a_down.button_index = JOY_BUTTON_A
	a_down.pressed = true
	guard.call("consume_event", a_down)
	_runner.assert_true(bool(guard.call("is_blocked")), "Grade de portas também consome A antes de confirmar")
	guard.free()
