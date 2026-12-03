extends Control

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const EXPLORE_SCENE: String = "res://scenes/explore/explore.tscn"
const DECK_MENU_SCENE: String = "res://scenes/menu/deck_menu.tscn"
const COMBO_BOOK_SCENE: String = "res://scenes/menu/combo_book.tscn"

@onready var _battle_button: Button = $Center/Content/Battle
@onready var _explore_button: Button = $Center/Content/Explore
@onready var _deck_button: Button = $Center/Content/Deck
@onready var _combo_book_button: Button = $Center/Content/ComboBook


func _ready() -> void:
	_battle_button.pressed.connect(_open_scene.bind(BATTLE_SCENE))
	_explore_button.pressed.connect(_open_scene.bind(EXPLORE_SCENE))
	_deck_button.pressed.connect(_open_scene.bind(DECK_MENU_SCENE))
	_combo_book_button.pressed.connect(_open_scene.bind(COMBO_BOOK_SCENE))
	_battle_button.grab_focus()


func _open_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)
