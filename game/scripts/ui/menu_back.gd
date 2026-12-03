extends Control

const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"

@onready var _back_button: Button = $Center/Content/Back


func _ready() -> void:
	_back_button.pressed.connect(_back_to_menu)
	_back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back_to_menu()


func _back_to_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
