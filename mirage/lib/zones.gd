class_name Zones
extends Node
## لكل منطقة ضبابها، ويتبدّل بنعومة مع تنقّل الكاميرا.

var dc: DayCycle
var centre := Vector2.ZERO

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or dc == null:
		return
	var p := Vector2(cam.global_position.x, cam.global_position.z) - centre
	var to := Color(0.75, 0.66, 0.52, 0.0004) # غبار الصحراء
	to = to.lerp(Color(0.72, 0.8, 0.86, 0.0016), smoothstep(320.0, 160.0, p.distance_to(Highlands.AT)))
	to = to.lerp(Color(0.68, 0.76, 0.8, 0.0042), smoothstep(260.0, 110.0, p.distance_to(Karst.AT)))
	dc.zone = dc.zone.lerp(to, minf(dt * 0.8, 1.0))
