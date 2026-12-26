class_name AutoScale
extends Node
## تخفيف الثقل تلقائيًا: يخفض دقة المشهد ثلاثي الأبعاد قليلًا عند البطء ويرفعها عند السلاسة.
## الأزرار والنصوص تبقى بدقتها الكاملة.

var _t := 0.0

func _process(dt: float) -> void:
	_t += dt
	if _t < 2.0:
		return
	_t = 0.0
	var v := get_viewport()
	var fps := Engine.get_frames_per_second()
	if fps < 32.0:
		v.scaling_3d_scale = maxf(0.6, v.scaling_3d_scale - 0.08)
	elif fps > 52.0:
		v.scaling_3d_scale = minf(1.0, v.scaling_3d_scale + 0.05)
