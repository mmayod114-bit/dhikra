extends RefCounted
class_name City
## مبانٍ بأسلوب قصر الصحراء (tools/gen_city.py): قشرة مفصّلة، داخل مؤثث للأرضي، تصادم صناديق منفصل، وحجب.

const PATH := "res://assets/buildings/city.glb"
const SIZES := [[7.0, 2], [9.0, 3], [11.0, 4], [8.0, 5], [14.0, 3], [10.0, 2], [12.0, 5], [6.0, 3]] # ترتيب SPEC
const SABAT := 8
const RANGE := {"shell": 420.0, "detail": 75.0, "inside": 30.0}

static var node: Node3D
static var _kit: Array = []
static var _queue := {}
static var count := 0
static var paving: Material

static func setup(host: Node3D) -> void:
	_kit = []
	_queue = {}
	count = 0
	node = Node3D.new()
	node.name = "City"
	host.add_child(node)

static func kit() -> Array:
	if not _kit.is_empty() or not ResourceLoader.exists(PATH) or not ResourceLoader.exists(Palace.PATH):
		return _kit
	var mats := {}
	var pal: Node = (load(Palace.PATH) as PackedScene).instantiate()
	for mi: MeshInstance3D in pal.find_children("*", "MeshInstance3D", true, false):
		for i in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m := mi.get_active_material(i)
			if m != null and not mats.has(m.resource_name):
				mats[m.resource_name] = m
				Palace.tune(m as BaseMaterial3D)
	pal.free()
	paving = (mats.get("Mat_Limestone") as BaseMaterial3D).duplicate()
	(paving as BaseMaterial3D).uv1_scale = Vector3.ONE
	(paving as BaseMaterial3D).albedo_color = Color(0.9, 0.82, 0.68)
	(paving as BaseMaterial3D).emission = Color(0.45, 0.37, 0.26)
	# خامات المباني: نسخ تقبل الإضاءة المخبوزة، وزخارفنا المرسومة
	for n: String in mats.keys():
		var m := (mats[n] as BaseMaterial3D).duplicate() as BaseMaterial3D
		m.vertex_color_use_as_albedo = true
		m.emission = Color(0.26, 0.21, 0.15) if m.emission_enabled else m.emission
		mats[n] = m
	for n: String in ["zellij", "stucco", "door"]:
		var o := StandardMaterial3D.new()
		o.albedo_texture = load("res://assets/buildings/orn_%s.png" % n)
		o.vertex_color_use_as_albedo = true
		o.roughness = 0.45 if n == "zellij" else 0.9
		o.cull_mode = BaseMaterial3D.CULL_DISABLED
		o.emission_enabled = true
		o.emission = Color(0.2, 0.17, 0.13)
		o.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		o.emission_texture = o.albedo_texture
		o.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mats["Orn_" + n] = o
	var scene: Node = (load(PATH) as PackedScene).instantiate()
	for b in SIZES.size() + 1:
		var root := scene.find_child("B%d" % b, true, false) as Node3D
		var e := {"parts": [], "cols": []}
		for c: Node3D in root.get_children():
			if c is MeshInstance3D:
				var mesh: Mesh = (c as MeshInstance3D).mesh
				for i in mesh.get_surface_count():
					var s: Material = mesh.surface_get_material(i)
					if s == null:
						continue
					var key := s.resource_name.trim_prefix("S_")
					if key in ["Mat_Limestone", "Mat_ArchStone"] and b < SIZES.size():
						mesh.surface_set_material(i, _facade(b))
					elif mats.has(key):
						mesh.surface_set_material(i, mats[key])
				e.parts.append({"mesh": mesh, "xf": c.transform, "group": String(c.name).get_slice("_", 1)})
			elif String(c.name).contains("_COL_"):
				e.cols.append({"pos": c.position, "size": c.transform.basis.get_scale().abs()})
		_kit.append(e)
	scene.free()
	return _kit

