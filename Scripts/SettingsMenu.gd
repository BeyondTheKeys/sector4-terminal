extends Control

const MAIN_MENU_SCENE = "res://Scenes/MainMenu.tscn"

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider

@onready var window_mode_button: OptionButton = %WindowModeButton
@onready var vsync_button: OptionButton = %VSyncButton
@onready var msaa_button: OptionButton = %MSAAButton

@onready var screenshake_slider: HSlider = %ScreenshakeSlider
@onready var back_button: Button = %Back

static var screenshake_intensity: float = 1.0

func _ready() -> void:
	_populate_dropdowns()
	_connect_signals()
	_load_current_settings_to_ui()

func _populate_dropdowns() -> void:
	if window_mode_button:
		window_mode_button.clear()
		window_mode_button.add_item("Fullscreen", 0)
		window_mode_button.add_item("Windowed", 1)
		window_mode_button.add_item("Exclusive Fullscreen", 2)

	if vsync_button:
		vsync_button.clear()
		vsync_button.add_item("Disabled", DisplayServer.VSYNC_DISABLED)
		vsync_button.add_item("Enabled", DisplayServer.VSYNC_ENABLED)
		vsync_button.add_item("Adaptive", DisplayServer.VSYNC_ADAPTIVE)

	if msaa_button:
		msaa_button.clear()
		msaa_button.add_item("Disabled (Off)", Viewport.MSAA_DISABLED)
		msaa_button.add_item("2x MSAA", Viewport.MSAA_2X)
		msaa_button.add_item("4x MSAA", Viewport.MSAA_4X)
		msaa_button.add_item("8x MSAA", Viewport.MSAA_8X)

func _connect_signals() -> void:
	if master_slider: master_slider.value_changed.connect(_on_audio_slider_changed.bind("Master"))
	if music_slider: music_slider.value_changed.connect(_on_audio_slider_changed.bind("Music"))
	if sfx_slider: sfx_slider.value_changed.connect(_on_audio_slider_changed.bind("SFX"))

	if window_mode_button: window_mode_button.item_selected.connect(_on_window_mode_selected)
	if vsync_button: vsync_button.item_selected.connect(_on_vsync_selected)
	if msaa_button: msaa_button.item_selected.connect(_on_msaa_selected)

	if screenshake_slider: screenshake_slider.value_changed.connect(func(val: float): screenshake_intensity = val)

	if back_button: back_button.pressed.connect(_on_back_pressed)

func _load_current_settings_to_ui() -> void:
	if window_mode_button:
		match DisplayServer.window_get_mode():
			DisplayServer.WINDOW_MODE_FULLSCREEN: window_mode_button.select(0)
			DisplayServer.WINDOW_MODE_WINDOWED: window_mode_button.select(1)
			DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN: window_mode_button.select(2)
			_: window_mode_button.select(1)

	if vsync_button:
		var current_vsync = DisplayServer.window_get_vsync_mode()
		vsync_button.select(vsync_button.get_item_index(current_vsync))

	if msaa_button:
		var current_msaa = get_viewport().msaa_3d
		msaa_button.select(msaa_button.get_item_index(current_msaa))

func _on_audio_slider_changed(value: float, bus_name: String) -> void:
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index != -1:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
		AudioServer.set_bus_mute(bus_index, value <= 0.0001)

func _on_window_mode_selected(index: int) -> void:
	match index:
		0: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		1: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		2: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)

func _on_vsync_selected(index: int) -> void:
	var mode = vsync_button.get_item_id(index) as DisplayServer.VSyncMode
	DisplayServer.window_set_vsync_mode(mode)

func _on_msaa_selected(index: int) -> void:
	var mode = msaa_button.get_item_id(index) as Viewport.MSAA
	get_viewport().msaa_3d = mode

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
