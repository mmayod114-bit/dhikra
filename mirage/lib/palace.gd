extends Node3D
class_name Palace
# قصر الصحراء (ملف المستخدم على إصدار assets010203): صيغة المباني المطلوبة، يُدخل ويُمشى داخله.

const PATH := "res://assets/buildings/palace.glb"
const NO_SOLID := ["Water", "Banner", "Curtain", "Reed", "Lantern", "Rope", "Canopy_", "Rug", "Book", "food", "vase", "jug", "plate", "pot", "Door", "flame"]

var main: Node
var st: Stealth
var _doors := {}   # محور → زاوية الفتح
var _built := false
var _wait := 0

func _process(_dt: float) -> void:
	if not _built:
		_wait += 1
		if st != null and st._placed and _wait > 20 and ResourceLoader.exists(PATH):
			_built = true
			_build()
		return
	for d: Node3D in _doors: # الأبواب تنفتح عند الاقتراب
		var want: float = _doors[d] if d.global_position.distance_to(main.pl.global_position) < 9.0 else 0.0
		d.rotation.y = move_toward(d.rotation.y, want, 0.03)

# أرض مستوية خالية تتسع للقصر
func _site() -> Vector3:
	var best := Vector3.ZERO
	var score := INF
	var shape := BoxShape3D.new()
	shape.size = Vector3(66, 12, 62)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	for ring in range(3, 15):
		for k in 20:
			var p: Vector2 = st.centre + Vector2.from_angle(k * TAU / 20.0) * ring * 28.0
			var lo := INF
			var hi := -INF
			for ix in range(-3, 4):
				for iz in range(-3, 4):
					var h := BiomeWorld.h_at(p.x + ix * 10.6, p.y + iz * 10.0)
					lo = minf(lo, h)
					hi = maxf(hi, h)
			if lo < BiomeWorld.WL + 0.5 or hi - lo > 5.0:
				continue
			q.transform.origin = Vector3(p.x, hi + 8.0, p.y)
			var hits := get_world_3d().direct_space_state.intersect_shape(q, 32).size()
			var s := hits * 100.0 + (hi - lo) * 10.0 + ring
			if s < score:
				score = s
				best = Vector3(p.x, hi + 0.08, p.y)
		if score < 40.0:
			break
	return best

static var _tuned := {}

# حجر خشن لا يعكس زرقة السماء، وتعبئة دافئة خافتة بدل مصابيح كثيرة للداخل
static func tune(m: BaseMaterial3D) -> void:
	if m == null or _tuned.has(m):
		return
	_tuned[m] = true
	m.metallic_specular = 0.1
	m.roughness_texture = null
	m.roughness = 1.0
	if m.albedo_texture != null and not m.emission_enabled:
		m.emission_enabled = true
		m.emission = Color(0.62, 0.5, 0.36)
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = m.albedo_texture
	if String(m.resource_name).containsn("Terracotta"):
		m.albedo_color = Color(1.7, 1.5, 1.3)
	if String(m.resource_name).containsn("Sand"):
		m.albedo_color = Color(0.72, 0.6, 0.44)

func _build() -> void:
	var at := _site()
	if at == Vector3.ZERO:
		push_warning("palace: no flat site")
		return
	var g: Node3D = (load(PATH) as PackedScene).instantiate()
	add_child(g)
	g.global_position = at
	var moving := {}
	for a in g.find_children("*", "AnimationPlayer", true, false):
		var ap := a as AnimationPlayer
		for name in ap.get_animation_list():
			var an := ap.get_animation(name)
			for t in an.get_track_count():
				var node := ap.get_node(ap.root_node).get_node_or_null(NodePath(an.track_get_path(t).get_concatenated_names()))
				if node != null:
					moving[node] = true
		ap.stop()
		ap.process_mode = Node.PROCESS_MODE_DISABLED
	for n in g.find_children("*_HingePivot", "Node3D", true, false):
		if String(n.name).begins_with("Rear"): # خلفه جدار مصمت فيبقى مغلقًا
			continue
		_doors[n] = -1.8 if String(n.name).contains("_1_") else 1.8
		moving[n] = true
	var faces := PackedVector3Array()
	var still: Array = []
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var solid := (mi.global_transform.basis * mi.mesh.get_aabb().size).length() > 0.7
		for w: String in NO_SOLID:
			if String(mi.name).containsn(w):
				solid = false
		if solid:
			var xf := g.global_transform.affine_inverse() * mi.global_transform
			for v in mi.mesh.get_faces():
				faces.append(xf * v)
		var p: Node = mi
		while p != g and not moving.has(p):
			p = p.get_parent()
		var size := (mi.global_transform.basis * mi.mesh.get_aabb().size).length()
		if size < 2.6: # الأثاث الصغير لا يُرى من بعيد فلا يُرسم
			mi.visibility_range_end = 30.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif p == g:
			still.append(mi)
	# منحدر خفيف عند البوابة: حافة أرضية القصر (19سم) كانت توقف اللاعب
	for r: Array in [[0.0, -12.0, -1.0, 2.4]]:
		var x: float = r[0]
		var z: float = r[1]
		var out: float = z + r[2]
		var w: float = r[3]
		var a := Vector3(x - w, 0.0, out)
		var b := Vector3(x + w, 0.0, out)
		var c := Vector3(x + w, 0.2, z)
		var d := Vector3(x - w, 0.2, z)
		faces.append_array(PackedVector3Array([a, b, c, a, c, d]))
	var body := StaticBody3D.new() # جسم تصادم واحد لكل القصر
	var cs := CollisionShape3D.new()
	var cp := ConcavePolygonShape3D.new()
	cp.backface_collision = true
	cp.set_faces(faces)
	cs.shape = cp
	body.add_child(cs)
	g.add_child(body)
	var drawn := Batch.cells(g, still)
	var seen := {}
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mesh := (n as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := (n as MeshInstance3D).get_active_material(i) as BaseMaterial3D
			if m == null or seen.has(m):
				continue
			seen[m] = true
			tune(m)
	for x: float in [-16.0, 16.0]: # مصابيح دافئة للداخل
		for z: float in [-13.0, 13.0]:
			for y: float in [3.2, 8.4]:
				var l := OmniLight3D.new()
				l.position = Vector3(x, y, z)
				l.light_color = Color(1.0, 0.72, 0.42)
				l.light_energy = 2.4
				l.omni_range = 17.0
				g.add_child(l)
	print("PALACE at ", at, " batches=", drawn, " solid_tris=", faces.size() / 3)
	st.progress.toast("قصر الصحراء", "معلم جديد على الخريطة.")
	get_tree().create_timer(0.6).timeout.connect(City.district.bind(main, st, at))
