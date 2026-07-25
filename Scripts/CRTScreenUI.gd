extends Control

@onready var clock_label: Label = $ClockLabel
@onready var power_button: Button = $PowerButton
@onready var terminal_text: Label = $TerminalText
@onready var teletype_label: RichTextLabel = $TeletypeLabel

@onready var comms_switch: CheckButton = $SystemSwitches/CommsSwitch
@onready var telemetry_switch: CheckButton = $SystemSwitches/TelemetrySwitch
@onready var grid_switch: CheckButton = $SystemSwitches/GridSwitch

@onready var choice_container: Control = $ChoiceContainer
@onready var choice_button_a: Button = $ChoiceContainer/ChoiceButtonA
@onready var choice_button_b: Button = $ChoiceContainer/ChoiceButtonB

@onready var emergency_button: Button = $EmergencyButton
@onready var teletype_sfx: AudioStreamPlayer = $TeletypeSFX

var flash_tween: Tween

var time_left: float = 300.0 
var game_started: bool = false
var is_booting: bool = false
var boot_timer: float = 0.0

var is_estimating: bool = false
var estimate_timer: float = 0.0

var active_messages: Array[String] = []
const MAX_LINES: int = 8 

var event_queue: Array[Dictionary] = []
var is_processing_queue: bool = false

var scheduled_messages = {
	300.0: "PRIORITY ALERT: Unidentified hypersonic launch detected. Trajectory confirmed inbound.",
	240.0: "WARN: Telemetry sync degrading across northern tracking arrays.",
	180.0: "STAT: Secondary relay stations reporting severe packet loss and carrier drops.",
	120.0: "CRITICAL: Direct link to Strategic Command bunker unstable.",
	60.0: "ERR: Core routing tables corrupted. Manual override required."
}

var moral_dilemmas = {
	210.0: {
		"prompt": "DIRCK-1: NORAD requests pre-emptive retaliation clearance over civilian sectors.",
		"a": "AUTHORIZE STRIKE",
		"b": "DENY (PROTECT CIVILIANS)"
	},
	150.0: {
		"prompt": "AUTH-7: Allied command requests automated payload rerouting through your terminal.",
		"a": "ACCEPT ROUTING",
		"b": "BLOCK ROUTING"
	},
	90.0: {
		"prompt": "OVERRIDE: Terminal failsafe protocol requires manual biometric lock confirmation.",
		"a": "LOCK TERMINAL",
		"b": "PURGE CIPHER"
	}
}

var emergency_tasks = [
	"DECRYPT INCOMING BURST", 
	"VENT COOLANT PRESSURE", 
	"FLUSH ROUTING CACHE", 
	"REBOOT TARGETING MATRIX",
	"PURGE BUFFER OVERFLOW"
]
var emergency_active: bool = false
var emergency_timer: float = 0.0
var emergency_task_timer: float = 0.0
var next_emergency_interval: float = 25.0

var triggered_milestones: Array[float] = []
var triggered_dilemmas: Array[float] = []
var active_dilemma_key: float = -1.0

var failure_timer: float = 0.0
var failure_interval: float = 20.0 

func _ready() -> void:
	clock_label.text = "T-MINUS --:--"
	
	if teletype_label:
		teletype_label.text = "[color=#33e54c]SYS_OFFLINE // INSERT CLEARANCE AND ACTIVATE MAIN BUS.[/color]"
		
	if terminal_text:
		terminal_text.text = "DEFENSE STRATEGIC NETWORK v4.2\n> TERMINAL ID: SECTOR-4 RELAY"
	
	set_switches_enabled(false)
	if choice_container: choice_container.hide()
	if emergency_button: emergency_button.hide()

func _process(delta: float) -> void:
	if is_booting:
		boot_timer += delta
		if boot_timer >= 2.5:
			is_booting = false
			start_estimation()
		return
		
	if is_estimating:
		estimate_timer += delta
		if estimate_timer >= 3.5:
			is_estimating = false
			start_real_game()
		return

	if game_started and time_left > 0:
		var time_multiplier: float = 1.0
		if comms_switch and not comms_switch.button_pressed: time_multiplier += 0.5
		if telemetry_switch and not telemetry_switch.button_pressed: time_multiplier += 0.5
		if grid_switch and not grid_switch.button_pressed: time_multiplier += 0.5
		
		var previous_time = time_left
		time_left -= (delta * time_multiplier)
		
		check_scheduled_messages(previous_time, time_left)
		check_scheduled_dilemmas(previous_time, time_left)
		
		failure_timer += delta
		if failure_timer >= failure_interval:
			failure_timer = 0.0
			failure_interval = randf_range(15.0, 25.0)
			trigger_random_failure()
			
		if not emergency_active:
			emergency_task_timer += delta
			if emergency_task_timer >= next_emergency_interval:
				emergency_task_timer = 0.0
				next_emergency_interval = randf_range(20.0, 40.0)
				trigger_emergency()
		else:
			emergency_timer -= delta
			emergency_button.text = "%s [%.1f]" % [emergency_button.get_meta("task_name"), emergency_timer]
			if emergency_timer <= 0:
				fail_emergency()
		
		if time_left <= 0:
			time_left = 0
			trigger_game_over()
			
		update_clock_display()

