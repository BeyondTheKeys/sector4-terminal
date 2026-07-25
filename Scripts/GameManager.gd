extends Node3D

@onready var camera: Camera3D = $Camera3D
@onready var screen: Area3D = $Room/DeskSlantedConsole/ConsoleScreen
@onready var screen_mesh: CSGBox3D = $Room/DeskSlantedConsole/ConsoleScreen/ScreenMesh
@onready var sub_viewport: SubViewport = $SubViewport

@onready var crt_ui: Control = $SubViewport/CRTScreenUI

var default_camera_transform: Transform3D
var is_zoomed_in: bool = false
var is_intro_active: bool = true

func _ready() -> void:
	default_camera_transform = camera.global_transform
	var viewport_tex = sub_viewport.get_texture()
	var mat = screen_mesh.material as StandardMaterial3D
	if mat:
		mat.albedo_texture = viewport_tex
		mat.emission_enabled = true
		mat.emission_texture = viewport_tex
		mat.uv1_scale = Vector3(-1, 1, 1)
		mat.uv1_offset = Vector3(1, 0, 0)

func _input(event: InputEvent) -> void:

	if is_zoomed_in and (event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed)):
		zoom_out()
		get_viewport().set_input_as_handled()


func _on_screen_clicked(_cam: Node, event: InputEvent, pos: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if is_intro_active:
		return
		
	_pass_mouse_to_viewport(event, pos)
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not is_zoomed_in:
			zoom_to_screen()

func _pass_mouse_to_viewport(event: InputEvent, hit_position: Vector3) -> void:
	var mesh_size = screen_mesh.size
	var local_pos = screen_mesh.to_local(hit_position)
	var uv_x = (local_pos.x / mesh_size.x) + 0.5
	var uv_y = 1.0 - ((local_pos.y / mesh_size.y) + 0.5)
	
	var viewport_pos = Vector2(uv_x * sub_viewport.size.x, uv_y * sub_viewport.size.y)
	var viewport_event = event.duplicate()

	if viewport_event is InputEventMouse:
		viewport_event.position = viewport_pos
		sub_viewport.push_input(viewport_event)

func zoom_to_screen() -> void:
	is_zoomed_in = true
	var target_transform = screen.global_transform
	target_transform.origin += screen.global_transform.basis.z * 0.8
	
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "global_transform", target_transform, 0.8)

func zoom_out() -> void:
	is_zoomed_in = false
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "global_transform", default_camera_transform, 0.8)
	

func start_gameplay() -> void:
	is_intro_active = false
	if crt_ui and crt_ui.has_method("start_game"):
		crt_ui.start_game()

func end_game() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainGame.tscn")
