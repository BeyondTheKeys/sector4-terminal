extends CanvasLayer

@onready var color_rect: ColorRect = $ColorRect


var can_dismiss: bool = false
var sequence_started: bool = false
var audio_player: AudioStreamPlayer

func _ready() -> void:
	color_rect.modulate.a = 1.0
	
	play_intro_sequence()

func play_intro_sequence() -> void:
	sequence_started = true
	dismiss_intro()

func dismiss_intro() -> void:
	var main_game = get_parent()
	if main_game.has_method("start_gameplay"):
		main_game.start_gameplay()
	
	var tween = create_tween()
	tween.tween_property(color_rect, "modulate:a", 0.0, 2.0)
	tween.tween_callback(queue_free)