const FACADES := [["damaged_plaster", Color(1.05, 1.0, 0.92)], ["sandstone_blocks_05", Color(1.05, 0.92, 0.74)], ["damaged_plaster", Color(1.0, 0.76, 0.56)], ["castle_brick_01", Color(1.1, 0.88, 0.72)], ["sandstone_cracks", Color(1.0, 0.9, 0.78)], ["damaged_plaster", Color(0.72, 0.86, 0.9)], ["sandstone_blocks_05", Color(1.1, 1.02, 0.9)], ["damaged_plaster", Color(1.0, 0.86, 0.5)]]

static func _facade(b: int) -> Material:
	var f: Array = FACADES[b % FACADES.size()]
	var m := MatLib.mat(f[0], 1.0).duplicate() as StandardMaterial3D
	m.albedo_color = f[1]
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = m.albedo_texture != null
	if m.emission_enabled:
		m.emission = Color(0.2, 0.16, 0.12)
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = m.albedo_texture
	return m

# أقرب شكل للعرض وعدد الطوابق
static func pick(w: float, floors: int, salt := 0) -> int:
	var best := 0
	var score := INF
	for i in SIZES.size():
		var s := absf(SIZES[i][0] - w) + absf(SIZES[i][1] - floors) * 2.5 + float((salt + i * 7) % 5) * 0.5
		if s < score:
			score = s
			best = i
	return best

static func fit(pos: Vector3, yaw: float, w: float, floors: int) -> bool:
	if node == null or kit().is_empty():
		return false
	var i := pick(w, floors, int(pos.x * 3.0 + pos.z))
	var sx := clampf(w / SIZES[i][0], 0.75, 1.35)
	place(i, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(sx, 1, 1)), pos))
	return true

static func place(i: int, xf: Transform3D) -> void:
	var e: Dictionary = kit()[i]
	count += 1
	for k in e.parts.size():
		var key := "%d|%d|%d|%d" % [i, k, floori(xf.origin.x / 48.0), floori(xf.origin.z / 48.0)]
		if _queue.is_empty():
			flush.call_deferred()
		if not _queue.has(key):
			_queue[key] = []
		_queue[key].append(xf * (e.parts[k].xf as Transform3D))
	if e.cols.is_empty():
		return
	var body := StaticBody3D.new()
	body.set_meta("climb", true)
	body.position = xf.origin
	body.basis = xf.basis.orthonormalized()
	var sc := xf.basis.get_scale()
	for c: Dictionary in e.cols:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = (c.size as Vector3) * sc
		cs.shape = sh
		cs.position = (c.pos as Vector3) * sc
		body.add_child(cs)
	node.add_child(body)
	# كتلة الطوابق العليا تحجب ما خلفها
	var h: float = SIZES[i][1] * 3.4
	var occ := OccluderInstance3D.new()
	var box := BoxOccluder3D.new()
	box.size = Vector3(SIZES[i][0] - 0.8, h - 3.6, 7.6)
	occ.occluder = box
	occ.transform = xf * Transform3D(Basis(), Vector3(0, 3.5 + box.size.y * 0.5, -0.2))
	node.add_child(occ)

