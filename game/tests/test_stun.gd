extends RefCounted

const StunScript = preload("res://scripts/rules/stun.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_apply_stuns() -> void:
	var stun: StunScript = StunScript.new()
	_runner.assert_true(not stun.is_stunned(), "Começa livre")
	stun.apply(0.8)
	_runner.assert_true(stun.is_stunned(), "Aplicar atordoa")
	_runner.assert_eq(stun.remaining(), 0.8, "Duração aplicada")


func test_tick_releases_at_zero_and_never_goes_negative() -> void:
	var stun: StunScript = StunScript.new()
	stun.apply(1.0)
	stun.tick(0.25)
	_runner.assert_eq(stun.remaining(), 0.75, "Tempo restante após avanço")
	stun.tick(0.75)
	_runner.assert_true(not stun.is_stunned(), "Zero encerra o atordoamento")
	stun.tick(2.0)
	_runner.assert_eq(stun.remaining(), 0.0, "Avanço além do fim não deixa tempo negativo")


func test_shorter_stun_keeps_existing_duration() -> void:
	var stun: StunScript = StunScript.new()
	stun.apply(1.0)
	stun.tick(0.25)
	stun.apply(0.5)
	_runner.assert_eq(stun.remaining(), 0.75, "Novo atordoamento mais curto preserva o restante")


func test_longer_stun_replaces_remaining_duration() -> void:
	var stun: StunScript = StunScript.new()
	stun.apply(0.8)
	stun.tick(0.25)
	stun.apply(0.8)
	_runner.assert_eq(stun.remaining(), 0.8, "Novo atordoamento mais longo renova a duração")
