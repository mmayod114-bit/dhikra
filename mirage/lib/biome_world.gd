extends RefCounted
class_name BiomeWorld
# عالم حيوي: تضاريس حقيقية (هضاب مدرّجة، حفر، وديان وأنهار، غدران، جبال محيطة)، تربة متعددة بشادر مزج،
# عشب بثلاث كثافات وألوان حسب المكان، زهور، أشجار في غابات، صخور على المنحدرات، ماء، ومسح ملاحة.
# كل شيء حتمي بالبذرة (seed) ويُولَّد بالكود من أصول المستخدم فقط. الاستدعاء: BiomeWorld.build(host, World.footprint(root)).

const WL := -3.6 # منسوب الماء
const CELL := 6.0
const N := 280
const CHUNK := 48.0
static var DENS := 0.4 if OS.has_feature("mobile") else 1.0 # الهاتف: كثافة أقل = طاقة أقل
const VEG_RADIUS := 380.0

static var _n_cont := FastNoiseLite.new()
static var _n_ridge := FastNoiseLite.new()
static var _n_mesa := FastNoiseLite.new()
static var _n_pit := FastNoiseLite.new()
static var _n_river := FastNoiseLite.new()
static var _n_det := FastNoiseLite.new()
static var _n_moist := FastNoiseLite.new()
static var _n_forest := FastNoiseLite.new()
static var _n_var := FastNoiseLite.new()
static var _rect := Rect2()
static var _hs := PackedFloat32Array()
static var _x0 := 0.0
static var _z0 := 0.0
# ── جغرافيا حقيقية (SRTM + OpenStreetMap) مخبوزة بواسطة tools/geo_bake.py ──
static var _geo_ok := false
static var _geo_dem := PackedFloat32Array()
static var _geo_lu := PackedByteArray()
static var _geo_roads: Array = []
const LU_BONUS := [0.0, 0.35, 0.45, 0.0, 0.3, -0.25, -0.45, -0.4, 0.7]

static func _load_geo() -> void:
	_geo_ok = false
	if OS.has_environment("GEO_NONE"):
		return
	var fd := FileAccess.open("res://data/geo/dem.bin", FileAccess.READ)
	var fl := FileAccess.open("res://data/geo/lu.bin", FileAccess.READ)
	var fj := FileAccess.open("res://data/geo/geo.json", FileAccess.READ)
	if fd == null or fl == null or fj == null:
		return
	var raw := fd.get_buffer(fd.get_length())
	if raw.size() != (N + 1) * (N + 1) * 2:
		return
	_geo_dem.resize((N + 1) * (N + 1))
	for i in range((N + 1) * (N + 1)):
		_geo_dem[i] = raw.decode_s16(i * 2) / 100.0
	_geo_lu = fl.get_buffer(fl.get_length())
	var js = JSON.parse_string(fj.get_as_text())
	_geo_roads = js.get("roads", []) if js is Dictionary else []
	_geo_ok = true

static func _geo_h(x: float, z: float) -> float:
	var fx := clampf((x - _x0) / CELL, 0.0, N - 0.001)
	var fz := clampf((z - _z0) / CELL, 0.0, N - 0.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var w := N + 1
	return lerpf(lerpf(_geo_dem[j * w + i], _geo_dem[j * w + i + 1], tx), lerpf(_geo_dem[(j + 1) * w + i], _geo_dem[(j + 1) * w + i + 1], tx), tz)

static func _geo_lu_bonus(x: float, z: float) -> float:
	var i := clampi(roundi((x - _x0) / CELL), 0, N)
	var j := clampi(roundi((z - _z0) / CELL), 0, N)
	var c := _geo_lu[j * (N + 1) + i]
	return LU_BONUS[c] if c < LU_BONUS.size() else 0.0

## طرق OSM الحقيقية: شرائط ترابية/أسفلتية ملتصقة بالتضاريس.
static func _roads(host: Node3D, c: Vector2) -> int:
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	for r in _geo_roads:
		var pts: Array = r["p"]
		var hw: float = float(r["w"]) * 0.5
		for k in range(pts.size() - 1):
			var a := Vector2(pts[k][0], pts[k][1]) + c
			var b := Vector2(pts[k + 1][0], pts[k + 1][1]) + c
			var d := b - a
			if d.length() < 0.5 or d.length() > 400.0:
				continue
			var nrm2 := Vector2(-d.y, d.x).normalized() * hw
			var ha := h_at(a.x, a.y)
			var hb := h_at(b.x, b.y)
			if ha < WL + 0.2 and hb < WL + 0.2:
				continue
			var base := verts.size()
			verts.append(Vector3(a.x + nrm2.x, ha + 0.12, a.y + nrm2.y))
			verts.append(Vector3(a.x - nrm2.x, ha + 0.12, a.y - nrm2.y))
			verts.append(Vector3(b.x + nrm2.x, hb + 0.12, b.y + nrm2.y))
			verts.append(Vector3(b.x - nrm2.x, hb + 0.12, b.y - nrm2.y))
			for _q in range(4):
				nrm.append(Vector3.UP)
			idx.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
	if verts.is_empty():
		return 0
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.52, 0.44, 0.33)
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "WorldRoads"
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	return verts.size() / 4

