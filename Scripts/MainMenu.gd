extends Control

const MAIN_GAME_SCENE = "res://Scenes/MainGame.tscn"
const SETTINGS_SCENE = "res://Scenes/SettingsMenu.tscn"

func _on_start_game_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_GAME_SCENE)

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file(SETTINGS_SCENE)

func _on_quit_pressed() -> void:
	get_tree().quit()
