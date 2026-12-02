extends RefCounted

const TimingScript = preload("res://scripts/rules/enemy_action_timing.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_pauses_before_each_card() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var expected_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	expected_rng.seed = 42
	var timing: TimingScript = TimingScript.new(rng, 1.0, 2.0, 1.5)

	for index: int in range(2):
		var pause: float = expected_rng.randf_range(1.0, 2.0)
		_runner.assert_eq(timing.advance(2.0, false, false), TimingScript.Action.WAIT, "Pausa não avança enquanto não pode jogar")
		_runner.assert_eq(timing.advance(pause * 0.5, false, true), TimingScript.Action.WAIT, "Aguarda a pausa sorteada")
		_runner.assert_eq(timing.advance(pause * 0.5, false, true), TimingScript.Action.PLAY_CARD, "Joga quando a pausa sorteada termina")


func test_empty_deck_reloads_then_waits_for_next_card() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var timing: TimingScript = TimingScript.new(rng, 1.0, 1.0, 1.5)
	timing.advance(0.75, false, true)

	_runner.assert_eq(timing.advance(0.5, true, false), TimingScript.Action.WAIT, "Deck vazio inicia recarga")
	_runner.assert_true(timing.is_reloading, "Recarga em andamento")
	_runner.assert_eq(timing.advance(0.75, true, true), TimingScript.Action.WAIT, "Aguarda duração da recarga")
	_runner.assert_eq(timing.advance(0.25, true, true), TimingScript.Action.FINISH_RELOAD, "Sinaliza reposição do deck")
	_runner.assert_true(not timing.is_reloading, "Recarga encerrada")
	_runner.assert_eq(timing.advance(0.5, false, true), TimingScript.Action.WAIT, "Inicia pausa após recarga")
	_runner.assert_eq(timing.advance(0.5, false, true), TimingScript.Action.PLAY_CARD, "Joga depois da nova pausa")


func test_stun_preserves_pause_and_cancels_reload() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var timing: TimingScript = TimingScript.new(rng, 1.0, 1.0, 1.5)
	timing.advance(0.25, false, true)
	_runner.assert_eq(timing.advance(2.0, false, true, true), TimingScript.Action.WAIT, "Não joga atordoado")
	_runner.assert_eq(timing.advance(0.5, false, true), TimingScript.Action.WAIT, "Pausa não avança durante o atordoamento")
	_runner.assert_eq(timing.advance(0.25, false, true), TimingScript.Action.PLAY_CARD, "Retoma a pausa de onde parou")

	timing.advance(1.0, true, true)
	_runner.assert_true(timing.is_reloading, "Recarga em curso antes do atordoamento")
	_runner.assert_eq(timing.advance(2.0, true, true, true), TimingScript.Action.WAIT, "Não recarrega atordoado")
	_runner.assert_true(not timing.is_reloading, "Atordoamento cancela a recarga em andamento")
	_runner.assert_eq(timing.advance(1.0, true, true), TimingScript.Action.WAIT, "Recarga começa do zero")
	_runner.assert_eq(timing.advance(0.5, true, true), TimingScript.Action.FINISH_RELOAD, "Completa a nova recarga")
