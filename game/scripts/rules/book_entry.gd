extends RefCounted
class_name BookEntry

const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")

static var via_atrio: bool = false


static func enter_from_atrio() -> void:
	via_atrio = true
	prepare_new_run()


static func enter_from_menu() -> void:
	via_atrio = false


static func prepare_new_run() -> void:
	ExploreRunScript.active = false
	ExploreRunScript.defeat_summary_pending = false


static func return_to_atrio_scene_path() -> String:
	prepare_new_run()
	return "res://scenes/atrio/atrio.tscn"
