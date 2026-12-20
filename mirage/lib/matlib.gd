class_name MatLib
# مكتبة الخامات والأصول: تضمن تحميل خامات PBR من assets-opt وتطبيقها تلقائياً على كتل المباني.

static var _cache := {}
static var _models := {}

static func mat(name: String, uv_scale := 1.0) -> Material:
	var key := "%s_%.2f" % [name, uv_scale]
	if _cache.has(key):
		return _cache[key]

	var sm := StandardMaterial3D.new()
	sm.roughness = 0.85
	sm.uv1_scale = Vector3.ONE * uv_scale
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# مسارات خامات assets-opt
	var base_path := "res://assets/lib/%s/" % name
	var albedo_tex := _load_texture(base_path + "albedo.webp")
	if albedo_tex == null:
		albedo_tex = _load_texture(base_path + "albedo.png")
	
	if albedo_tex != null:
		sm.albedo_texture = albedo_tex
		var normal_tex := _load_texture(base_path + "normal.webp")
		if normal_tex == null: normal_tex = _load_texture(base_path + "normal.png")
		if normal_tex != null:
			sm.normal_enabled = true
			sm.normal_texture = normal_tex
			sm.normal_scale = 0.8
			
		var mr_tex := _load_texture(base_path + "metallic_roughness.webp")
		if mr_tex != null:
			sm.roughness_texture = mr_tex
			sm.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	else:
		# ألوان بديلة دافئة بدلاً من الأبيض المصمت
		match name:
			"sandstone_blocks_05", "Ground083":
				sm.albedo_color = Color(0.76, 0.62, 0.45) # حجر رملي دافئ
			"damaged_plaster":
				sm.albedo_color = Color(0.85, 0.78, 0.68) # جص معتق
			"medieval_blocks_02":
				sm.albedo_color = Color(0.65, 0.58, 0.48) # حجارة رصيف
			_:
				sm.albedo_color = Color(0.78, 0.68, 0.52)

	_cache[key] = sm
	return sm

static func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

static func model(name: String) -> PackedScene:
	if _models.has(name):
		return _models[name]
	var p := "res://models/%s.glb" % name
	if not ResourceLoader.exists(p):
		p = "res://models/nature/%s.glb" % name
	if ResourceLoader.exists(p):
		var ps := load(p) as PackedScene
		_models[name] = ps
		return ps
	return null
