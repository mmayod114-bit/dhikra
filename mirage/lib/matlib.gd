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

	var ts := find_set(name)
	var albedo_tex: Texture2D = null
	if not ts.is_empty():
		albedo_tex = _load_texture(ts["a"])
	if albedo_tex != null:
		sm.albedo_texture = albedo_tex
		if ts["n"] != "":
			var normal_tex := _load_texture(ts["n"])
			if normal_tex != null:
				sm.normal_enabled = true
				sm.normal_texture = normal_tex
				sm.normal_scale = 0.8
		if ts["r"] != "":
			var rt := _load_texture(ts["r"])
			if rt != null:
				sm.roughness_texture = rt
				sm.roughness = 1.0
	else:
		match name:
			"sandstone_blocks_05", "Ground083":
				sm.albedo_color = Color(0.76, 0.62, 0.45)
			"damaged_plaster":
				sm.albedo_color = Color(0.85, 0.78, 0.68)
			"medieval_blocks_02":
				sm.albedo_color = Color(0.65, 0.58, 0.48)
			_:
				sm.albedo_color = Color(0.78, 0.68, 0.52)

	_cache[key] = sm
	return sm

## يبحث عن حزمة خامات بصيغ التسمية المختلفة (albedo.* أو Poly Haven *_diff_4k أو *_Color.jpg).
static var _set_cache := {}

static func _first(paths: Array) -> String:
	for p in paths:
		if ResourceLoader.exists(p):
			return p
	return ""

static func find_set(name: String) -> Dictionary:
	if _set_cache.has(name):
		return _set_cache[name]
	var out := {}
	for d in [name, name + "_4k", name + "_2k", name + "_1k", name + "_4K-JPG", name + "_2K-JPG"]:
		var b := "res://assets/lib/%s/" % d
		var t := b + "textures/"
		var al: Array = [b + "albedo.webp", b + "albedo.png", b + "albedo.jpg"]
		var no: Array = [b + "normal.webp", b + "normal.png", b + "normal.jpg", b + "%s_NormalGL.jpg" % d]
		var ro: Array = [b + "rough.jpg", b + "rough.png", b + "%s_Roughness.jpg" % d]
		for res in ["4k", "2k", "1k"]:
			for ext in ["jpg", "png"]:
				al.append(t + "%s_diff_%s.%s" % [name, res, ext])
			for ext in ["png", "jpg", "exr"]:
				no.append(t + "%s_nor_gl_%s.%s" % [name, res, ext])
				ro.append(t + "%s_rough_%s.%s" % [name, res, ext])
		al.append(b + "%s_Color.jpg" % d)
		var a := _first(al)
		if a != "":
			out = {"a": a, "n": _first(no), "r": _first(ro)}
			break
	_set_cache[name] = out
	return out

static func hdri(_name: String) -> Texture2D:
	var p := "res://sky/noon.hdr"
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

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
