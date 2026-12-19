class_name MicroTerrainGenerator
extends RefCounted

# نظام التضاريس الميكروية والغدران والهضاب (Micro-Relief, Gullies & Plateau Terrain)
# ينشئ تضاريس واقعية تحتوي على:
# 1. هضاب وتلال متدرجة (Layered Plateaus).
# 2. غدران ومنخفضات مائية وطينية (Gully Basins & Swales).
# 3. حفر ونتوءات ميكروية على الأرض لمنع مظهر "البلاطة المستوية Flat Plane".

static func get_height_at(pos: Vector2, rect: Rect2, nz_base: FastNoiseLite, nz_micro: FastNoiseLite, nz_gully: FastNoiseLite) -> float:
	var dx := maxf(maxf(rect.position.x - pos.x, 0.0), pos.x - rect.end.x)
	var dz := maxf(maxf(rect.position.y - pos.y, 0.0), pos.y - rect.end.y)
	var dist := sqrt(dx * dx + dz * dz)
	
	# إبقاء منطقة الحي التاريخي مستوية نسبياً مع نتوءات خفيفة جداً لمنع التداخل المعماري
	var city_t := smoothstep(10.0, 45.0, dist)
	
	# 1. التضاريس الكبيرة: هضاب وتلال متدرجة
	var base_h := nz_base.get_noise_2d(pos.x, pos.y) * 14.0
	
	# 2. الغدران والمنخفضات (Gully Swales): حفر مجاري المياه الصحراوية
	var gully_val := nz_gully.get_noise_2d(pos.x * 0.8, pos.y * 0.8)
	var gully_depth := 0.0
	if gully_val < -0.15:
		gully_depth = -smoothstep(-0.15, -0.6, gully_val) * 4.5
		
	# 3. النتوءات والحفر الميكروية على السطح (Micro-Relief)
	var micro_h := nz_micro.get_noise_2d(pos.x * 3.0, pos.y * 3.0) * 0.85
	
	var final_h := (base_h + gully_depth + micro_h) * city_t
	
	# نتوء خفيف جداً داخل الحي لحواقعية المشي (0.05m - 0.15m)
	if city_t < 0.1:
		final_h += micro_h * 0.15
		
	return final_h

static func apply_water_puddles_and_mud(host: Node3D, pos: Vector3, radius: float) -> void:
	# إضافة مسطحات الغدران المائية والرطوبة الطينية في المنخفضات
	var water_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.0, radius * 2.0)
	water_mesh.mesh = plane
	
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.28, 0.22, 0.85) # ماء واحة طيني صافٍ
	mat.roughness = 0.05 # انعكاس ساطع جداً
	mat.metallic = 0.1
	mat.transmittance_enabled = true
	mat.transmittance_color = Color(0.2, 0.5, 0.4)
	
	water_mesh.material_override = mat
	water_mesh.position = pos
	host.add_child(water_mesh)
