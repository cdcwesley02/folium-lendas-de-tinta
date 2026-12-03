extends Control

const BalanceScript = preload("res://scripts/rules/balance.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const EXPLORE_SCENE_PATH: String = "res://scenes/explore/explore.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/menu/main_menu.tscn"

@onready var _route: Label = $Center/Content/Route
@onready var _title: Label = $Center/Content/Title
@onready var _reward: Label = $Center/Content/Reward
@onready var _rooms: Label = $Center/Content/Rooms
@onready var _defeats: Label = $Center/Content/Defeats
@onready var _replay: Button = $Center/Content/Replay
@onready var _menu: Button = $Center/Content/Menu


static func title_for_run(boss_was_defeated: bool) -> String:
	return "Capítulo concluído (protótipo)" if boss_was_defeated else "Partida concluída"


func _ready() -> void:
	_title.text = title_for_run(ExploreRunScript.boss_defeated)
	_route.text = "Rota: %s" % ExploreRunScript.route_name
	_reward.text = "Recompensa: %d" % ExploreRunScript.reward_points
	_rooms.text = "Salas concluídas: %d" % ExploreRunScript.rooms_completed
	_defeats.text = "Derrotas nesta partida: %d" % ExploreRunScript.defeats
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
