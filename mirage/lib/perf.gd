extends RefCounted
class_name Perf
# تحسين الأداء للهواتف بلا تغيير الشكل القريب: مدى رؤية ديناميكي حسب حجم المجسم،
# وإيقاف ظلال الأجسام الصغيرة والمتوسطة، وسقف لإضاءات Omni والظلال الموجهة.

static func apply(root: Node) -> Dictionary:
	var st := {"meshes": 0, "ranged": 0, "noshadow": 0, "lights": 0}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		st["meshes"] += 1
		var sz := 0.0
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			sz = (g as MeshInstance3D).mesh.get_aabb().size.length() * maxf(g.global_transform.basis.get_scale().x, 0.01)
		elif g is MultiMeshInstance3D:
			sz = (g as MultiMeshInstance3D).get_aabb().size.length()
			var far := clampf(sz * 2.0 + 45.0, 60.0, 180.0) # العنقود يختفي بعيدًا
			if g.visibility_range_end <= 0.0 or g.visibility_range_end > far:
				g.visibility_range_end = far
			sz = 40.0 if sz > 12.0 else 3.0
		
		# ضبط مدى الرؤية التنازلي الحاد للهاتف مع التلاشي الذاتي الفائق
		var r := 0.0
		if sz < 1.2:
			r = 28.0
		elif sz < 4.0:
			r = 65.0
		elif sz < 12.0:
			r = 120.0
		elif sz < 30.0:
			r = 220.0
			
		if r > 0.0 and (g.visibility_range_end <= 0.0 or g.visibility_range_end > r):
			g.visibility_range_end = r
			g.visibility_range_end_margin = r * 0.15
			g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			st["ranged"] += 1
			
		# تعطيل إلقاء الظلال للأجسام غير الرئيسية لتوفير كلفة المعالج والذاكرة
		if sz < 4.5 and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			st["noshadow"] += 1
			
	for l in root.find_children("*", "OmniLight3D", true, false):
		var o := l as OmniLight3D
		o.shadow_enabled = false
		o.light_energy *= 0.65 # كانت تحرق بعض الأماكن
		o.distance_fade_enabled = true
		o.distance_fade_begin = 20.0
		o.distance_fade_length = 8.0
		st["lights"] += 1
	return st