static func _cfg(n: FastNoiseLite, sd: int, f: float, oct := 3, t := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> void:
	n.noise_type = t
	n.seed = sd
	n.frequency = f
	n.fractal_octaves = oct

static func _init_noise(sd: int) -> void:
	_make_pits(sd)
	_cfg(_n_cont, sd, 0.0022, 4)
	_cfg(_n_ridge, sd + 1, 0.0035, 3)
	_cfg(_n_mesa, sd + 2, 0.0018, 2)
	_cfg(_n_pit, sd + 3, 0.0042, 2)
	_cfg(_n_river, sd + 4, 0.0016, 2)
	_cfg(_n_det, sd + 5, 0.035, 3)
	_cfg(_n_moist, sd + 6, 0.0028, 3)
	_cfg(_n_forest, sd + 7, 0.006, 3)
	_cfg(_n_var, sd + 8, 0.05, 2, FastNoiseLite.TYPE_PERLIN)

## ارتفاع التضاريس عند (x,z): يتلاشى قرب الحي (مسطّح) ثم يتصاعد إلى هضاب وجبال.
static var _pits: Array = []   # [x, z, نصف القطر، العمق]

static func _make_pits(sd: int) -> void:
	_pits.clear()
	var r := RandomNumberGenerator.new()
	r.seed = sd + 77
	var c := _rect.get_center()
	for k in range(10):
		var a := r.randf() * TAU
		var d := r.randf_range(170.0, 760.0)
		_pits.append([c.x + cos(a) * d, c.y + sin(a) * d, r.randf_range(13.0, 34.0), r.randf_range(5.0, 12.0)])

## حفر وفوّهات حقيقية بجدران شديدة الانحدار (قابلة للنزول/التسلّق) تتحول إلى برك إذا بلغت الماء.
static func _pit(x: float, z: float) -> float:
	var o := 0.0
	for p in _pits:
		var d := Vector2(x - p[0], z - p[1]).length()
		var rr: float = p[2]
		if d < rr * 1.5:
			var rim := smoothstep(rr * 1.5, rr * 1.0, d) * 0.9
			o += rim * 0.0 - (1.0 - smoothstep(rr * 0.55, rr, d)) * float(p[3]) + smoothstep(rr * 1.0, rr * 1.15, d) * (1.0 - smoothstep(rr * 1.15, rr * 1.5, d)) * 1.4
	return o

static func height(x: float, z: float) -> float:
	var dx := maxf(maxf(_rect.position.x - x, 0.0), x - _rect.end.x)
	var dz := maxf(maxf(_rect.position.y - z, 0.0), z - _rect.end.y)
	return Highlands.shape(x, z, Scenery.carve(x, z, _height0(x, z), _rect.get_center()), _rect.get_center()) + (_pit(x, z) if not _pits.is_empty() else 0.0) * (1.0 - Highlands.mask(x, z, _rect.get_center())) * smoothstep(60.0, 200.0, sqrt(dx * dx + dz * dz))

static func _height0(x: float, z: float) -> float:
	var dx := maxf(maxf(_rect.position.x - x, 0.0), x - _rect.end.x)
	var dz := maxf(maxf(_rect.position.y - z, 0.0), z - _rect.end.y)
	var dist := sqrt(dx * dx + dz * dz)
	var t := smoothstep(35.0, 230.0, dist)
	if _geo_ok:
		return lerpf(-0.25, _geo_h(x, z) + _n_det.get_noise_2d(x, z) * 0.9, t)
	var cont := _n_cont.get_noise_2d(x, z)
	var h := cont * 30.0
	# هضاب مدرّجة (مصاطب): الحافة حادّة والسطح شبه مستوٍ
	var ridge := 1.0 - absf(_n_ridge.get_noise_2d(x, z))
	var mesa_mask := smoothstep(0.25, 0.55, _n_mesa.get_noise_2d(x, z))
	var steps := floorf(ridge * 4.0) / 4.0
	h += mesa_mask * (lerpf(ridge, steps, 0.75)) * 26.0
	# حفر ومنخفضات
	var p := _n_pit.get_noise_2d(x, z)
	h -= smoothstep(-0.38, -0.7, p) * 11.0
	# أودية وأنهار متعرّجة تشق الأرض
	var rv := absf(_n_river.get_noise_2d(x, z))
	h -= (1.0 - smoothstep(0.0, 0.055, rv)) * 5.0
	h += _n_det.get_noise_2d(x, z) * 1.5
	# حلقة جبال تحيط بالعالم
	var ring := smoothstep(520.0, 860.0, dist) * (34.0 + 26.0 * absf(_n_ridge.get_noise_2d(z * 0.5, x * 0.5)))
	return -0.25 + t * (h + 9.0) + ring * t

static func moisture(x: float, z: float, h: float) -> float:
	var bonus := _geo_lu_bonus(x, z) if _geo_ok else 0.0
	return clampf(_n_moist.get_noise_2d(x, z) * 0.9 + 0.35 + bonus - maxf(h, 0.0) * 0.012 + smoothstep(WL + 4.0, WL, h) * 0.5, -1.0, 1.0)

## ارتفاع تقريبي سريع من الشبكة (للتوزيع) وطبيعي السطح.
static func h_at(x: float, z: float) -> float:
	var fx := clampf((x - _x0) / CELL, 0.0, N - 1.001)
	var fz := clampf((z - _z0) / CELL, 0.0, N - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := _hs[j * (N + 1) + i]
	var b := _hs[j * (N + 1) + i + 1]
	var c := _hs[(j + 1) * (N + 1) + i]
	var d := _hs[(j + 1) * (N + 1) + i + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)

static func slope_at(x: float, z: float) -> float:
	var e := 2.0
	var gx := h_at(x + e, z) - h_at(x - e, z)
	var gz := h_at(x, z + e) - h_at(x, z - e)
	return Vector2(gx, gz).length() / (2.0 * e)

static func _mesh_of(ps: PackedScene) -> Array:
	if ps == null:
		return []
	var n: Node = ps.instantiate()
	var out: Array = []
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		out.append([mi.mesh, mi.get_surface_override_material(0), mi.transform])
	n.queue_free()
	return out

## يجمع كل نسخ نموذج hero في MultiMesh واحد لكل جزء (أداء أفضل بكثير من عقدة لكل نسخة).
static func _mm(host: Node3D, num: int, xfs: Array, vis_end: float, shadow: bool) -> void:
	_mm_parts(host, _mesh_of(Interact.hero(num)), xfs, vis_end, shadow)

static func _mm_parts(host: Node3D, parts: Array, xfs: Array, vis_end: float, shadow: bool) -> void:
	if xfs.is_empty():
		return
	for pt in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pt[0]
		mm.instance_count = xfs.size()
		for k in range(xfs.size()):
			mm.set_instance_transform(k, (xfs[k] as Transform3D) * (pt[2] as Transform3D))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		if pt[1] != null:
			mi.material_override = pt[1]
		mi.visibility_range_end = vis_end
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(mi)

# ---- نماذج Poly Haven الحقيقية (تُنزَّل في prep.sh إلى assets/lib/ph_<name>) ----
static var _phc := {}
static func _ph(nm: String) -> Array:
	if _phc.has(nm):
		return _phc[nm]
	var out: Array = []
	for ext in ["gltf", "glb"]:
		var p := "res://assets/lib/ph_%s/%s.%s" % [nm, nm, ext]
		if ResourceLoader.exists(p):
			out = _mesh_of(load(p) as PackedScene)
			break
	# توحيد لون الصخور الداكنة والخشب اليابس مع أرض الصحراء
	var tint := Color.WHITE
	if nm.contains("rock") or nm.contains("boulder") or nm.contains("cliff") or nm.contains("stones"):
		tint = Color(1.02, 0.95, 0.86)
	elif nm.contains("dead") or nm.contains("debris"):
		tint = Color(0.85, 0.68, 0.5)
	if tint != Color.WHITE:
		for pt: Array in out:
			var src := pt[1] as BaseMaterial3D
			if src == null:
				src = (pt[0] as Mesh).surface_get_material(0) as BaseMaterial3D
			if src != null:
				var m := src.duplicate() as BaseMaterial3D
				m.albedo_color = m.albedo_color * tint
				pt[1] = m
	_phc[nm] = out
	return out

static func _span(parts: Array) -> float:
	var bb := AABB()
	var first := true
	for pt in parts:
		var a: AABB = (pt[2] as Transform3D) * (pt[0] as Mesh).get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	return maxf(bb.size.x, bb.size.z)

static var _shp := {}
static func _shape_of(m: Mesh) -> Shape3D:
	if not _shp.has(m):
		_shp[m] = m.create_trimesh_shape()
	return _shp[m]

## نسخة صلبة (تصادم مجسّم) لنموذج: جروف، كهوف، جبال.
static func _solid(host: Node3D, parts: Array, xf: Transform3D, vis_end := 900.0) -> void:
	for pt in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = pt[0]
		mi.transform = xf * (pt[2] as Transform3D)
		if pt[1] != null:
			mi.material_override = pt[1]
		mi.visibility_range_end = vis_end
		host.add_child(mi)
		var shp: Shape3D = _shape_of(pt[0] as Mesh)
		if shp != null:
			var sb := StaticBody3D.new()
			sb.collision_layer = 1
			sb.set_meta("climb", true)
			var cs := CollisionShape3D.new()
			cs.shape = shp
			sb.add_child(cs)
			mi.add_child(sb)

static func _site(rng: RandomNumberGenerator, center: Vector2, r0: float, r1: float, min_sl: float, max_sl: float, tries := 80) -> Variant:
	for k in range(tries):
		var a := rng.randf() * TAU
		var r := rng.randf_range(r0, r1)
		var p := center + Vector2(cos(a), sin(a)) * r
		var h := h_at(p.x, p.y)
		var sl := slope_at(p.x, p.y)
		if h > WL + 1.5 and h < 60.0 and sl >= min_sl and sl <= max_sl:
			return Vector3(p.x, h, p.y)
	return null

## معالم حقيقية: جبال، جروف، صخور كبيرة، كهوف/أقواس، وقرى أكواخ.
static func _landmarks(host: Node3D, c: Vector2, rng: RandomNumberGenerator) -> Dictionary:
	var st := {"mountains": 0, "cliffs": 0, "boulders": 0, "caves": 0, "huts": 0}
	# جبال محيطة: جروف Poly Haven ضخمة الحجم خلف الحلقة الجبلية (بدل رقعة mountainside المسطّحة)
	for k in range(0 if _geo_ok else 14):
		var cl2 := _ph(["namaqualand_cliff_01", "namaqualand_cliff_02", "coastal_cliff_01", "coastal_cliff_02"][k % 4])
		if cl2.is_empty():
			continue
		var a3 := TAU * k / 14.0 + rng.randf_range(-0.12, 0.12)
		var p3 := c + Vector2(cos(a3), sin(a3)) * rng.randf_range(600.0, 700.0)
		var sc5 := rng.randf_range(110.0, 190.0) / _span(cl2)
		_solid(host, cl2, Transform3D(Basis(Vector3.UP, a3 + PI * 0.5 + rng.randf_range(-0.5, 0.5)).scaled(Vector3(sc5, sc5 * 0.8, sc5)), Vector3(p3.x, h_at(p3.x, p3.y) - 8.0, p3.y)), 1500.0)
		st["mountains"] += 1
	# نتوءات صخرية ضخمة: عناقيد من صخور PH مكدّسة بتصادم حقيقي (قابلة للتسلّق)
	var outk := ["namaqualand_boulder_02", "namaqualand_boulder_04", "namaqualand_boulder_06", "boulder_01", "rock_07", "rock_09"]
	for k in range(18):
		var q: Variant = _site(rng, c, 120.0, 580.0, 0.25, 2.0)
		if q == null:
			q = _site(rng, c, 120.0, 580.0, 0.0, 2.0)
		if q == null:
			continue
		for j in range(rng.randi_range(4, 7)):
			var cl := _ph(outk[rng.randi() % outk.size()])
			if cl.is_empty():
				continue
			var sp2 := _span(cl)
			var sc2 := rng.randf_range(7.0, 20.0) / sp2
			var off := Vector3(rng.randf_range(-9.0, 9.0), 0.0, rng.randf_range(-9.0, 9.0))
			var pp := (q as Vector3) + off
			_solid(host, cl, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(sc2, sc2 * rng.randf_range(0.7, 1.1), sc2)), Vector3(pp.x, h_at(pp.x, pp.z) - 0.22 * sc2 * sp2, pp.z)), 900.0)
			st["cliffs"] += 1
	# صخور كبيرة متناثرة (MultiMesh لكل نوع)
	for nm in ["namaqualand_boulder_02", "namaqualand_boulder_04", "namaqualand_boulder_06", "boulder_01", "rock_07", "rock_09", "namaqualand_rocks_01"]:
		var parts := _ph(nm)
		if parts.is_empty():
			continue
		var sp3 := _span(parts)
		var xs: Array = []
		for k in range(34):
			var q2: Variant = _site(rng, c, 40.0, 620.0, 0.0, 1.2, 12)
			if q2 == null:
				continue
			var sc3 := rng.randf_range(3.0, 9.0) / sp3
			var tilt := Basis(Vector3.RIGHT, rng.randf_range(-0.15, 0.15))
			xs.append(Transform3D((Basis(Vector3.UP, rng.randf() * TAU) * tilt).scaled(Vector3.ONE * sc3), (q2 as Vector3) - Vector3(0, 0.25 * sc3 * sp3 * 0.3, 0)))
		_mm_parts(host, parts, xs, 700.0, true)
		st["boulders"] += xs.size()
	# كهوف وأقواس وشقوق (نماذج مستخرجة من Part43)
	var cave_names: Array = []
	var dir := DirAccess.open("res://assets/lib/ph_caves")
	if dir != null:
		for f in dir.get_files():
			var fn := f.replace(".remap", "").replace(".import", "")
			if fn.ends_with(".glb") and not cave_names.has(fn):
				cave_names.append(fn)
	for k in range(0 * mini(10, cave_names.size())):  # معطّل: نماذج Part43 صفائح رقيقة بيضاء
		var q3: Variant = _site(rng, c, 110.0, 520.0, 0.35, 2.0)
		if q3 == null:
			continue
		var fn2: String = cave_names[rng.randi() % cave_names.size()]
		var ps := load("res://assets/lib/ph_caves/" + fn2) as PackedScene
		var cp := _mesh_of(ps)
		if cp.is_empty():
			continue
		var sc4 := rng.randf_range(24.0, 46.0) / maxf(_span(cp), 0.1)
		_solid(host, cp, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc4), (q3 as Vector3) - Vector3(0, 2.0, 0)), 800.0)
		st["caves"] += 1
	# قرى صغيرة: أكواخ/بيوت صغيرة متجمعة في أرض مستوية
	var small: Array = [796, 792, 807, 813, 803, 811, 798, 783]
	for v in range(5):
		var q4: Variant = _site(rng, c, 130.0, 520.0, 0.0, 0.1, 120)
		if q4 == null:
			continue
		for k in range(rng.randi_range(3, 6)):
			var a2 := rng.randf() * TAU
			var pp := Vector2((q4 as Vector3).x, (q4 as Vector3).z) + Vector2(cos(a2), sin(a2)) * rng.randf_range(6.0, 24.0)
			var hh := h_at(pp.x, pp.y)
			if hh < WL + 1.2 or slope_at(pp.x, pp.y) > 0.16:
				continue
			var hid: int = small[rng.randi() % small.size()]
			var hp := _mesh_of(Interact.hero(hid))
			if hp.is_empty():
				continue
			_solid(host, hp, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.05)), Vector3(pp.x, hh - 0.15, pp.y)), 500.0)
			st["huts"] += 1
	return st

