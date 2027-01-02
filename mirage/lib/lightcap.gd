extends Node
class_name LightCap
# كل مصباح يثقل الهاتف ويُفرط في الإنارة: تعمل أقرب خمسة فقط.

const MAX_ON := 4
var root3d: Node
var _t := 0.0
var _scan := 0.0
var _all: Array = []

func _process(dt: float) -> void:
	_t -= dt
	_scan -= dt
	if _t > 0.0:
		return
	_t = 0.5
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _scan <= 0.0:
		_scan = 6.0
		_all = root3d.find_children("*", "OmniLight3D", true, false)
		if City.node != null:
			_all.append_array(City.node.find_children("*", "OmniLight3D", true, false))
	var p := cam.global_position
	var live := _all.filter(func(l): return is_instance_valid(l))
	live.sort_custom(func(a, b): return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	for i in live.size():
		(live[i] as OmniLight3D).visible = i < MAX_ON and live[i].global_position.distance_to(p) < 45.0