func update_clock_display() -> void:
	var minutes: int = int(time_left) / 60
	var seconds: int = int(time_left) % 60
	clock_label.text = "T-MINUS %02d:%02d" % [minutes, seconds]

func push_to_queue(event_data: Dictionary) -> void:
	event_queue.append(event_data)
	if not is_processing_queue:
		process_event_queue()

func process_event_queue() -> void:
	is_processing_queue = true
	
	while event_queue.size() > 0:
		var current = event_queue.pop_front()
		
		if current.has("message"):
			add_teletype_line(current["message"], true)
			
		if current.has("dilemma_time"):
			show_dilemma_ui(current["dilemma_time"])
			
		if current.has("emergency_task"):
			show_emergency_ui(current["emergency_task"])
			
		if current.has("failure_switch"):
			execute_failure(current["failure_switch"])
			
		await get_tree().create_timer(randf_range(1.0, 1.5)).timeout
		
	is_processing_queue = false

func check_scheduled_messages(old_time: float, new_time: float) -> void:
	for trigger_time in scheduled_messages.keys():
		if old_time >= trigger_time and new_time < trigger_time and not trigger_time in triggered_milestones:
			triggered_milestones.append(trigger_time)
			push_to_queue({"message": scheduled_messages[trigger_time]})

func check_scheduled_dilemmas(old_time: float, new_time: float) -> void:
	for d_time in moral_dilemmas.keys():
		if old_time >= d_time and new_time < d_time and not d_time in triggered_dilemmas:
			triggered_dilemmas.append(d_time)
			push_to_queue({
				"message": moral_dilemmas[d_time]["prompt"], 
				"dilemma_time": d_time
			})

func show_dilemma_ui(d_time: float) -> void:
	active_dilemma_key = d_time
	var data = moral_dilemmas[d_time]
	choice_button_a.text = data["a"]
	choice_button_b.text = data["b"]
	if choice_container: choice_container.show()

func trigger_emergency() -> void:
	var task = emergency_tasks.pick_random()
	push_to_queue({
		"message": "CRISIS: " + task + " REQUIRED IMMEDIATELY.",
		"emergency_task": task
	})

func show_emergency_ui(task: String) -> void:
	emergency_active = true
	emergency_timer = 5.0
	if emergency_button:
		emergency_button.set_meta("task_name", task)
		emergency_button.text = task + " [5.0]"
		emergency_button.show()

func fail_emergency() -> void:
	emergency_active = false
	if emergency_button: emergency_button.hide()
	time_left -= 15.0 
	add_teletype_line("CRISIS FAILED: 15 SECOND TIME PENALTY APPLIED.", true)

func _on_emergency_button_pressed() -> void:
	if not emergency_active: return
	emergency_active = false
	if emergency_button: emergency_button.hide()
	add_teletype_line("USER: Override successful. Crisis averted.", false)

func trigger_random_failure() -> void:
	var switches = [
		{"node": comms_switch, "name": "COMMS ARRAY"},
		{"node": telemetry_switch, "name": "TELEMETRY LINK"},
		{"node": grid_switch, "name": "GRID BRAVO"}
	]
	switches.shuffle()
	for s in switches:
		var sw: CheckButton = s["node"]
		if sw and sw.button_pressed:
			push_to_queue({"failure_switch": s})
			break

func execute_failure(s: Dictionary) -> void:
	var sw: CheckButton = s["node"]
	if sw and sw.button_pressed:
		sw.button_pressed = false
		add_teletype_line("FAULT: " + s["name"] + " connection severed. TRACKING LOST. REVISING ETA TO WORST-CASE SCENARIO.", true)

func render_teletype_text(flash_active: bool) -> void:
	if not teletype_label: return
	
	var final_text = ""
	for i in range(active_messages.size()):
		var line = active_messages[i]
		if i == active_messages.size() - 1 and flash_active:
			final_text += "[color=#ff3333]" + line + "[/color]\n"
		else:
			final_text += "[color=#33e54c]" + line + "[/color]\n"
			
	teletype_label.text = final_text

