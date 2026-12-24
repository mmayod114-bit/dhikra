class_name Moods
extends Node3D
## أجواء يبدّلها اللاعب: صفاء، غروب، مطر، عاصفة رملية، ضباب فجر، ليل.

const LIST := [["صباح صافٍ", 9.0, "clear"], ["غروب ذهبي", 18.1, "haze"], ["مطر", 14.0, "overcast"], ["عاصفة رملية", 13.0, "dust"], ["ضباب الفجر", 6.0, "fog"], ["ليل", 23.0, "clear"]]
var i := 0
var _rain: CPUParticles3D

func _ready() -> void:
	_rain = CPUParticles3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(0.012, 0.55, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.83, 0.95, 0.4)
	q.material = m
	_rain.mesh = q
	_rain.amount = 900
	_rain.lifetime = 0.8
	_rain.local_coords = false
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(18, 1, 18)
	_rain.direction = Vector3(0, -1, 0)
	_rain.spread = 2.0
	_rain.initial_velocity_min = 18.0
	_rain.initial_velocity_max = 22.0
	_rain.emitting = false
	add_child(_rain)

func next(dc: DayCycle) -> String:
	i = (i + 1) % LIST.size()
	dc.auto_weather = false
	dc.set_time(LIST[i][1])
	dc.set_weather(LIST[i][2], 2.0)
	_rain.emitting = i == 2
	return LIST[i][0]

func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		_rain.global_position = cam.global_position + Vector3(0, 11, 0)
