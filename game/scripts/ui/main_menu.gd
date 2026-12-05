extends Control

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const EXPLORE_SCENE: String = "res://scenes/explore/explore.tscn"
const DIALOGUE_SCENE: String = "res://scenes/story/dialogue.tscn"
const DECK_MENU_SCENE: String = "res://scenes/menu/deck_menu.tscn"
const COMBO_BOOK_SCENE: String = "res://scenes/menu/combo_book.tscn"
const BalanceScript = preload("res://scripts/rules/balance.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
const DeckBuilderScript = preload("res://scripts/rules/deck_builder.gd")
const DeckMenuScript = preload("res://scripts/ui/deck_menu.gd")
const BookEntryScript = preload("res://scripts/rules/book_entry.gd")
const RunSaveScript = preload("res://scripts/rules/run_save.gd")
const ATRIO_SCENE: String = "res://scenes/atrio/atrio.tscn"

static var last_focus: StringName = &""

@onready var _battle_button: Button = $Center/Content/Battle
@onready var _explore_button: Button = $Center/Content/Explore
@onready var _deck_button: Button = $Center/Content/Deck
@onready var _combo_book_button: Button = $Center/Content/ComboBook
@onready var _atrio_button: Button = $Center/Content/Atrio
@onready var _continue_button: Button = $Center/Content/Continue


static func focus_target(last_focus_name: StringName, available_names: Array[StringName]) -> StringName:
	return last_focus_name if available_names.has(last_focus_name) else &"Battle"


static func available_focus_names(has_continue: bool = false) -> Array[StringName]:
	var names: Array[StringName] = [&"Battle", &"Explore", &"Deck", &"ComboBook", &"Atrio"]
	if has_continue:
		names.insert(1, &"Continue")
	return names


func _ready() -> void:
	_battle_button.pressed.connect(_start_battle)
	_explore_button.pressed.connect(_start_chapter)
	_continue_button.visible = RunSaveScript.validate(ProfileScript.shared().book_run)
	_continue_button.pressed.connect(_continue_chapter)
	if ProfileScript.shared().chapter1_done:
		_explore_button.text = "Cap" + String.chr(237) + "tulo 1 conclu" + String.chr(237) + "do (jogar novamente)"
	else:
		_explore_button.text = "Cap" + String.chr(237) + "tulo 1"
	_deck_button.pressed.connect(_open_deck_menu)
	_combo_book_button.pressed.connect(_open_scene.bind(COMBO_BOOK_SCENE))
	_atrio_button.pressed.connect(_open_atrio)
	var available_names: Array[StringName] = available_focus_names(_continue_button.visible)
	var target_name: StringName = focus_target(last_focus, available_names)
	(get_node("Center/Content/%s" % String(target_name)) as Button).grab_focus()


func _open_scene(path: String) -> void:
	last_focus = &"ComboBook"
	get_tree().change_scene_to_file(path)


func _start_chapter() -> void:
	if RunSaveScript.validate(ProfileScript.shared().book_run):
		var confirmation: ConfirmationDialog = ConfirmationDialog.new()
		confirmation.dialog_text = "Começar do zero apaga só a tentativa salva do livro. Perfil, coleção e conquistas permanentes ficam."
		confirmation.confirmed.connect(_confirm_start_over)
		add_child(confirmation)
		confirmation.popup_centered()
		return
	_begin_new_chapter()


func _confirm_start_over() -> void:
	var profile: Profile = ProfileScript.shared()
	profile.book_run.clear()
	if profile.save() != OK:
		return
	_begin_new_chapter()


func _begin_new_chapter() -> void:
	last_focus = &"Explore"
	BookEntryScript.enter_from_menu()
	var dialogue_script: Script = load("res://scripts/story/dialogue.gd")
	dialogue_script.call("configure", ["opening", "domovoi_intro"], EXPLORE_SCENE, false)
	get_tree().change_scene_to_file(DIALOGUE_SCENE)


func _continue_chapter() -> void:
	var balance: Balance = BalanceScript.new()
	if ExploreRunScript.restore_book_run(balance):
		BookEntryScript.via_atrio = false
		last_focus = &"Continue"
		get_tree().change_scene_to_file("res://scenes/explore/explore.tscn")


func _open_atrio() -> void:
	last_focus = &"Atrio"
	BookEntryScript.enter_from_menu()
	get_tree().change_scene_to_file(ATRIO_SCENE)


func _start_battle() -> void:
	last_focus = &"Battle"
	var profile: Profile = ProfileScript.shared()
	var balance: Balance = BalanceScript.new()
	var builder: DeckBuilder = DeckBuilderScript.new(
		profile.collection, profile.deck, int(balance.get_value("cards.zero_cost")),
		int(balance.get_value("player.card_points_start")),
		float(balance.get_value("deck.min_points_ratio")),
		profile.card_point_upgrades * int(balance.get_value("player.card_points_per_level"))
	) as DeckBuilder
	if not builder.can_battle():
		DeckMenuScript.return_scene_path = "res://scenes/menu/main_menu.tscn"
		get_tree().change_scene_to_file(DECK_MENU_SCENE)
		return
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _open_deck_menu() -> void:
	last_focus = &"Deck"
	DeckMenuScript.return_scene_path = "res://scenes/menu/main_menu.tscn"
	get_tree().change_scene_to_file(DECK_MENU_SCENE)
