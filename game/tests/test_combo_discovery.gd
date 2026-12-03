extends RefCounted

const BattleScript = preload("res://scripts/battle/battle.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")


class RecordingProfile extends ProfileScript:
	var saves: int = 0

	func save(_path: String = ProfileScript.DEFAULT_PATH) -> Error:
		saves += 1
		return OK


var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_discovery_saves_only_for_the_first_combo_of_a_band() -> void:
	var battle: BattleScript = BattleScript.new()
	var profile: RecordingProfile = RecordingProfile.new()
	battle._profile = profile

	_runner.assert_true(battle._record_discovery("Atramentum"), "Primeiro combo da faixa é novo")
	_runner.assert_true(not battle._record_discovery("Atramentum"), "Segundo combo da faixa não é novo")
	_runner.assert_eq(profile.discovered_combos, ["atramentum"], "Perfil usa nome em minúsculas")
	_runner.assert_eq(profile.saves, 1, "Salva apenas na primeira descoberta")
	battle.free()


func test_known_combo_retries_a_pending_save_without_new_discovery() -> void:
	var battle: BattleScript = BattleScript.new()
	var profile: RecordingProfile = RecordingProfile.new()
	profile.discover("atramentum")
	battle._profile = profile
	BattleScript._discovery_save_pending = true

	_runner.assert_true(not battle._record_discovery("Atramentum"), "Repetição não mostra aviso")
	_runner.assert_eq(profile.saves, 1, "Repetição tenta gravar a descoberta pendente")
	_runner.assert_true(not battle._record_discovery("Atramentum"), "Faixa continua conhecida")
	_runner.assert_eq(profile.saves, 1, "Gravação bem-sucedida encerra a pendência")
	battle.free()
