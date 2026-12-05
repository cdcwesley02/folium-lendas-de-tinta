extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const RouteLogScript = preload("res://scripts/rules/route_log.gd")
const SummaryScript = preload("res://scripts/explore/summary.gd")

class MemoryProfile extends ProfileScript:
	func save(_path: String = ProfileScript.DEFAULT_PATH) -> Error:
		return OK

var _runner: SceneTree

func _init(runner: SceneTree) -> void:
	_runner = runner
	var source: ProfileScript = ProfileScript.new_default(BalanceScript.new())
	var profile: MemoryProfile = MemoryProfile.new()
	profile.collection = source.collection.duplicate(true)
	profile.deck = source.deck.duplicate()
	profile.discovered_combos = source.discovered_combos.duplicate()
	profile.level = source.level
	profile.xp = source.xp
	profile.hp_upgrades = source.hp_upgrades
	profile.card_point_upgrades = source.card_point_upgrades
	profile.damage_upgrades = source.damage_upgrades
	profile.pending_levels = source.pending_levels
	profile.ink_wallet = source.ink_wallet
	profile.ink_puddle = source.ink_puddle.duplicate(true)
	profile.domo_points = source.domo_points
	profile.chapter1_done = source.chapter1_done
	ProfileScript._shared_instance = profile

func test_route_log_records_first_visit_and_returns_independent_snapshot() -> void:
	var log: RouteLogScript = RouteLogScript.new()
	_runner.assert_true(log.record(1, DoorCardScript.RoomType.BATTLE, false, ""), "Sala inicial registra")
	_runner.assert_true(log.record(2, DoorCardScript.RoomType.TREASURE, false, "Tesouro"), "Primeira abertura registra carta")
	_runner.assert_true(not log.record(2, DoorCardScript.RoomType.REST, false, "Descanso"), "Sala repetida não registra outra entrada")
	var snapshot: Dictionary = log.snapshot("defeat", 2)
	_runner.assert_true(SummaryScript.route_display_text("rota curta").ends_with("rota curta"), "Resumo preserva rota curta")
	_runner.assert_true(SummaryScript.route_display_text("Sala 1, ".repeat(30)).length() < 80, "Resumo limita rota longa")
	(snapshot["entries"] as Array)[1]["card_name"] = "alterada"
	_runner.assert_eq(log.entries[1]["card_name"], "Tesouro", "Snapshot não compartilha dicionários")

func test_explore_run_tracks_routes_and_defeat_snapshot_before_reset() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_route([2, 4, 5, 8])
	var count: int = ExploreRunScript.route_log.entries.size()
	_runner.assert_true(not ExploreRunScript.enter_revealed_room(1, DoorCardScript.RoomType.REST), "Entrada fora de alcance falha")
	_runner.assert_eq(ExploreRunScript.route_log.entries.size(), count, "Falha não registra visita")
	_runner.assert_true(ExploreRunScript.enter_visited_room(5), "Revisita sala visitada")
	_runner.assert_eq(ExploreRunScript.route_log.entries.size(), count, "Revisita não adiciona visita")
	ExploreRunScript.finish_battle(false, 0.0)
	_runner.assert_eq(ExploreRunScript.last_summary["outcome"], "defeat", "Derrota guarda snapshot")
	_runner.assert_eq(ExploreRunScript.last_summary["end_room_id"], 5, "Snapshot guarda sala final real")
	_runner.assert_eq(ExploreRunScript.last_summary["entries"].size(), 5, "Snapshot mantém primeira abertura")
	_runner.assert_eq(ExploreRunScript.route_log.entries.size(), 4, "Rollback mantém o log do checkpoint da parte")
	_runner.assert_true(ExploreRunScript.defeat_summary_pending, "Resumo de derrota fica pendente")
	var old_snapshot: Dictionary = ExploreRunScript.last_summary.duplicate(true)
	ExploreRunScript.start(balance)
	_runner.assert_eq(ExploreRunScript.defeats, 0, "Nova partida limpa contador")
	_runner.assert_eq(ExploreRunScript.last_summary, old_snapshot, "Último resumo persiste até outro fim")

func test_distinct_paths_and_boss_victory_snapshot() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	_route([2, 4, 5, 8, 9])
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true, 61.0)
	var first: Dictionary = ExploreRunScript.last_summary.duplicate(true)
	_runner.assert_eq(first["outcome"], "victory", "Chefe concluído gera vitória")
	_runner.assert_eq(first["end_room_id"], 9, "Vitória termina no chefe")
	_runner.assert_true(first["entries"].back()["is_boss"], "Chefe fica marcado na rota")
	_runner.assert_eq(first["entries"].back()["hp_at_boss"], 80.0, "Snapshot guarda HP atual ao entrar no chefe")
	_runner.assert_eq(first["entries"].back()["hp_max_at_boss"], 80.0, "Snapshot guarda HP maximo ao entrar no chefe")
	ExploreRunScript.start(balance)
	_route([2, 3, 6, 8, 9])
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true, 60.0)
	_runner.assert_true(first["entries"] != ExploreRunScript.last_summary["entries"], "Rotas diferentes geram registros diferentes")
	_runner.assert_eq(ExploreRunScript.route_log.entries[0]["card_name"], "", "Sala inicial não usa carta")

func _route(room_ids: Array[int]) -> void:
	for room_id: int in [3, 4, 6, 7]:
		var room: Dictionary = ExploreRunScript.chapter_map.rooms[room_id]
		room["cleared"] = true
		ExploreRunScript.chapter_map.rooms[room_id] = room
	ExploreRunScript.room_complete = true
	ExploreRunScript.enemy_total = 0
	for room_id: int in room_ids:
		var current_room: Dictionary = ExploreRunScript.chapter_map.rooms[ExploreRunScript.chapter_map.current_room_id]
		current_room["cleared"] = true
		ExploreRunScript.chapter_map.rooms[ExploreRunScript.chapter_map.current_room_id] = current_room
		var room: Dictionary = ExploreRunScript.chapter_map.room_data(room_id)
		var room_type: int = DoorCardScript.RoomType.BATTLE if bool(room["is_boss"]) else DoorCardScript.RoomType.TREASURE
		var card_name: String = "Batalha" if room_type == DoorCardScript.RoomType.BATTLE else "Tesouro"
		_runner.assert_true(ExploreRunScript.enter_revealed_room(room_id, room_type, card_name), "Abre sala conectada %d" % room_id)
		ExploreRunScript.room_complete = not bool(room["is_boss"])
		ExploreRunScript.enemy_total = 1 if bool(room["is_boss"]) else 0


