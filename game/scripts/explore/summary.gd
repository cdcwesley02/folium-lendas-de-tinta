extends Control

const BalanceScript = preload("res://scripts/rules/balance.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const BookEntryScript = preload("res://scripts/rules/book_entry.gd")
const ChapterMapScript = preload("res://scripts/rules/chapter_map.gd")
const MapPanelScript = preload("res://scripts/explore/map_panel.gd")
const EXPLORE_SCENE_PATH: String = "res://scenes/explore/explore.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/menu/main_menu.tscn"

@onready var _route: Label = $Center/Content/Route
@onready var _title: Label = $Center/Content/Title
@onready var _reward: Label = $Center/Content/RewardScroll/Reward
@onready var _reward_scroll: ScrollContainer = $Center/Content/RewardScroll
@onready var _reward_scroll_hint: Label = $Center/Content/RewardScrollHint
@onready var _rooms: Label = $Center/Content/Rooms
@onready var _defeats: Label = $Center/Content/Defeats
@onready var _final_hp: Label = $Center/Content/FinalHP
@onready var _boss_hp: Label = $Center/Content/BossHP
@onready var _wallet: Label = $Center/Content/Wallet
@onready var _replay: Button = $Center/Content/Replay
@onready var _menu: Button = $Center/Content/Menu
@onready var _map: MapPanelScript = $Center/Content/RouteMap


static func title_for_run(boss_was_defeated: bool) -> String:
	return ("Cap" + String.chr(237) + "tulo 1 conclu" + String.chr(237) + "do") if boss_was_defeated else ("Partida conclu" + String.chr(237) + "da")


static func menu_button_text(via_atrio: bool) -> String:
	return "Voltar ao Átrio" if via_atrio else "Voltar ao menu"


static func final_hp_text(current_hp: float, max_hp: float) -> String:
	return "Vida final: %s / %s" % [_hp_amount(current_hp), _hp_amount(max_hp)]


static func gains_text(xp: int, ink: int, dp: int, cards: Array[String]) -> String:
	var card_names: PackedStringArray = []
	for card: String in cards:
		card_names.append(card)
	var card_text: String = "Nenhuma" if card_names.is_empty() else ", ".join(card_names)
	return "Ganhos: %d XP, %d Tinta, %d DP\nCartas: %s" % [xp, ink, dp, card_text]


static func route_display_text(route: String) -> String:
	const MAX_ROUTE_CHARS: int = 60
	if route.length() <= MAX_ROUTE_CHARS:
		return "Rota: %s" % route
	return "Rota: %s…" % route.left(MAX_ROUTE_CHARS)


static func _hp_amount(value: float) -> String:
	return str(int(value)) if value == floorf(value) else str(value)


func _ready() -> void:
	var defeat_summary: bool = ExploreRunScript.defeat_summary_pending
	var snapshot: Dictionary = ExploreRunScript.last_summary
	_menu.text = menu_button_text(BookEntryScript.via_atrio)
	if defeat_summary:
		_replay.text = "Tentar de novo"
	_title.text = (
		"Derrota — voltou à entrada de %s" % str(ExploreRunScript.checkpoint.get("part_id", "Origem"))
		if defeat_summary else title_for_run(ExploreRunScript.boss_defeated)
	)
	_route.text = route_display_text(ExploreRunScript.route_name)
	_reward.text = gains_text(
		ExploreRunScript.run_xp, ExploreRunScript.run_ink, ExploreRunScript.run_dp, ExploreRunScript.run_cards
	)
	_rooms.text = "Salas concluídas: %d" % ExploreRunScript.rooms_completed
	_defeats.text = "Derrotas nesta partida: %d" % ExploreRunScript.defeats
	var balance: BalanceScript = BalanceScript.new()
	var max_hp: float = ProfileScript.shared().max_hp(balance)
	_final_hp.text = final_hp_text(ExploreRunScript.player_hp, max_hp)
	_wallet.text = "Tinta: %d" % ProfileScript.shared().ink_wallet
	if defeat_summary:
		_route.hide()
		_reward_scroll.hide()
		_rooms.hide()
		_final_hp.hide()
		_boss_hp.hide()
		_wallet.hide()
	var display_map: ChapterMapScript = ChapterMapScript.new()
	var entries: Array = snapshot.get("entries", [])
	for entry: Variant in entries:
		if not entry is Dictionary:
			continue
		var room_id: int = int(entry["room_id"])
		for neighbor_id: int in display_map.neighbors(room_id):
			if int(display_map.room_data(neighbor_id)["state"]) == ChapterMapScript.State.VISITED:
				display_map.current_room_id = neighbor_id
				break
		display_map.reveal(room_id, int(entry["room_type"]))
	if not entries.is_empty() and snapshot.has("end_room_id"):
		var last_entry: Dictionary = entries.back()
		if last_entry.has("hp_at_boss"):
			_boss_hp.text = "Vida ao enfrentar o Curupira: %s / %s" % [str(int(last_entry["hp_at_boss"])), str(int(last_entry.get("hp_max_at_boss", ProfileScript.shared().max_hp(balance))))]
			_boss_hp.show()
	_map.configure_route(display_map, snapshot)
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
	call_deferred("_update_reward_scroll_hint")


func _process(_delta: float) -> void:
	if not _reward_scroll_hint.visible:
		return
	if Input.is_action_just_pressed("deck_prev"):
		_reward_scroll.scroll_vertical = maxi(_reward_scroll.scroll_vertical - 48, 0)
	elif Input.is_action_just_pressed("deck_next"):
		_reward_scroll.scroll_vertical = mini(
			_reward_scroll.scroll_vertical + 48,
			int(_reward_scroll.get_v_scroll_bar().max_value - _reward_scroll.get_v_scroll_bar().page)
		)


func _update_reward_scroll_hint() -> void:
	await get_tree().process_frame
	if not is_instance_valid(_reward_scroll):
		return
	var scrollbar: VScrollBar = _reward_scroll.get_v_scroll_bar()
	_reward_scroll_hint.visible = _reward_scroll.visible and scrollbar.max_value > scrollbar.page + 1.0


func _replay_run() -> void:
	if ExploreRunScript.defeat_summary_pending:
		ExploreRunScript.defeat_summary_pending = false
	else:
		ExploreRunScript.start(BalanceScript.new())
	get_tree().change_scene_to_file(EXPLORE_SCENE_PATH)


func _return_to_menu() -> void:
	var destination: String = MAIN_MENU_SCENE_PATH
	if BookEntryScript.via_atrio:
		destination = BookEntryScript.return_to_atrio_scene_path()
	else:
		ExploreRunScript.active = false
		ExploreRunScript.defeat_summary_pending = false
	get_tree().change_scene_to_file(destination)