static func _tex(nm: String) -> Texture2D:
	var m := MatLib.mat(nm, 1.0)
	if m.albedo_texture != null:
		return m.albedo_texture
	# احتياط إن غابت الخامة: نسيج مولَّد بالضجيج بلون مناسب للنوع كي لا تظهر الأرض سوداء
	var base: Color = {"grass_ground": Color(0.42, 0.5, 0.26), "rock_wall_06": Color(0.46, 0.43, 0.40), "sandstone_cracks": Color(0.72, 0.6, 0.42), "Ground083": Color(0.38, 0.30, 0.22)}.get(nm, Color(0.5, 0.5, 0.5))
	var nz := FastNoiseLite.new()
	nz.frequency = 0.06
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in range(128):
		for x in range(128):
			var v := 0.82 + nz.get_noise_2d(x, y) * 0.22
			img.set_pixel(x, y, Color(base.r * v, base.g * v, base.b * v))
	return ImageTexture.create_from_image(img)

static func _role_tex(role: String, fallback: String) -> Texture2D:
	var ts := MatLib.find_set("phg_" + role)
	if not ts.is_empty():
		var t := load(ts["a"]) as Texture2D
		if t != null:
			return t
	return _tex(fallback)

static func _terrain_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D t_grass_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_grass_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_rock_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_rock_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_sand : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_mud : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_gravel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D t_forest : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float uv_scale = 0.14;
uniform vec3 c_dense = vec3(0.86, 0.95, 0.78);
uniform vec3 c_dry = vec3(1.0, 0.93, 0.8);
varying vec4 splat;
varying vec2 lush;
varying float green;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	splat = COLOR;
	lush = UV2;
	green = UV.x;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float hh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 two(sampler2D t, vec2 uv) {
	return mix(texture(t, uv).rgb, texture(t, uv * 0.173 + vec2(0.37, 0.61)).rgb, 0.42);
}
void fragment() {
	vec2 uv = wpos.xz * uv_scale;
	vec3 ga = two(t_grass_a, uv);
	vec3 gb = two(t_grass_b, uv * 0.9);
	vec3 g = mix(gb * c_dry, ga * c_dense, smoothstep(0.25, 0.7, lush.x));
	g *= 0.8 + lush.y * 0.4;
	vec3 bw = pow(abs(wn), vec3(4.0));
	bw /= (bw.x + bw.y + bw.z);
	vec2 ru = uv * 0.6;
	vec3 r1 = texture(t_rock_a, wpos.zy * uv_scale * 0.6).rgb * bw.x + texture(t_rock_a, ru).rgb * bw.y + texture(t_rock_a, wpos.xy * uv_scale * 0.6).rgb * bw.z;
	vec3 r2 = texture(t_rock_b, wpos.zy * uv_scale * 0.5).rgb * bw.x + texture(t_rock_b, ru * 0.8).rgb * bw.y + texture(t_rock_b, wpos.xy * uv_scale * 0.5).rgb * bw.z;
	vec3 r = mix(r1, r2, smoothstep(0.2, 0.8, lush.y)) * 0.85;
	vec3 s = two(t_sand, uv * 0.8) * vec3(0.78, 0.72, 0.63);
	vec3 m = mix(two(t_mud, uv), two(t_gravel, uv * 1.1), smoothstep(0.3, 0.7, lush.y));
	vec4 w = pow(max(splat, vec4(0.0001)), vec4(2.2));
	w /= (w.x + w.y + w.z + w.w);
	// رقع تراب وحصى داخل العشب بحواف متكسّرة
	float n1 = vn(wpos.xz * 0.055), n2 = vn(wpos.xz * 0.21), n3 = vn(wpos.xz * 1.3);
	vec3 soil = mix(two(t_mud, uv * 1.7) * vec3(0.82, 0.8, 0.76), two(t_gravel, uv * 1.6), smoothstep(0.35, 0.65, n2));
	g = mix(g, soil, smoothstep(0.48, 0.7, n1 * 0.62 + n2 * 0.28 + n3 * 0.18));
	g = mix(g, vec3(dot(g, vec3(0.3, 0.59, 0.11))), 0.34) * vec3(0.84, 0.82, 0.78) * (0.7 + 0.5 * vn(wpos.xz * 0.045));
	// المرتفعات: أخضر زاهٍ متدرّج، صخر داكن، ورقع ثلج في الأعالي
	vec3 vivid = mix(vec3(0.075, 0.17, 0.012), vec3(0.26, 0.38, 0.035), smoothstep(0.3, 0.75, n1 * 0.7 + n2 * 0.3));
	vivid = mix(vivid * (0.65 + dot(ga, vec3(0.333)) * 1.4), ga * vec3(0.7, 1.05, 0.45), 0.45);
	vivid = mix(vivid, two(t_forest, uv * 1.3) * 0.85, smoothstep(0.52, 0.68, vn(wpos.xz * 0.033 + vec2(7.0)) * 0.75 + n2 * 0.25));
	g = mix(g, vivid, green);
	r = mix(r, r * vec3(0.48, 0.5, 0.44), green);
	float snow = green * smoothstep(30.0, 40.0, wpos.y) * smoothstep(0.62, 0.7, vn(wpos.xz * 0.07) * 0.8 + n2 * 0.2);
	g = mix(g, vec3(0.82, 0.85, 0.9), snow);
	r = mix(r, vec3(0.82, 0.85, 0.9), snow * 0.7);
	vec3 col = g * w.x + r * w.y + s * w.z + m * w.w;
	// بروز دقيق من إضاءة الخامة نفسها
	float bh = dot(col, vec3(0.333)) * 0.22 * (1.0 - smoothstep(20.0, 70.0, length(VERTEX)));
	vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX);
	vec3 r1x = cross(dpy, NORMAL), r2x = cross(NORMAL, dpx);
	float det = dot(dpx, r1x);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(bh) * r1x + dFdy(bh) * r2x));
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.8, w.y);
	SPECULAR = 0.2;
}
"""
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("t_grass_a", _role_tex("grass_a", "grass_ground"))
	mt.set_shader_parameter("t_grass_b", _role_tex("grass_b", "grass_ground"))
	mt.set_shader_parameter("t_rock_a", _role_tex("rock_a", "rock_wall_06"))
	mt.set_shader_parameter("t_rock_b", _role_tex("rock_b", "sandstone_cracks"))
	mt.set_shader_parameter("t_sand", _role_tex("sand", "sandstone_cracks"))
	mt.set_shader_parameter("t_mud", _role_tex("mud", "Ground083"))
	mt.set_shader_parameter("t_forest", _role_tex("forest", "Ground083"))
	mt.set_shader_parameter("t_gravel", _role_tex("gravel", "rocky_gravel"))
	return mt

static func _grass_mesh() -> ArrayMesh:
	# حزمة عشب: ثلاث شفرات متقاطعة مدبّبة، UV.y = ارتفاع الشفرة (للألوان والرياح)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var nr := PackedVector3Array()
	var idx := PackedInt32Array()
	for k in range(9):
		var a := k * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var o := d * (0.02 + 0.016 * k)
		var ht := 0.20 + 0.028 * ((k * 5) % 9)
		var bend := d * ht * 0.45
		var b := v.size()
		v.append_array([o - side * 0.016, o + side * 0.016, o + bend * 0.3 + Vector3(0, ht * 0.62, 0) - side * 0.009, o + bend * 0.3 + Vector3(0, ht * 0.62, 0) + side * 0.009, o + bend + Vector3(0, ht, 0)])
		uv.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 0.6), Vector2(1, 0.6), Vector2(0.5, 1)])
		for q in range(5):
			nr.append(Vector3.UP)
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2, b + 2, b + 3, b + 4])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

static func _grass_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float wind = 0.09;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.7 + wp.x * 0.55 + wp.z * 0.4) + 0.5 * sin(TIME * 3.1 + wp.z * 0.9);
	VERTEX.x += s * wind * UV.y * UV.y;
	VERTEX.z += s * wind * 0.6 * UV.y * UV.y;
}
void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = COLOR.rgb * mix(0.72, 1.12, UV.y);
	ROUGHNESS = 1.0;
}
"""
	var mt := ShaderMaterial.new()
	mt.shader = sh
	return mt