func add_teletype_line(message: String, is_incoming: bool = true) -> void:
	active_messages.append("> " + message)
	if active_messages.size() > MAX_LINES:
		active_messages.pop_front()
		
	if teletype_label:
		render_teletype_text(false)
		
		if (game_started or is_estimating) and is_incoming:
			if flash_tween and flash_tween.is_valid():
				flash_tween.kill()
				
			flash_tween = create_tween()
			flash_tween.set_loops(6)
			
			flash_tween.tween_callback(func(): render_teletype_text(true))
			flash_tween.tween_interval(0.15)
			flash_tween.tween_callback(func(): render_teletype_text(false))
			flash_tween.tween_interval(0.15)
			
			if teletype_sfx and teletype_sfx.stream:
				teletype_sfx.play()

func set_switches_enabled(state: bool) -> void:
	if comms_switch: comms_switch.disabled = not state
	if telemetry_switch: telemetry_switch.disabled = not state
	if grid_switch: grid_switch.disabled = not state

func _on_power_button_pressed() -> void:
	if game_started or is_booting or is_estimating:
		return
		
	if power_button: power_button.hide()
		
	terminal_text.text = "DEFENSE STRATEGIC NETWORK v4.2\n> INITIALIZING BIOS v4.02... CHECKING PARITY..."
	if teletype_label:
		teletype_label.text = "[color=#33e54c]> ESTABLISHING SECURE ROUTE... OK.[/color]"
		
	is_booting = true
	boot_timer = 0.0

func start_estimation() -> void:
	is_estimating = true
	estimate_timer = 0.0
	
	terminal_text.text = "DEFENSE STRATEGIC NETWORK v4.2\n> SYSTEM ARMED. LINK ESTABLISHED."
	clock_label.text = "CALCULATING ETA..."
	
	active_messages.clear()
	add_teletype_line("WARNING: HIGH-VELOCITY ANOMALIES DETECTED IN SECTOR 4.")
	await get_tree().create_timer(1.2).timeout
	add_teletype_line("RUNNING TRAJECTORY MATRIX... ESTIMATING TIME TO IMPACT.")

func start_real_game() -> void:
	if comms_switch: comms_switch.button_pressed = true
	if telemetry_switch: telemetry_switch.button_pressed = true
	if grid_switch: grid_switch.button_pressed = true
	
	game_started = true
	set_switches_enabled(true)
	
	update_clock_display()
	
	add_teletype_line("IMPACT ETA: 5 MINUTES.")
	triggered_milestones.append(300.0)
	
	push_to_queue({"message": scheduled_messages[300.0]})

func _on_choice_a_pressed() -> void:
	add_teletype_line("USER CHOSEN PROTOCOL: " + choice_button_a.text, false)
	if choice_container: choice_container.hide()
	active_dilemma_key = -1.0

func _on_choice_b_pressed() -> void:
	add_teletype_line("USER CHOSEN PROTOCOL: " + choice_button_b.text, false)
	if choice_container: choice_container.hide()
	active_dilemma_key = -1.0

func _on_system_switch_toggled(button_pressed: bool, switch_name: String) -> void:
	if not game_started: return
	if button_pressed:
		add_teletype_line("USER OVERRIDE: " + switch_name + " re-engaged.", false)
		add_teletype_line("SYSTEM: Sensor link stabilized.", false)
	else:
		add_teletype_line("USER WARNING: " + switch_name + " manually decoupled. ETA confidence dropping.", false)

func _on_comms_switch_toggled(toggled_on: bool) -> void: _on_system_switch_toggled(toggled_on, "COMMS ARRAY")
func _on_telemetry_switch_toggled(toggled_on: bool) -> void: _on_system_switch_toggled(toggled_on, "TELEMETRY LINK")
func _on_grid_switch_toggled(toggled_on: bool) -> void: _on_system_switch_toggled(toggled_on, "GRID BRAVO")

func trigger_game_over() -> void:
	game_started = false
	is_booting = false
	is_estimating = false
	emergency_active = false
	
	event_queue.clear()
	
	if power_button: power_button.hide()
	set_switches_enabled(false)
	if choice_container: choice_container.hide()
	if emergency_button: emergency_button.hide()
	
	terminal_text.text = "DEFENSE STRATEGIC NETWORK v4.2\n> SYSTEM LINK SEVERED // HORIZON CONTACT."
	if teletype_label:
		teletype_label.text = "[color=#ff3333]> RADAR CARRIER LOST.\n> ALL STATIONS WENT DARK.\n> ...[/color]"
	
