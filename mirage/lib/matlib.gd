extends RefCounted
class_name MatLib
# يقرأ assets/manifest.json ويبني مواد PBR بالاسم. إن غابت المادة يعيد مادة رمادية آمنة.
# مُعدّل لتحسين جودة الرندر ومنع البكسلة والـ Aliasing على الهواتف.
static var _m: Dictionary = {}
static var _cache: Dictionary = {}

static func _load() -> void:
	if not _m.is_empty():
		return
	var p := "res://assets/manifest.json"
	if FileAccess.file_exists(p):
		var j = JSON.parse_string(FileAccess.get_file_as_string(p))
		if j is Dictionary:
			_m = j
	if _m.is_empty():
		_m = {"materials": {}, "models": {}, "hdri": {}}

static func mat(nm: String, uv := 1.0) -> StandardMaterial3D:
	_load()
	var key := nm + str(uv)
	if _cache.has(key):
		return _cache[key]
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.55, 0.52, 0.48)
	var d: Dictionary = _m["materials"].get(nm, {})
	if d.has("albedo"):
		s.albedo_texture = load(d["albedo"])
		s.albedo_color = Color.WHITE
	if d.has("normal"):
		s.normal_enabled = true
		s.normal_texture = load(d["normal"])
		s.normal_scale = 0.75 # تخفيف حدة النورمال لتفادي النمش الضوئي
	if d.has("rough"):
		s.roughness_texture = load(d["rough"])
	if d.has("ao"):
		s.ao_enabled = true
		s.ao_texture = load(d["ao"])
	s.uv1_triplanar = true
	s.uv1_scale = Vector3(uv, uv, uv)
	# حماية من البكسلة والنمش البعيد (Specular Aliasing Protection)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = s
	return s

static func model(nm: String) -> PackedScene:
	_load()
	var p: String = _m["models"].get(nm, "")
	return load(p) if p != "" else null

static func hdri(nm: String) -> Texture2D:
	_load()
	var p: String = _m["hdri"].get(nm, "")
	return load(p) if p != "" else null