static func _veg(host: Node3D, center: Vector2, rng: RandomNumberGenerator) -> int:
	var gm := _grass_mesh()
	var gmat := _grass_material()
	var total := 0
	var r0 := int(VEG_RADIUS / CHUNK)
	var cc := Vector2(floorf(center.x / CHUNK), floorf(center.y / CHUNK))
	for cj in range(-r0, r0 + 1):
		for ci in range(-r0, r0 + 1):
			var org := Vector2((cc.x + ci) * CHUNK, (cc.y + cj) * CHUNK)
			if (org + Vector2(CHUNK, CHUNK) * 0.5 - center).length() > VEG_RADIUS:
				continue
			var dxr := maxf(maxf(_rect.position.x - org.x, 0.0), org.x - _rect.end.x)
			var dzr := maxf(maxf(_rect.position.y - org.y, 0.0), org.y - _rect.end.y)
			if sqrt(dxr * dxr + dzr * dzr) < 12.0:
				continue # لا عشب داخل الحي
			var xs: Array[Transform3D] = []
			var cols: Array[Color] = []
			var phx := {}
			var tries := int(3600 * DENS)
			for k in range(tries):
				var x := org.x + rng.randf() * CHUNK
				var z := org.y + rng.randf() * CHUNK
				var h := h_at(x, z)
				if h < WL + 0.35:
					if h > WL - 0.35 and rng.randf() < 0.05:
						var sk: String = ["coast_rocks_01", "coast_rocks_02", "coast_rocks_03", "coast_rocks_05", "coast_land_rocks_02", "namaqualand_stones_01"][rng.randi() % 6]
						if not phx.has(sk):
							phx[sk] = []
						(phx[sk] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.3)), Vector3(x, h - 0.05, z)))
					continue
				var sl := slope_at(x, z)
				if sl > 0.62:
					continue
				var m := moisture(x, z, h)
				var lush := clampf(0.5 + m * 0.75, 0.0, 1.0)
				# كثافات: كثيف/متوسط/خفيف حسب الرطوبة، مع بقع عارية عشوائية
				var keep := smoothstep(-0.05, 0.9, lush) * (1.0 - smoothstep(0.3, 0.62, sl))
				var patch := _n_var.get_noise_2d(x * 1.7, z * 1.7) * 0.5 + 0.5
				keep *= clampf(patch * 1.5, 0.15, 1.0)
				keep *= 1.0 - 0.82 * smoothstep(WL + 1.2, WL + 5.0, h)
				if rng.randf() > keep:
					continue
				var sc := rng.randf_range(0.4, 0.72) * lerpf(0.75, 1.2, lush)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.3), sc))
				xs.append(Transform3D(b, Vector3(x, h - 0.02, z)))
				var tone := rng.randf_range(0.85, 1.12)
				var col := Color(0.15, 0.29, 0.085).lerp(Color(0.33, 0.39, 0.15), 1.0 - smoothstep(0.35, 0.8, lush))
				col = col.lerp(Color(0.52, 0.45, 0.24), 1.0 - smoothstep(0.1, 0.45, lush))
				cols.append(Color(col.r * tone, col.g * tone, col.b * tone))
				# نباتات Poly Haven الحقيقية: بيرمودا كثيفة، عشب متوسط، سراخس قرب الماء، زهور وقرّاص
				var kind := ""
				var rr := rng.randf()
				if lush > 0.62 and rr < 0.09:
					kind = "grass_bermuda_01"
				elif lush > 0.3 and lush <= 0.62 and rr < 0.07:
					kind = "grass_medium_02" if rr < 0.045 else "grass_medium_01"
				elif lush > 0.55 and h < WL + 4.5 and rr < 0.12:
					kind = "fern_02"
				elif lush > 0.58 and rr > 0.975:
					kind = ["dandelion_01", "celandine_01", "flower_gazania", "flower_heliophila", "periwinkle_plant", "nettle_plant"][rng.randi() % 6]
				if kind == "":
					var r3 := rng.randf()
					if lush < 0.4 and r3 < 0.035:
						kind = ["didelta_spinosa", "othonna_cerarioides", "leipoldtia_schultzei", "cheiridopsis_succulent", "didelta_spinosa", "othonna_cerarioides"][rng.randi() % 6]
					elif lush > 0.5 and h < WL + 3.0 and r3 > 0.97:
						kind = "moss_01"
					elif lush > 0.6 and r3 > 0.992:
						kind = ["bark_debris_01", "dead_tree_trunk_02"][rng.randi() % 2]
					elif lush > 0.55 and r3 > 0.955:
						kind = ["flower_empodium", "flower_stinkkruid", "flower_ursinia"][rng.randi() % 3]
				if kind != "":
					if not phx.has(kind):
						phx[kind] = []
					var ps2 := rng.randf_range(0.8, 1.5)
					(phx[kind] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * ps2), Vector3(x, h - 0.02, z)))
			var carp := {}
			if (org + Vector2(CHUNK, CHUNK) * 0.5 - center).length() < 260.0:
				for k in range(int(650 * DENS)):
					var cx := org.x + rng.randf() * CHUNK
					var cz := org.y + rng.randf() * CHUNK
					var ch := h_at(cx, cz)
					if ch < WL + 0.5 or slope_at(cx, cz) > 0.5:
						continue
					var cl := clampf(0.5 + moisture(cx, cz, ch) * 0.75, 0.0, 1.0)
					if cl < 0.32:
						continue
					var cpatch := _n_var.get_noise_2d(cx * 2.3, cz * 2.3) * 0.5 + 0.5
					if rng.randf() > clampf(cpatch * 1.6, 0.2, 1.0) * smoothstep(0.3, 0.8, cl):
						continue
					var ck := "grass_bermuda_01" if (cl > 0.62 and rng.randf() < 0.55) else ("grass_medium_02" if rng.randf() < 0.5 else "grass_medium_01")
					if not carp.has(ck):
						carp[ck] = []
					(carp[ck] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, rng.randf_range(0.85, 1.35), 1) * rng.randf_range(0.75, 1.5)), Vector3(cx, ch - 0.02, cz)))
			for kc in carp:
				_mm_parts(host, _ph(kc), carp[kc], 34.0, false)
				total += (carp[kc] as Array).size()
			for kd in phx:
				_mm_parts(host, _ph(kd), phx[kd], 85.0, false)
				total += (phx[kd] as Array).size()
			if xs.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = gm
			mm.instance_count = xs.size()
			for k in range(xs.size()):
				mm.set_instance_transform(k, xs[k])
				mm.set_instance_color(k, cols[k])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = gmat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 95.0 if DENS >= 1.0 else 62.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			mi.visibility_range_end_margin = 20.0
			host.add_child(mi)
			total += xs.size()
	return total

