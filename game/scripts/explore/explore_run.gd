class_name ExploreRun
extends RefCounted

const BalanceScript = preload("res://scripts/rules/balance.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")
const DoorScript = preload("res://scripts/rules/door.gd")

static var active: bool = false
static var room_number: int = 1
static var room_type: int = DoorCardScript.RoomType.BATTLE
static var enemy_total: int = 0
static var enemies_remaining: int = 0
static var defeated_enemy_ids: Array[int] = []
static var current_enemy_id: int = -1
static var reward_complete: bool = false
static var chest_opened: bool = false
static var reward_points: int = 0
static var defeats: int = 0
static var route_name: String = ""
static var notice: String = ""
static var door_hand: DoorHandScript
static var initial_card: DoorCardScript
static var _balance: BalanceScript
static var _rng: RandomNumberGenerator
static var _emergency_granted_this_room: bool = false


static func start(balance: BalanceScript, reset_defeats: bool = true) -> void:
	_balance = balance
	active = true
	room_number = 1
	room_type = DoorCardScript.RoomType.BATTLE
	door_hand = DoorHandScript.new(balance)
	initial_card = door_hand.cards()[0]
	_rng = RandomNumberGenerator.new()
	_rng.randomize()
	enemy_total = int(balance.get_value("run.first_room_enemies"))
	enemies_remaining = enemy_total
	defeated_enemy_ids.clear()
	current_enemy_id = -1
	reward_complete = false
	chest_opened = false
	reward_points = 0
	route_name = ""
	_emergency_granted_this_room = false
	if reset_defeats:
		defeats = 0
	notice = ""


static func enter_second_room(destination_type: int) -> void:
	room_number = 2
	room_type = destination_type
	defeated_enemy_ids.clear()
	current_enemy_id = -1
	chest_opened = false
	reward_complete = false
	reward_points = 0
	_emergency_granted_this_room = false
	route_name = "Tesouro" if room_type == DoorCardScript.RoomType.TREASURE else "Batalha"
	if room_type == DoorCardScript.RoomType.BATTLE:
		enemy_total = int(_balance.get_value("run.second_room_enemies"))
	else:
		enemy_total = 0
	enemies_remaining = enemy_total
	notice = ""
	ensure_not_stuck()


static func complete_treasure() -> bool:
	if room_number != 2 or room_type != DoorCardScript.RoomType.TREASURE or chest_opened:
		return false
	chest_opened = true
	reward_complete = true
	reward_points = int(_balance.get_value("run.reward_treasure"))
	notice = "Sala concluída."
	return true


static func begin_battle(enemy_id: int) -> void:
	current_enemy_id = enemy_id


static func finish_battle(victory: bool) -> void:
	if not active:
		return
	if not victory:
		var balance: BalanceScript = _balance
		var next_defeat_count: int = defeats + 1
		start(balance, false)
		defeats = next_defeat_count
		notice = "Derrota. Partida reiniciada na sala 1."
		ensure_not_stuck()
		return
	if current_enemy_id < 0 or defeated_enemy_ids.has(current_enemy_id):
		return
	defeated_enemy_ids.append(current_enemy_id)
	current_enemy_id = -1
	enemies_remaining = maxi(enemy_total - defeated_enemy_ids.size(), 0)
	if enemies_remaining == 0:
		var dropped: DoorCardScript = door_hand.drop_for_room(room_number == 1, initial_card, _rng)
		if room_number == 2:
			reward_complete = true
			reward_points = int(_balance.get_value("run.reward_battle"))
			route_name = "Batalha"
			notice = "Sala concluída. Nova carta: %s." % dropped.room_name()
		else:
			notice = "Nova carta: %s." % dropped.room_name()
	else:
		notice = "Inimigo derrotado."
	ensure_not_stuck()


static func ensure_not_stuck() -> bool:
	var exit_blocked: bool = room_number == 1 and enemies_remaining == 0
	if _emergency_granted_this_room:
		return false
	var granted: bool = DoorScript.ensure_not_stuck(door_hand, exit_blocked)
	if granted:
		_emergency_granted_this_room = true
	return granted
