extends CanvasLayer

const MAIN_MENU_SCENE = "res://Scenes/MainMenu.tscn"

@onready var resume_button: Button = %Resume
@onready var main_menu_button: Button = %MainMenu

func _ready() -> void:
	hide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):  
		if get_tree().paused:
			resume_game()
		else:
			pause_game()
		get_viewport().set_input_as_handled()

func pause_game() -> void:
	show()
	get_tree().paused = true
	resume_button.grab_focus()

func resume_game() -> void:
	hide()
	get_tree().paused = false

func _on_resume_pressed() -> void:
	resume_game()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	