static func _trees_rocks(host: Node3D, center: Vector2, rng: RandomNumberGenerator) -> Dictionary:
	var trees := {}
	var rocks := {}
	var nt := 0
	var nr := 0
	for k in range(9000):
		var p := center + Vector2(rng.randf_range(-700, 700), rng.randf_range(-700, 700))
		var dxr := maxf(maxf(_rect.position.x - p.x, 0.0), p.x - _rect.end.x)
		var dzr := maxf(maxf(_rect.position.y - p.y, 0.0), p.y - _rect.end.y)
		if sqrt(dxr * dxr + dzr * dzr) < 22.0:
			continue
		if Highlands.mask(p.x, p.y, center) > 0.3:
			continue
		var h := h_at(p.x, p.y)
		if h < WL + 0.5 or h > 45.0:
			continue
		var sl := slope_at(p.x, p.y)
		var m := moisture(p.x, p.y, h)
		var forest := _n_forest.get_noise_2d(p.x, p.y)
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		# أشجار: غابات في الأماكن الرطبة المعتدلة، وأشجار متناثرة في غيرها
		if sl < 0.32 and nt < 520:
			var chance := smoothstep(0.05, 0.45, forest) * smoothstep(-0.1, 0.5, m) * 0.9 + 0.012
			if rng.randf() < chance:
				var id: int = [749, 750, 751, 752, 753, 754, 755, 756, 757, 758, 759, 760][rng.randi() % 12]
				var sc := rng.randf_range(0.9, 1.55)
				if not trees.has(id):
					trees[id] = []
				(trees[id] as Array).append(Transform3D(b.scaled(Vector3.ONE * sc), Vector3(p.x, h - 0.1, p.y)))
				nt += 1
				continue
		# صخور: على المنحدرات وبين الجبال وبعض الحجارة المتناثرة
		if nr < 360 and (rng.randf() < smoothstep(0.2, 0.55, sl) * 0.9 or rng.randf() < 0.018):
			var rid: int = [767, 768, 769, 770][rng.randi() % 4]
			var rs := rng.randf_range(0.8, 3.2) * (1.0 + smoothstep(0.3, 0.7, sl))
			var tilt := Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
			if not rocks.has(rid):
				rocks[rid] = []
			(rocks[rid] as Array).append(Transform3D((b * tilt).scaled(Vector3.ONE * rs), Vector3(p.x, h - 0.15 * rs, p.y)))
			nr += 1
	for id in trees:
		_mm(host, id, trees[id], 520.0, true)
	for id in rocks:
		_mm(host, id, rocks[id], 650.0, true)
	return {"trees": nt, "rocks": nr}

