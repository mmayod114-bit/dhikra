extends RefCounted
class_name Perf
# تحسين الأداء بلا تغيير الشكل القريب: مدى رؤية حسب حجم المجسم (الصغير يختفي مبكرًا بتلاشٍ ناعم)،
# وإيقاف ظلال الصغير، وسقف لإضاءات Omni النشطة. يُستدعى مرة بعد بناء العالم.

static func apply(root: Node) -> Dictionary:
	var st := {"meshes": 0, "ranged": 0, "noshadow": 0, "lights": 0}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		st["meshes"] += 1
		if g.visibility_range_end > 0.0:
			continue
		var sz := 0.0
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			sz = (g as MeshInstance3D).mesh.get_aabb().size.length() * maxf(g.global_transform.basis.get_scale().x, 0.01)
		elif g is MultiMeshInstance3D:
			continue
		var r := 0.0
		if sz < 0.8:
			r = 55.0
		elif sz < 3.0:
			r = 110.0
		elif sz < 9.0:
			r = 220.0
		if r > 0.0:
			g.visibility_range_end = r
			g.visibility_range_end_margin = r * 0.12
			g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			st["ranged"] += 1
		if sz < 1.2 and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			st["noshadow"] += 1
	for l in root.find_children("*", "OmniLight3D", true, false):
		var o := l as OmniLight3D
		o.shadow_enabled = false
		o.distance_fade_enabled = true
		o.distance_fade_begin = 38.0
		o.distance_fade_length = 14.0
		st["lights"] += 1
	return st
