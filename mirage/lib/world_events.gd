class_name WorldEvents
extends Node

signal event_started(id: String)
signal event_finished(id: String)
signal message(text: String)

@export var environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var target_light: Light3D
@export var target_machine: Node3D
@export var dust_particles: GPUParticles3D

var _timer: Timer
var _active_event: String = ""
var _active_tween: Tween = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

const EVENT_SANDSTORM: String = "sandstorm"
const EVENT_MACHINE_FAULT: String = "machine_fault"
const EVENT_PATROL: String = "patrol"
const EVENT_ELECTRIC_PULSE: String = "electric_pulse"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	_rng.randomize()
	
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)
	
	_schedule_next_event()

func _schedule_next_event() -> void:
	if not is_inside_tree():
		return
	var wait_time: float = _rng.randf_range(90.0, 240.0)
	_timer.start(wait_time)

func _on_timer_timeout() -> void:
	if _active_event != "":
		_schedule_next_event()
		return
	
	var events: Array[String] = [EVENT_SANDSTORM, EVENT_MACHINE_FAULT, EVENT_PATROL, EVENT_ELECTRIC_PULSE]
	var chosen: String = events[_rng.randi_range(0, events.size() - 1)]
	_trigger_event(chosen)

func _trigger_event(id: String) -> void:
	_active_event = id
	emit_signal("event_started", id)
	
	match id:
		EVENT_SANDSTORM:
			_run_sandstorm()
		EVENT_MACHINE_FAULT:
			_run_machine_fault()
		EVENT_PATROL:
			_run_patrol()
		EVENT_ELECTRIC_PULSE:
			_run_electric_pulse()

func finish_current_event() -> void:
	if _active_event == "":
		return
	var old_id: String = _active_event
	_active_event = ""
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
		_active_tween = null
	emit_signal("event_finished", old_id)
	_schedule_next_event()

func _run_sandstorm() -> void:
	emit_signal("message", "تحذير: عاصفة رملية تقترب من المنطقة")
	
	if is_instance_valid(environment) and environment.environment:
		var env: Environment = environment.environment
		if _active_tween and _active_tween.is_valid():
			_active_tween.kill()
		
		_active_tween = create_tween()
		_active_tween.set_parallel(true)
		_active_tween.tween_property(env, "fog_density", 0.025, 15.0)
		_active_tween.tween_property(env, "fog_light_color", Color(0.85, 0.65, 0.45), 15.0)
		if is_instance_valid(sun):
			_active_tween.tween_property(sun, "light_energy", 0.2, 15.0)
		
		_active_tween.chain().tween_interval(30.0)
		
		var restore_tween: Tween = create_tween()
		restore_tween.set_parallel(true)
		restore_tween.tween_property(env, "fog_density", 0.0025, 15.0)
		restore_tween.tween_property(env, "fog_light_color", Color(0.82, 0.78, 0.7), 15.0)
		if is_instance_valid(sun):
			restore_tween.tween_property(sun, "light_energy", 1.0, 15.0)
		restore_tween.finished.connect(func() -> void: finish_current_event())
	else:
		get_tree().create_timer(45.0).timeout.connect(func() -> void: finish_current_event())

func _run_machine_fault() -> void:
	emit_signal("message", "تنبيه: رصد عطل مفاجئ في إحدى الآلات المحيطة")
	if is_instance_valid(dust_particles):
		dust_particles.emitting = true
	
	get_tree().create_timer(50.0).timeout.connect(func() -> void:
		if is_instance_valid(dust_particles):
			dust_particles.emitting = false
		finish_current_event()
	)

func repair() -> void:
	if _active_event != EVENT_MACHINE_FAULT:
		return
	
	if is_instance_valid(dust_particles):
		dust_particles.emitting = false
	
	Interact.scrap += 5
	emit_signal("message", "تم إصلاح العطل بنجاح واستخراج خردة معدنية")
	finish_current_event()

func _run_patrol() -> void:
	emit_signal("message", "تنبيه أمني: رصد دورية تفتيش آلية تمسح القطاع")
	get_tree().create_timer(40.0).timeout.connect(func() -> void:
		finish_current_event()
	)

func _run_electric_pulse() -> void:
	emit_signal("message", "تنبيه: اضطراب في شبكة الطاقة وتذبذب بالتيار")
	if is_instance_valid(target_light):
		if _active_tween and _active_tween.is_valid():
			_active_tween.kill()
		
		_active_tween = create_tween()
		for i in range(6):
			var target_energy: float = 0.0 if i % 2 == 0 else 2.0
			_active_tween.tween_property(target_light, "light_energy", target_energy, 0.4)
		
		_active_tween.tween_property(target_light, "light_energy", 1.0, 0.5)
		_active_tween.finished.connect(func() -> void: finish_current_event())
	else:
		get_tree().create_timer(20.0).timeout.connect(func() -> void: finish_current_event())