static func _water(host: Node3D, c: Vector2) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(N * CELL, N * CELL)
	var mi := MeshInstance3D.new()
	mi.name = "WorldWater"
	mi.mesh = pm
	mi.material_override = Scenery.water_material()
	mi.position = Vector3(c.x, WL, c.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)

static func _bake_nav(host: Node3D, mesh: Mesh, c: Vector2) -> void:
	# ملاحة Recast المدمجة في المحرك: شبكة تجوّل حول الحي (تُخبز بشكل غير متزامن)
	var nm := NavigationMesh.new()
	nm.cell_size = 1.0
	nm.cell_height = 0.5
	nm.agent_radius = 0.8
	nm.agent_height = 2.0
	nm.agent_max_slope = 40.0
	nm.filter_baking_aabb = AABB(Vector3(c.x - 260, -12, c.y - 260), Vector3(520, 70, 520))
	var data := NavigationMeshSourceGeometryData3D.new()
	data.add_mesh(mesh, Transform3D.IDENTITY)
	var reg := NavigationRegion3D.new()
	reg.name = "WorldNav"
	host.add_child(reg)
	NavigationServer3D.bake_from_source_geometry_data_async(nm, data, func(): reg.navigation_mesh = nm)

static func build(host: Node3D, rect: Rect2, seed_v := 11) -> Dictionary:
	_rect = rect
	_init_noise(seed_v)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var c := rect.get_center()
	_x0 = c.x - N * CELL * 0.5
	_z0 = c.y - N * CELL * 0.5
	_load_geo()
	_hs.resize((N + 1) * (N + 1))
	for j in range(N + 1):
		for i in range(N + 1):
			_hs[j * (N + 1) + i] = height(_x0 + i * CELL, _z0 + j * CELL)
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cols := PackedColorArray()
	var uv2 := PackedVector2Array()
	verts.resize((N + 1) * (N + 1))
	nrm.resize((N + 1) * (N + 1))
	cols.resize((N + 1) * (N + 1))
	uv2.resize((N + 1) * (N + 1))
	var guv := PackedVector2Array()
	guv.resize((N + 1) * (N + 1))
	for j in range(N + 1):
		for i in range(N + 1):
			var k := j * (N + 1) + i
			var x := _x0 + i * CELL
			var z := _z0 + j * CELL
			var h := _hs[k]
			var hl := _hs[j * (N + 1) + maxi(i - 1, 0)]
			var hr := _hs[j * (N + 1) + mini(i + 1, N)]
			var hu := _hs[maxi(j - 1, 0) * (N + 1) + i]
			var hd := _hs[mini(j + 1, N) * (N + 1) + i]
			var n := Vector3(hl - hr, 2.0 * CELL, hu - hd).normalized()
			verts[k] = Vector3(x, h, z)
			nrm[k] = n
			var m := moisture(x, z, h)
			var lush := clampf(0.5 + m * 0.75, 0.0, 1.0)
			var slope := 1.0 - n.y
			var rock := clampf(smoothstep(0.16, 0.4, slope) + smoothstep(18.0, 40.0, h) * 0.5, 0.0, 1.0)
			var wet := smoothstep(WL + 1.6, WL - 0.1, h)
			var dry := smoothstep(0.15, -0.35, m) * (1.0 - rock)
			dry = maxf(dry, (1.0 - rock) * smoothstep(WL + 1.2, WL + 5.0, h) * 0.9) # صحراء بعيدًا عن الماء
			var gm := Highlands.mask(x, z, c)
			rock = lerpf(rock, smoothstep(0.24, 0.46, slope), gm)
			dry *= 1.0 - gm
			guv[k] = Vector2(gm, 0.0)
			var mud := clampf(wet + smoothstep(-6.0, -3.0, -h) * 0.0, 0.0, 1.0)
			var grass := (1.0 - rock) * (1.0 - dry) * (1.0 - mud)
			cols[k] = Color(grass, rock, dry, mud)
			uv2[k] = Vector2(lush, _n_var.get_noise_2d(x, z) * 0.5 + 0.5)
	var idx := PackedInt32Array()
	for j in range(N):
		for i in range(N):
			var a := j * (N + 1) + i
			idx.append_array([a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_TEX_UV] = guv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "BiomeTerrain"
	mi.mesh = mesh
	mi.material_override = _terrain_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	var sb := StaticBody3D.new()
	sb.name = "BiomeTerrainBody"
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	sb.set_meta("climb", true)
	host.add_child(sb)
	_water(host, c)
	var stats := {"grass": 0, "trees": 0, "rocks": 0, "geo": _geo_ok}
	if _geo_ok:
		stats["road_segments"] = _roads(host, c)
	stats["ph_probe"] = [ResourceLoader.exists("res://assets/lib/ph_grass_medium_01/grass_medium_01.gltf"), _ph("grass_medium_01").size(), _ph("boulder_01").size(), _ph("coast_rocks_01").size()]
	if not OS.has_environment("WORLD_NONE"):
		stats["grass"] = _veg(host, c, rng)
		var tr := _trees_rocks(host, c, rng)
		stats["trees"] = tr["trees"]
		stats["rocks"] = tr["rocks"]
	if not OS.has_environment("WORLD_NONE"):
		stats["landmarks"] = _landmarks(host, c, rng)
		stats["town"] = Settlement.build(host, c + Vector2(110, 115))
		Scenery.stream(host, c)
		stats["places"] = Places.build(host, c)
		stats["highlands"] = Highlands.build(host, c)
		stats["karst"] = Karst.build(host, c)
		stats["lamps"] = Scenery.lamps(host, c + Vector2(110, 115))
	_bake_nav(host, mesh, c)
	print("BIOME ", stats)
	return stats
