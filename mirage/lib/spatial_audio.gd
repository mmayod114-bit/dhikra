class_name SpatialAudio
extends Node

@export var listener: Camera3D
@export var obstruction_collision_mask: int = 1
@export var reverb_bus: String = "ReverbBus"
@export var max_active_sources: int = 8
@export var evaluation_interval: float = 0.2

var _registered_sources: Array[AudioStreamPlayer3D] = []
var _source_priorities: Dictionary = {}
var _source_states: Dictionary = {}

var _ray_params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
var _space_state: PhysicsDirectSpaceState3D

var _timer: float = 0.0
var _reverb_bus_index: int = -1
var _reverb_effect: AudioEffectReverb
var _current_profile_index: int = -1
var _target_room_size: float = 0.2
var _target_damping: float = 0.5
var _target_wet: float = 0.1

const PROFILES: Array[Dictionary] = [
	{ "room_size": 0.1, "damping": 0.9, "wet": 0.05 }, # خارجي
	{ "room_size": 0.5, "damping": 0.5, "wet": 0.25 }, # ساحة
	{ "room_size": 0.85, "damping": 0.2, "wet": 0.5 }   # داخل مبنى
]

const TARGET_CUTOFF_OBSTRUCTED: float = 1200.0
const TARGET_CUTOFF_CLEAR: float = 20500.0
const OBSTRUCTION_LERP_SPEED: float = 10.0
const REVERB_LERP_SPEED: float = 3.0

class SourceState:
	var original_volume: float = 0.0
	var current_cutoff: float = TARGET_CUTOFF_CLEAR
	var is_obstructed: bool = false
	
	func _init(vol: float) -> void:
		original_volume = vol
		current_cutoff = TARGET_CUTOFF_CLEAR

func _ready() -> void:
	_setup_reverb_bus()
	set_process(true)

func register(player: AudioStreamPlayer3D, priority: float = 1.0) -> void:
	if not is_instance_valid(player):
		return
	if not _registered_sources.has(player):
		_registered_sources.append(player)
		_source_priorities[player] = priority
		_source_states[player] = SourceState.new(player.volume_db)

func unregister(player: AudioStreamPlayer3D) -> void:
	if _registered_sources.has(player):
		_registered_sources.erase(player)
		_source_priorities.erase(player)
		_source_states.erase(player)

func _setup_reverb_bus() -> void:
	_reverb_bus_index = AudioServer.get_bus_index(reverb_bus)
	if _reverb_bus_index == -1:
		AudioServer.add_bus()
		_reverb_bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_reverb_bus_index, reverb_bus)
	
	for i in range(AudioServer.get_bus_effect_count(_reverb_bus_index)):
		var fx = AudioServer.get_bus_effect(_reverb_bus_index, i)
		if fx is AudioEffectReverb:
			_reverb_effect = fx
			break
			
	if not _reverb_effect:
		_reverb_effect = AudioEffectReverb.new()
		AudioServer.add_bus_effect(_reverb_bus_index, _reverb_effect)
	
	_reverb_effect.enabled = true
	_reverb_effect.room_size = PROFX(0, "room_size")
	_reverb_effect.damping = PROFX(0, "damping")
	_reverb_effect.wet = PROFX(0, "wet")

func PROFX(index: int, key: String) -> float:
	return PROFILES[index][key] as float

func _process(delta: float) -> void:
	if not is_instance_valid(listener):
		return
		
	var world3d := listener.get_world_3d()
	if world3d:
		_space_state = world3d.direct_space_state
		
	_timer += delta
	if _timer >= evaluation_interval:
		_timer = 0.0
		_evaluate_sources()
		_evaluate_environment()
		
	_update_audio_properties(delta)

func _evaluate_sources() -> void:
	if _registered_sources.is_empty():
		return
		
	var listener_pos := listener.global_position
	
	_registered_sources.sort_custom(func(a: AudioStreamPlayer3D, b: AudioStreamPlayer3D) -> bool:
		if not is_instance_valid(a) or not is_instance_valid(b):
			return false
		var dist_a = a.global_position.distance_squared_to(listener_pos)
		var dist_b = b.global_position.distance_squared_to(listener_pos)
		var prio_a = _source_priorities.get(a, 1.0)
		var prio_b = _source_priorities.get(b, 1.0)
		return (dist_a / prio_a) < (dist_b / prio_b)
	)
	
	var active_count = min(_registered_sources.size(), max_active_sources)
	for i in range(_registered_sources.size()):
		var player = _registered_sources[i]
		if not is_instance_valid(player):
			continue
			
		var state: SourceState = _source_states.get(player)
		if not state:
			continue
			
		if i < active_count and player.playing:
			_ray_params.from = player.global_position
			_ray_params.to = listener_pos
			_ray_params.collision_mask = obstruction_collision_mask
			_ray_params.exclude = [player.get_rid()]
			
			var result := _space_state.intersect_ray(_ray_params)
			state.is_obstructed = not result.is_empty()
		else:
			state.is_obstructed = false

func _evaluate_environment() -> void:
	if not _space_state:
		return
		
	var pos := listener.global_position
	var ray_length := 6.0
	var directions: Array[Vector3] = [
		Vector3.FORWARD, Vector3.BACK,
		Vector3.LEFT, Vector3.RIGHT,
		Vector3.UP, Vector3.DOWN
	]
	
	var hit_count := 0
	_ray_params.collision_mask = obstruction_collision_mask
	_ray_params.exclude = []
	
	for dir in directions:
		_ray_params.from = pos
		_ray_params.to = pos + (dir * ray_length)
		var res := _space_state.intersect_ray(_ray_params)
		if not res.is_empty():
			hit_count += 1
			
	if hit_count >= 5:
		_set_reverb_profile(2) # داخل مبنى
	elif hit_count >= 2:
		_set_reverb_profile(1) # ساحة
	else:
		_set_reverb_profile(0) # خارجي

func _set_reverb_profile(index: int) -> void:
	if _current_profile_index == index:
		return
	_current_profile_index = index
	var p = PROFILES[index]
	_target_room_size = p["room_size"] as float
	_target_damping = p["damping"] as float
	_target_wet = p["wet"] as float

func _update_audio_properties(delta: float) -> void:
	if _reverb_effect:
		_reverb_effect.room_size = lerp(_reverb_effect.room_size, _target_room_size, delta * REVERB_LERP_SPEED)
		_reverb_effect.damping = lerp(_reverb_effect.damping, _target_damping, delta * REVERB_LERP_SPEED)
		_reverb_effect.wet = lerp(_reverb_effect.wet, _target_wet, delta * REVERB_LERP_SPEED)
		
	for player in _registered_sources:
		if not is_instance_valid(player):
			continue
		var state: SourceState = _source_states.get(player)
		if not state:
			continue
			
		var target_cutoff = TARGET_CUTOFF_OBSTRUCTED if state.is_obstructed else TARGET_CUTOFF_CLEAR
		var target_vol = (state.original_volume - 6.0) if state.is_obstructed else state.original_volume
		
		state.current_cutoff = lerp(state.current_cutoff, target_cutoff, delta * OBSTRUCTION_LERP_SPEED)
		player.attenuation_filter_cutoff_hz = state.current_cutoff
		player.volume_db = lerp(player.volume_db, target_vol, delta * OBSTRUCTION_LERP_SPEED)
