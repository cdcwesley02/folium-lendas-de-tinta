extends Control

const BalanceScript = preload("res://scripts/rules/balance.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const EXPLORE_SCENE_PATH: String = "res://scenes/explore/explore.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/menu/main_menu.tscn"

@onready var _route: Label = $Center/Content/Route
@onready var _title: Label = $Center/Content/Title
@onready var _reward: Label = $Center/Content/Reward
@onready var _rooms: Label = $Center/Content/Rooms
@onready var _defeats: Label = $Center/Content/Defeats
@onready var _final_hp: Label = $Center/Content/FinalHP
@onready var _wallet: Label = $Center/Content/Wallet
@onready var _replay: Button = $Center/Content/Replay
@onready var _menu: Button = $Center/Content/Menu


static func title_for_run(boss_was_defeated: bool) -> String:
	return ("Cap" + String.chr(237) + "tulo 1 conclu" + String.chr(237) + "do") if boss_was_defeated else ("Partida conclu" + String.chr(237) + "da")


static func final_hp_text(current_hp: float, max_hp: float) -> String:
	return "Vida final: %s / %s" % [_hp_amount(current_hp), _hp_amount(max_hp)]


static func gains_text(xp: int, ink: int, dp: int, cards: Array[String]) -> String:
	var card_names: PackedStringArray = []
	for card: String in cards:
		card_names.append(card)
	var card_text: String = "Nenhuma" if card_names.is_empty() else ", ".join(card_names)
	return "Ganhos: %d XP, %d Tinta, %d DP\nCartas: %s" % [xp, ink, dp, card_text]


static func _hp_amount(value: float) -> String:
	return str(int(value)) if value == floorf(value) else str(value)


func _ready() -> void:
	_title.text = title_for_run(ExploreRunScript.boss_defeated)
	_route.text = "Rota: %s" % ExploreRunScript.route_name
	_reward.text = gains_text(
		ExploreRunScript.run_xp, ExploreRunScript.run_ink, ExploreRunScript.run_dp, ExploreRunScript.run_cards
	)
	_rooms.text = "Salas concluídas: %d" % ExploreRunScript.rooms_completed
	_defeats.text = "Derrotas nesta partida: %d" % ExploreRunScript.defeats
	var balance: BalanceScript = BalanceScript.new()
	var max_hp: float = ProfileScript.shared().max_hp(balance)
	_final_hp.text = final_hp_text(ExploreRunScript.player_hp, max_hp)
	_wallet.text = "Tinta: %d" % ProfileScript.shared().ink_wallet
	_replay.focus_neighbor_left = _replay.get_path_to(_menu)
	_replay.focus_neighbor_right = _replay.get_path_to(_menu)
	_replay.focus_neighbor_top = _replay.get_path_to(_menu)
	_replay.focus_neighbor_bottom = _replay.get_path_to(_menu)
	_menu.focus_neighbor_left = _menu.get_path_to(_replay)
	_menu.focus_neighbor_right = _menu.get_path_to(_replay)
	_menu.focus_neighbor_top = _menu.get_path_to(_replay)
	_menu.focus_neighbor_bottom = _menu.get_path_to(_replay)
	_replay.pressed.connect(_replay_run)
	_menu.pressed.connect(_return_to_menu)
	_replay.grab_focus()


func _replay_run() -> void:
	ExploreRunScript.start(BalanceScript.new())
	get_tree().change_scene_to_file(EXPLORE_SCENE_PATH)


func _return_to_menu() -> void:
	ExploreRunScript.active = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