static func flush() -> void:
	for key: String in _queue:
		var e: Dictionary = _kit[int(key.get_slice("|", 0))].parts[int(key.get_slice("|", 1))]
		var list: Array = _queue[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = e.mesh
		mm.instance_count = list.size()
		var mid := Vector3.ZERO
		for t: Transform3D in list:
			mid += t.origin / list.size()
		var spread := 0.0
		for i in list.size():
			var t: Transform3D = list[i]
			t.origin -= mid
			spread = maxf(spread, t.origin.length())
			mm.set_instance_transform(i, t)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = mid
		mi.visibility_range_end = float(RANGE.get(e.group, 420.0)) + spread
		if e.group != "shell":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	_queue = {}

# حي قديم متلاصق: ثلاثة أزقة بين صفّين متقابلين، زقاق عرضي، وساباطات فوق الأزقة
static func district(main: Node3D, st: Stealth, avoid: Vector3) -> void:
	if node == null or kit().is_empty():
		return
	var at := _site(st, avoid)
	if at == Vector3.ZERO:
		push_warning("city: no flat site")
		return
	_ground(at, 45.0, 37.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 905
	for street in 3:
		var z := at.z - 36.0 + street * 24.0
		for row: Array in [[4.5, 0.0], [19.5, PI]]:
			for half: float in [-1.0, 1.0]:
				var x := 3.0
				while x < 40.0:
					var i := rng.randi() % SIZES.size()
					var w: float = SIZES[i][0]
					if x + w > 43.0:
						break
					place(i, Transform3D(Basis(Vector3.UP, row[1]), Vector3(at.x + half * (x + w * 0.5), at.y, z + row[0])))
					x += w
		for sx: float in [-24.0, 17.0]:
			place(SABAT, Transform3D(Basis(), Vector3(at.x + sx + street * 4.0, at.y, z + 12.0)))
		for lx: float in [-30.0, -12.0, 12.0, 30.0]:
			var l := OmniLight3D.new()
			l.position = Vector3(at.x + lx, at.y + 3.2, z + 12.0)
			l.light_color = Color(1.0, 0.7, 0.4)
			l.light_energy = 1.6
			l.omni_range = 9.0
			node.add_child(l)
	print("CITY at ", at, " buildings=", count)
	st.progress.toast("الحي القديم", "أزقة جديدة على الخريطة.")

static func _site(st: Stealth, avoid: Vector3) -> Vector3:
	var shape := BoxShape3D.new()
	shape.size = Vector3(98, 12, 82)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	var best := Vector3.ZERO
	var score := INF
	for ring in range(2, 16):
		for k in 24:
			var p: Vector2 = st.centre + Vector2.from_angle(k * TAU / 24.0) * ring * 30.0
			if absf(p.x - avoid.x) < 82.0 and absf(p.y - avoid.z) < 72.0:
				continue
			var lo := INF
			var hi := -INF
			for ix in range(-4, 5):
				for iz in range(-4, 5):
					var h := BiomeWorld.h_at(p.x + ix * 11.2, p.y + iz * 9.2)
					lo = minf(lo, h)
					hi = maxf(hi, h)
			if lo < BiomeWorld.WL + 0.5 or hi - lo > 4.0:
				continue
			q.transform.origin = Vector3(p.x, hi + 8.0, p.y)
			var s := node.get_world_3d().direct_space_state.intersect_shape(q, 32).size() * 100.0 + (hi - lo) * 20.0 + ring
			if s < score:
				score = s
				best = Vector3(p.x, hi + 0.06, p.y)
		if score < 60.0:
			break
	return best

# أرضية مرصوفة مستوية بحواف منحدرة تنزل إلى التضاريس
static func _ground(at: Vector3, hx: float, hz: float) -> void:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var low := [Vector3(-hx - 10, -4.6, -hz - 10), Vector3(hx + 10, -4.6, -hz - 10), Vector3(hx + 10, -4.6, hz + 10), Vector3(-hx - 10, -4.6, hz + 10)]
	var quads := [[top[0], top[1], top[2], top[3]]]
	for i in 4:
		quads.append([top[i], low[i], low[(i + 1) % 4], top[(i + 1) % 4]])
	for q: Array in quads:
		for k: int in [0, 1, 2, 0, 2, 3]:
			var v: Vector3 = q[k]
			sf.set_uv(Vector2(v.x, v.z) * 0.35)
			sf.add_vertex(at + v)
	sf.generate_normals()
	sf.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = sf.commit()
	mi.material_override = paving
	node.add_child(mi)
	mi.create_trimesh_collision()
