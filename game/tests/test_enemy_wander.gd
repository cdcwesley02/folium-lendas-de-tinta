extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorScript = preload("res://scripts/rules/door.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const ExploreSceneScript = preload("res://scripts/explore/explore.gd")
const EnemyWanderScript = preload("res://scripts/explore/enemy_wander.gd")

var _runner: SceneTree


func _init(runner: SceneTree) -> void:
	_runner = runner


func test_seeded_wander_alternates_movement_and_pause_inside_bounds() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 431
	var wanderer: EnemyWanderScript = EnemyWanderScript.new(rng)
	var bounds: Rect2 = Rect2(Vector2.ZERO, Vector2(90.0, 90.0))
	var position: Vector2 = Vector2(40.0, 40.0)
	var marker_size: Vector2 = Vector2(10.0, 10.0)
	var player_center: Vector2 = Vector2(300.0, 300.0)
	wanderer.advance(
		position, marker_size, player_center, 0.0, bounds,
		220.0, 60.0, 90.0, 1.0, 2.0, 0.5, 38.0, false
	)
	var direction: Vector2 = wanderer.direction
	var walk_seconds: float = wanderer.remaining_seconds
	_runner.assert_true(walk_seconds >= 1.0 and walk_seconds <= 2.0, "Duração sorteada do vagar fica entre 1 e 2 segundos")
	var walked: EnemyWanderScript.Step = wanderer.advance(
		position, marker_size, player_center, walk_seconds, bounds,
		220.0, 60.0, 90.0, 1.0, 2.0, 0.5, 38.0, false
	)
	_runner.assert_eq(walked.state, EnemyWanderScript.State.PAUSE, "Vagar passa a pausa após 1 a 2 segundos")
	_runner.assert_eq(walked.position, (position + direction * 60.0 * walk_seconds).clamp(bounds.position, bounds.end), "Passo respeita velocidade e limites")
	_runner.assert_eq(wanderer.remaining_seconds, 0.5, "Pausa usa meio segundo configurado")
	var paused_midway: EnemyWanderScript.Step = wanderer.advance(
		walked.position, marker_size, player_center, 0.25, bounds,
		220.0, 60.0, 90.0, 1.0, 2.0, 0.5, 38.0, false
	)
	_runner.assert_eq(paused_midway.state, EnemyWanderScript.State.PAUSE, "Estado continua pausado após um quarto de segundo")
	_runner.assert_eq(paused_midway.position, walked.position, "Inimigo não se move durante a pausa")
	var paused: EnemyWanderScript.Step = wanderer.advance(
		paused_midway.position, marker_size, player_center, 0.25, bounds,
		220.0, 60.0, 90.0, 1.0, 2.0, 0.5, 38.0, false
	)
	_runner.assert_eq(paused.state, EnemyWanderScript.State.WANDER, "Pausa de meio segundo reinicia o vagar")
	_runner.assert_eq(paused.position, walked.position, "Pausa inteira não altera a posição")
	_runner.assert_true(
		paused.position.x >= bounds.position.x and paused.position.x <= bounds.end.x
		and paused.position.y >= bounds.position.y and paused.position.y <= bounds.end.y,
		"Posição permanece dentro da sala"
	)


func test_enemy_chases_inside_sight_and_returns_to_wander_outside() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 432
	var wanderer: EnemyWanderScript = EnemyWanderScript.new(rng)
	var bounds: Rect2 = Rect2(Vector2.ZERO, Vector2(500.0, 500.0))
	var marker_size: Vector2 = Vector2(10.0, 10.0)
	var start: Vector2 = Vector2(100.0, 100.0)
	var chasing: EnemyWanderScript.Step = wanderer.advance(
		start, marker_size, Vector2(200.0, 105.0), 0.5, bounds,
		220.0, 60.0, 90.0, 1.0, 2.0, 0.5, 38.0, false
	)
	_runner.assert_eq(chasing.state, EnemyWanderScript.State.CHASE, "Jogador a menos de 220 px inicia perseguição")
	_runner.assert_true(chasing.position.x > start.x, "Perseguição avança em direção ao jogador")
	var wandering: EnemyWanderScript.Step = wanderer.advance(
		chasing.position, marker_size, Vector2(480.0, 480.0), 0.1, bounds,
		220.0, 60.0, 90.0, 1.0, 2.0, 0.5, 38.0, false
	)
	_runner.assert_eq(wandering.state, EnemyWanderScript.State.WANDER, "Jogador fora de alcance retoma vagar")


func test_grace_freezes_enemy_and_disables_contact() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 433
	var wanderer: EnemyWanderScript = EnemyWanderScript.new(rng)
	var position: Vector2 = Vector2(20.0, 20.0)
	var marker_size: Vector2 = Vector2(10.0, 10.0)
	var result: EnemyWanderScript.Step = wanderer.advance(
		position, marker_size, position + marker_size * 0.5, 0.25,
		Rect2(Vector2.ZERO, Vector2(100.0, 100.0)),
		220.0, 60.0, 90.0, 1.0, 2.0, 0.5, 38.0, true
	)
	_runner.assert_eq(result.position, position, "Inimigo não se move durante a margem")
	_runner.assert_true(not result.contact, "Margem impede iniciar contato de batalha")
	_runner.assert_eq(result.state, EnemyWanderScript.State.WANDER, "Estado não avança durante a margem")
	var contact: EnemyWanderScript.Step = wanderer.advance(
		position, marker_size, position + marker_size * 0.5, 0.01,
		Rect2(Vector2.ZERO, Vector2(100.0, 100.0)),
		220.0, 60.0, 90.0, 1.0, 2.0, 0.5, 38.0, false
	)
	_runner.assert_true(contact.contact, "Contato detectado depois do fim da margem")
	_runner.assert_true(ExploreSceneScript != null, "Controlador de exploração carrega com a regra de movimento")


func test_boss_waits_until_sight_then_chases() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 434
	var boss: EnemyWanderScript = EnemyWanderScript.new(rng, true)
	var bounds: Rect2 = Rect2(Vector2.ZERO, Vector2(500.0, 500.0))
	var marker_size: Vector2 = Vector2(10.0, 10.0)
	var position: Vector2 = Vector2(300.0, 300.0)
	var waiting: EnemyWanderScript.Step = boss.advance(
		position, marker_size, Vector2(20.0, 20.0), 1.0, bounds,
		220.0, 60.0, 70.0, 1.0, 2.0, 0.5, 38.0, false
	)
	_runner.assert_eq(waiting.state, EnemyWanderScript.State.WAIT, "Chefe espera fora do alcance")
	_runner.assert_eq(waiting.position, position, "Chefe parado permanece imóvel")
	var chasing: EnemyWanderScript.Step = boss.advance(
		position, marker_size, Vector2(200.0, 300.0), 0.5, bounds,
		220.0, 60.0, 70.0, 1.0, 2.0, 0.5, 38.0, false
	)
	_runner.assert_eq(chasing.state, EnemyWanderScript.State.CHASE, "Chefe persegue ao entrar no alcance")
	_runner.assert_true(chasing.position.x < position.x, "Chefe avança na direção do jogador")


func test_battle_room_drops_one_door_after_last_common_enemy_only() -> void:
	var balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(balance)
	var hand_size: int = ExploreRunScript.door_hand.size()
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true, 80.0)
	_runner.assert_eq(ExploreRunScript.door_hand.size(), hand_size, "Derrotar inimigo não final mantém a mão")
	ExploreRunScript.begin_battle(1)
	ExploreRunScript.finish_battle(true, 80.0)
	_runner.assert_eq(ExploreRunScript.door_hand.size(), hand_size + 1, "Último inimigo comum concede uma carta de porta")

	for room_id: int in [4, 6, 7]:
		var room: Dictionary = ExploreRunScript.chapter_map.rooms[room_id]
		room["cleared"] = true
		ExploreRunScript.chapter_map.rooms[room_id] = room
	for room_id: int in [2, 3, 5, 8]:
		var current_room: Dictionary = ExploreRunScript.chapter_map.rooms[ExploreRunScript.chapter_map.current_room_id]
		current_room["cleared"] = true
		ExploreRunScript.chapter_map.rooms[ExploreRunScript.chapter_map.current_room_id] = current_room
		var cards: Array[DoorCardScript] = ExploreRunScript.door_hand.cards()
		if cards.is_empty():
			ExploreRunScript.door_hand.add(DoorCardScript.new(DoorCardScript.RoomType.BATTLE))
			cards = ExploreRunScript.door_hand.cards()
		var card: DoorCardScript = cards[0]
		var destination: Variant = DoorScript.new(ExploreRunScript.door_hand).confirm(card)
		_runner.assert_true(destination is Dictionary, "Carta confirma o proximo caminho")
		_runner.assert_true(
			ExploreRunScript.enter_revealed_room(room_id, int(destination["room_type"])),
			"Mapa avanca pela sala %d" % room_id
		)
		ExploreRunScript.room_complete = true
	var before_boss: int = ExploreRunScript.door_hand.size()
	_runner.assert_true(ExploreRunScript.enter_boss_room(), "Preparação permite entrar no chefe")
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true, 80.0)
	_runner.assert_eq(ExploreRunScript.door_hand.size(), before_boss, "Chefe não concede carta de porta")

	var room_balance: BalanceScript = BalanceScript.new()
	ExploreRunScript.start(room_balance)
	ExploreRunScript.door_hand.add(DoorCardScript.new(DoorCardScript.RoomType.BATTLE))
	ExploreRunScript.room_complete = true
	_runner.assert_true(
		ExploreRunScript.enter_revealed_room(2, DoorCardScript.RoomType.BATTLE),
		"Partida entra em sala de batalha escolhida"
	)
	var hand_before_room_reward: int = ExploreRunScript.door_hand.size()
	ExploreRunScript.begin_battle(0)
	ExploreRunScript.finish_battle(true, 80.0)
	_runner.assert_eq(
		ExploreRunScript.door_hand.size(), hand_before_room_reward + 1,
		"Sala de batalha escolhida também concede carta"
	)
