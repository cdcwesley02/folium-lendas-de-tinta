extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const LevelingScript = preload("res://scripts/rules/leveling.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")

var _runner: SceneTree
var _balance: BalanceScript


func _init(runner: SceneTree) -> void:
	_runner = runner
	_balance = BalanceScript.new()


func test_xp_thresholds_carry_over_between_levels() -> void:
	var level_two: ProfileScript = ProfileScript.new_default(_balance)
	LevelingScript.award_xp(level_two, 100, _balance)
	_runner.assert_eq(level_two.level, 2, "100 XP sobe ao nível 2")
	_runner.assert_eq(level_two.xp, 0, "XP exata não deixa sobra")
	_runner.assert_eq(level_two.pending_levels, 1, "Subida cria uma escolha pendente")
	_runner.assert_eq(LevelingScript.xp_to_next_level(level_two.level, _balance), 150, "Próximo nível exige 150 XP")

	var level_three: ProfileScript = ProfileScript.new_default(_balance)
	LevelingScript.award_xp(level_three, 250, _balance)
	_runner.assert_eq(level_three.level, 3, "250 XP atravessa os limites de 100 e 150")
	_runner.assert_eq(level_three.xp, 0, "Sobra é carregada para o próximo nível")
	_runner.assert_eq(level_three.pending_levels, 2, "Duas subidas pedem duas escolhas")

	var no_level: ProfileScript = ProfileScript.new_default(_balance)
	LevelingScript.award_xp(no_level, 20, _balance)
	_runner.assert_eq(no_level.level, 1, "20 XP não sobe de nível")
	_runner.assert_eq(no_level.xp, 20, "20 XP permanece no progresso atual")
	_runner.assert_eq(no_level.pending_levels, 0, "Sem subida não há escolha pendente")


func test_each_level_choice_only_increases_its_attribute() -> void:
	var hp_profile: ProfileScript = ProfileScript.new_default(_balance)
	hp_profile.pending_levels = 1
	_runner.assert_true(LevelingScript.choose_upgrade(hp_profile, LevelingScript.Upgrade.HP), "Escolha HP é aceita")
	_runner.assert_eq(hp_profile.max_hp(_balance), 95.0, "HP máximo sobe de 80 para 95")
	_runner.assert_eq(hp_profile.card_point_limit(_balance), 120, "Escolha HP não altera pontos")
	_runner.assert_eq(hp_profile.damage_value(_balance), 2.0, "Escolha HP não altera Dano")
	_runner.assert_eq(hp_profile.pending_levels, 0, "Escolha consome um nível pendente")

	var points_profile: ProfileScript = ProfileScript.new_default(_balance)
	points_profile.pending_levels = 1
	_runner.assert_true(LevelingScript.choose_upgrade(points_profile, LevelingScript.Upgrade.CARD_POINTS), "Escolha de pontos é aceita")
	_runner.assert_eq(points_profile.max_hp(_balance), 80.0, "Escolha de pontos não altera HP")
	_runner.assert_eq(points_profile.card_point_limit(_balance), 130, "Pontos sobem de 120 para 130")
	_runner.assert_eq(points_profile.damage_value(_balance), 2.0, "Escolha de pontos não altera Dano")

	var damage_profile: ProfileScript = ProfileScript.new_default(_balance)
	damage_profile.pending_levels = 1
	_runner.assert_true(LevelingScript.choose_upgrade(damage_profile, LevelingScript.Upgrade.DAMAGE), "Escolha de Dano é aceita")
	_runner.assert_eq(damage_profile.max_hp(_balance), 80.0, "Escolha de Dano não altera HP")
	_runner.assert_eq(damage_profile.card_point_limit(_balance), 120, "Escolha de Dano não altera pontos")
	_runner.assert_eq(damage_profile.damage_value(_balance), 3.0, "Dano sobe de 2 para 3")


func test_multiple_pending_levels_are_chosen_one_at_a_time() -> void:
	var profile: ProfileScript = ProfileScript.new_default(_balance)
	LevelingScript.award_xp(profile, 250, _balance)
	_runner.assert_true(LevelingScript.choose_upgrade(profile, LevelingScript.Upgrade.HP), "Primeiro nível pode ser escolhido")
	_runner.assert_eq(profile.pending_levels, 1, "Resta uma escolha após a primeira")
	_runner.assert_true(LevelingScript.choose_upgrade(profile, LevelingScript.Upgrade.DAMAGE), "Segundo nível pode ser escolhido")
	_runner.assert_eq(profile.pending_levels, 0, "Duas escolhas resolvem os níveis pendentes")
	_runner.assert_eq(profile.hp_upgrades, 1, "Primeira escolha fica salva")
	_runner.assert_eq(profile.damage_upgrades, 1, "Segunda escolha fica salva")
