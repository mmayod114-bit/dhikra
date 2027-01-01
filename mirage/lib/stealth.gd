class_name Stealth
extends Node3D
## التخفي من وثيقة المهمات على مقاس اللعبة: مخابئ (قش، عربة، مخزن، قارب)، تفتيش، منارات بلاغ تُنزع،
## ثقة المناطق، ومحاورة «المرسال» (آلة قديمة حليفة). لا بشر ولا كائنات.

# النوع: [الاسم، ثواني التفتيش]
const KINDS := {"hay": ["كومة القش", 3.0], "cart": ["العربة المغطاة", 4.5], "house": ["المخزن الصغير", 7.0], "boat": ["القارب المقلوب", 5.5]}
const HUBS := [Vector2(-190, -70), Vector2(150, -150), Vector2(-170, -150), Vector2(30, 260)]
const STAGES := ["هادئ", "ارتياب", "بحث عنك", "مطلوب في القطاع", "استنفار"]

var main: Node
var progress: Progress
var centre := Vector2.ZERO
var hidden := -1
var spots: Array = [] # [kind, Vector3, Node3D]
var notices: Array[Node3D] = []
var _inspect := 0.0
var _seen_entry := false
var _level := 0
var _courier := Vector3.ZERO
var _ui: Control
var _talk: Control
static var talking := false
var _talk_at := Vector3.INF
var _act := "" # hide / leave / notice / talk
var _near := -1
var _rect := Rect2()
var cases: Cases
var war: Campaign
var side: Quests
var _timer := 0.0 # مؤقت الرد في الاستجواب
var _placed := false
var _case_label := ""

func _ready() -> void:
	progress.centre = centre
	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_paint)
	ui.add_child(_ui)
	_talk = Control.new() # خيارات عائمة بلا صناديق: الخيارات في ثلث، والكلام أسفل الوسط
	_talk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk.visible = false
	_talk.visibility_changed.connect(func(): talking = _talk.visible)
	ui.add_child(_talk)

# ——— البناء ———
## أقرب بقعة خالية من المباني، وإلا الموضع المطلوب
func free_spot(p: Vector2, size: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = size
	q.shape = box
	q.collision_mask = 1
	for i in 48:
		var at := p + Vector2.from_angle(i * 2.4) * (i * 0.9)
		var h := BiomeWorld.h_at(at.x, at.y)
		q.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, h + size.y * 0.5 + 0.35, at.y))
		var roof := PhysicsRayQueryParameters3D.create(Vector3(at.x, h + 60.0, at.y), Vector3(at.x, h + 1.0, at.y), 1)
		if space.intersect_shape(q, 1).is_empty() and space.intersect_ray(roof).is_empty():
			return Vector3(at.x, h, at.y)
	return Vector3(p.x, BiomeWorld.h_at(p.x, p.y), p.y)

func _place() -> void:
	_placed = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 2611
	for h: Vector2 in HUBS:
		var i := 0
		for kind: String in KINDS:
			var at := free_spot(centre + h + Vector2.from_angle(i * TAU / 4.0 + rng.randf()) * rng.randf_range(20.0, 34.0), Vector3(5.0, 3.0, 5.0))
			var n := _build(kind)
			add_child(n)
			n.position = at
			n.rotation.y = rng.randf() * TAU
			spots.append([kind, at, n])
			i += 1
	_courier = free_spot(centre + HUBS[0] + Vector2(12, 9), Vector3(1.6, 2.6, 1.6))
	var carrier := BossRig.make("lantern", 0.55)
	add_child(carrier)
	carrier.position = _courier
	cases = Cases.new()
	add_child(cases)
	cases.setup(self)
	war = Campaign.new()
	add_child(war)
	war.setup(self)
	side = Quests.new()
	add_child(side)
	side.setup(self)
	if not progress.intro_seen:
		_prologue(0)

func _prologue(i: int) -> void:
	if i >= Factions.PROLOGUE.size():
		progress.intro_seen = true
		progress.save()
		return
	dialog(Factions.PROLOGUE[i], [["التالي", func(): _prologue(i + 1)], ["تخطَّ المقدمة", func(): _prologue(99)]])

## لوحة حوار مؤطرة: نص وخيارات [العنوان، ما يُنفَّذ]
func dialog(text: String, opts: Array, seconds := 0.0) -> void:
	_timer = seconds
	_talk_at = Vector3.INF
	for c in _talk.get_children():
		_talk.remove_child(c)
		c.queue_free()
	var font: Font = load("res://font.ttf")
	var gold := Color(0.95, 0.78, 0.42)
	var idle := Color(0.93, 0.93, 0.95, 0.85)
	var line := Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_anchor(line, 0.18, 0.78, 0.82, 0.97)
	_float_text(line, font, 17, Color(0.97, 0.95, 0.9))
	_talk.add_child(line)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_anchor(v, 0.04, 0.34, 0.42, 0.66)
	_talk.add_child(v)
	for i in opts.size():
		var o: Array = opts[i]
		var b := Button.new()
		b.text = ("◆  " if i == 0 else "") + str(o[0])
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 52)
		_float_text(b, font, 22, gold if i == 0 else idle)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.add_theme_color_override("font_hover_color", gold)
		b.add_theme_color_override("font_pressed_color", gold)
		b.pressed.connect(func():
			if v.has_meta("done"):
				return
			v.set_meta("done", true)
			for other in v.get_children():
				if other != b:
					(other as CanvasItem).create_tween().tween_property(other, "modulate:a", 0.0, 0.15)
			await get_tree().create_timer(0.3, true, false, true).timeout
			if not is_instance_valid(v) or v.get_parent() != _talk:
				return
			_talk.visible = false
			if (o[1] as Callable).is_valid():
				(o[1] as Callable).call())
		v.add_child(b)
	_talk.visible = true
	_talk.modulate.a = 0.0
	_talk.create_tween().tween_property(_talk, "modulate:a", 1.0, 0.25)

static func _anchor(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b

# ظل خفيف يبقي النص مقروءًا فوق أي إضاءة
static func _float_text(c: Control, font: Font, size: int, col: Color) -> void:
	c.add_theme_font_override("font", font)
	c.add_theme_font_size_override("font_size", size)
	c.add_theme_color_override("font_color", col)
	c.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	c.add_theme_constant_override("outline_size", 8)

# materials مولَّدة بالكود: لا تعتمد على ملفات قد تغيب من البناء
var _mats := {}
func grain(base: Color, rough: float, scale: Vector3) -> StandardMaterial3D:
	var key := "%s%s" % [base, scale]
	if not _mats.has(key):
		var noise := FastNoiseLite.new()
		noise.frequency = 0.04
		var tex := NoiseTexture2D.new()
		tex.seamless = true
		tex.noise = noise
		var ramp := Gradient.new()
		ramp.set_color(0, base.darkened(0.45))
		ramp.set_color(1, base.lightened(0.15))
		tex.color_ramp = ramp
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.roughness = rough
		m.uv1_triplanar = true
		m.uv1_scale = scale
		_mats[key] = m
	return _mats[key]

# بدن قارب مقلوب: مقاطع متتالية تضيق عند الطرفين
func _hull() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(i: int, j: int) -> Vector3:
		var t := i / 16.0 * 2.0 - 1.0
		var w := 1.05 * pow(maxf(0.0, 1.0 - pow(absf(t), 2.4)), 0.7) + 0.04
		var a := PI * j / 12.0
		return Vector3(-cos(a) * w, pow(sin(a), 0.8) * w * 0.95 + 0.12, t * 2.4)
	for i in 16:
		for j in 12:
			var q := [ring.call(i, j), ring.call(i + 1, j), ring.call(i + 1, j + 1), ring.call(i, j + 1)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[k])
	st.generate_normals()
	return st.commit()
func _mm(to: Node3D, mesh: Mesh, at: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	mi.visibility_range_end = 160.0
	to.add_child(mi)
	return mi

func _box(to: Node3D, size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = size
	_mm(to, b, at, mat, rot)

func _cyl(r_top: float, r: float, h: float, sides := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	return c

func _build(kind: String) -> Node3D:
	var n := Node3D.new()
	var wood := grain(Color(0.42, 0.26, 0.13), 0.8, Vector3(3.0, 0.25, 3.0))
	var cloth := grain(Color(0.55, 0.4, 0.27), 1.0, Vector3(1.6, 1.6, 1.6))
	var wall := grain(Color(0.72, 0.58, 0.4), 0.95, Vector3(0.5, 0.5, 0.5))
	if kind == "hay":
		var straw := Combat._mat(Color(0.72, 0.55, 0.2), 0.0, 1.0)
		var s := SphereMesh.new()
		s.radius = 1.5
		s.height = 2.6
		_mm(n, s, Vector3(0, 0.55, 0), straw)
		var blade := BoxMesh.new()
		blade.size = Vector3(0.035, 0.7, 0.012)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = blade
		mm.instance_count = 520
		for i in 520:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1)).normalized()
			var b := Basis.from_euler(Vector3(rng.randf_range(-1.3, 1.3), rng.randf() * TAU, rng.randf_range(-1.3, 1.3)))
			mm.set_instance_transform(i, Transform3D(b, Vector3(0, 0.55, 0) + d * Vector3(1.55, 1.35, 1.55)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Combat._mat(Color(0.86, 0.69, 0.28), 0.0, 1.0)
		mi.visibility_range_end = 80.0
		n.add_child(mi)
	elif kind == "cart":
		_box(n, Vector3(1.8, 0.14, 3.0), Vector3(0, 0.85, 0), wood)
		for x: float in [-0.92, 0.92]:
			_box(n, Vector3(0.1, 0.55, 3.0), Vector3(x, 1.15, 0), wood)
			for z: float in [-0.95, 0.95]:
				_mm(n, _cyl(0.55, 0.55, 0.14, 20), Vector3(x * 1.12, 0.55, z), wood, Vector3(0, 0, PI / 2))
				_mm(n, _cyl(0.14, 0.14, 0.2, 10), Vector3(x * 1.16, 0.55, z), Combat._mat(Color(0.2, 0.18, 0.16), 0.8, 0.4), Vector3(0, 0, PI / 2))
			_box(n, Vector3(0.09, 0.09, 1.5), Vector3(x * 0.55, 0.78, 2.15), wood, Vector3(0.18, 0, 0))
		for k in 7: # غطاء قماشي مقوس
			var a := PI * (k + 0.5) / 7.0
			_box(n, Vector3(0.46, 0.05, 2.7), Vector3(-cos(a) * 0.93, 1.38 + sin(a) * 0.78, 0), cloth, Vector3(0, 0, PI / 2 - a))
	elif kind == "house":
		for x: float in [-1.9, 1.9]:
			_box(n, Vector3(0.3, 2.7, 3.8), Vector3(x, 1.35, 0), wall)
		_box(n, Vector3(4.1, 2.7, 0.3), Vector3(0, 1.35, -1.9), wall)
		for x: float in [-1.35, 1.35]:
			_box(n, Vector3(1.4, 2.7, 0.3), Vector3(x, 1.35, 1.9), wall)
		_box(n, Vector3(1.3, 0.5, 0.3), Vector3(0, 2.45, 1.9), wood)
		_box(n, Vector3(4.5, 0.22, 4.3), Vector3(0, 2.8, 0), wall)
		for k in 6:
			_mm(n, _cyl(0.09, 0.09, 4.7, 8), Vector3(-1.9 + k * 0.76, 2.62, 0), wood, Vector3(PI / 2, 0, 0))
		_box(n, Vector3(1.2, 1.9, 0.06), Vector3(0, 1.2, 1.82), cloth)
	else: # قارب مقلوب على دعامتين
		var both := wood.duplicate() as StandardMaterial3D
		both.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mm(n, _hull(), Vector3.ZERO, both)
		_box(n, Vector3(0.1, 0.12, 4.0), Vector3(0, 1.14, 0), wood)
		for z: float in [-1.3, 1.3]:
			_box(n, Vector3(1.9, 0.3, 0.3), Vector3(0, 0.15, z), wall)
	return n

func _machine(at: Vector3, col: Color) -> Node3D:
	var n := Node3D.new()
	var metal := Combat._mat(Color(0.35, 0.28, 0.16), 0.9, 0.35)
	_mm(n, _cyl(0.35, 0.55, 0.3), Vector3(0, 0.15, 0), metal)
	_mm(n, _cyl(0.12, 0.16, 1.7, 8), Vector3(0, 1.1, 0), metal)
	var t := TorusMesh.new()
	t.inner_radius = 0.32
	t.outer_radius = 0.45
	_mm(n, t, Vector3(0, 2.25, 0), metal, Vector3(PI / 2, 0, 0))
	var s := SphereMesh.new()
	s.radius = 0.22
	s.height = 0.44
	_mm(n, s, Vector3(0, 2.25, 0), Combat._mat(col, 0.0, 0.3, 3.0))
	add_child(n)
	n.position = at
	return n

func mm(to: Node3D, mesh: Mesh, at: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	_mm(to, mesh, at, mat, rot)

func cyl(r_top: float, r: float, h: float, sides := 16) -> CylinderMesh:
	return _cyl(r_top, r, h, sides)

# ——— اللعب ———
func _process(dt: float) -> void:
	if main == null or main.get("combat") == null or main.pl == null:
		return
	if not _placed:
		if Engine.get_physics_frames() > 20:
			_place()
		return
	var combat: Combat = main.combat
	var alert: Alert = combat.alert
	var me: Vector3 = main.pl.global_position
	if alert.level > _level: # كل ترقٍّ للخطر ينشر منارة بلاغ
		var a := randf() * TAU
		var p := Vector2(me.x, me.z) + Vector2.from_angle(a) * 24.0
		notices.append(_machine(Vector3(p.x, BiomeWorld.h_at(p.x, p.y), p.y), Color(1.0, 0.2, 0.08)))
		progress.toast("منارة بلاغ", "انزعها خفيةً لتهدأ المطاردة")
		progress.trust_add(region(), -4 * alert.level)
	_level = alert.level
	for n in notices:
		n.rotation.y += dt
	_near = -1
	_act = ""
	if hidden >= 0:
		var s: Array = spots[hidden]
		_act = "leave"
		if me.distance_to(s[1]) > 4.0 or alert.found:
			_leave(false)
		else:
			alert.blind_t = maxf(alert.blind_t, 0.2)
			alert.sus = 0.0
			alert._quiet += dt * 3.0 # المطاردة تبرد أسرع داخل المخبأ
			var close: bool = _seen_entry and combat.units.any(func(u): return (u["n"] as Node3D).position.distance_to(s[1]) < 8.0)
			_inspect = maxf(0.0, _inspect + (dt if close else -dt * 2.0))
			if _inspect >= _patience(s[0]):
				_leave(false)
				alert.blind_t = 0.0
				alert.expose()
				main._say("فُتّش المخبأ!")
	else:
		for i in spots.size():
			if me.distance_to(spots[i][1]) < 3.2:
				_near = i
				_act = "hide"
		for i in notices.size():
			if me.distance_to(notices[i].position) < 3.0:
				_near = i
				_act = "notice"
		if me.distance_to(_courier) < 3.5:
			_act = "talk"
		_case_label = cases.near(me)
		if _case_label != "":
			_act = "case"
		var w := war.near(me)
		if w != "":
			_act = "war"
			_case_label = w
		var q := side.near(me)
		if q != "" and w == "" and _act != "case" and _act != "talk":
			_act = "side"
			_case_label = q
		for i in spots.size():
			if me.distance_to(spots[i][1]) < 8.0:
				Notify.hideout(spots[i][0])
	# الحوار يُقطع عند المطاردة المنسّقة، وصمت الاستجواب له ثمن
	if _talk.visible and alert.level >= 3 and _timer > 0.0:
		_talk.visible = false
		_timer = 0.0
	elif _talk.visible and _timer > 0.0:
		_timer -= dt
		if _timer <= 0.0:
			_talk.visible = false
			progress.toast("سكتَّ طويلًا", "انكمش الشاهد وأغلق فمه")
	if _talk.visible and _talk_at == Vector3.INF:
		_talk_at = me
	if _talk.visible and me.distance_to(_talk_at) > 6.0: # ابتعد عمّن يحدّثه
		_talk.visible = false
	_ui.queue_redraw()

func _patience(kind: String) -> float:
	var weak: bool = Factions.LIST[region()]["weak"] == kind
	return float(KINDS[kind][1]) * (1.0 + 0.2 * progress.perk("hide")) * (1.6 if weak else 1.0)

func region() -> int:
	var p: Vector3 = main.pl.global_position
	return Progress.region_of(Vector2(p.x, p.z) - centre)

func _leave(clean: bool) -> void:
	hidden = -1
	_inspect = 0.0
	main.pl.visible = true
	if main.mech != null:
		main.mech.visible = true
	if clean and _seen_entry:
		_seen_entry = false
		progress.add(int(40 * progress.xp_mult()), 10)
		progress.trust_add(region(), 3)
		progress.toast("هروب نظيف", "أفلتَّ من المطاردة")
		progress.earn("AID_SUPPLY")
		progress.flags["clean"] = true

func act() -> void:
	var alert: Alert = main.combat.alert
	if _act == "hide":
		_seen_entry = alert.level > 0 or alert.sus > 0.4
		hidden = _near
		alert.found = false
		alert.sus = 0.0
		main.pl.visible = false
		if main.mech != null:
			main.mech.visible = false
	elif _act == "leave":
		_leave(true)
	elif _act == "notice":
		var n: Node3D = notices.pop_at(_near)
		React.ring(self, n.position + Vector3.UP, 3.0, Color(1.0, 0.5, 0.2, 0.9), 0.5)
		n.queue_free()
		alert.level = maxi(0, alert.level - 1)
		_level = alert.level
		progress.add(int(25 * progress.xp_mult()), 15)
		progress.trust_add(region(), 6)
		progress.toast("نُزع البلاغ", "ثقة المنطقة +6")
	elif _act == "case":
		cases.use()
	elif _act == "side":
		side.use()
	elif _act == "war":
		war.use()
	elif _act == "talk":
		_say_courier("start")

# ——— المرسال: محاورة بخيارات تتبع ثقة المنطقة ومرحلة المطاردة ———
func _say_courier(node: String) -> void:
	var trust := progress.trust_of(0)
	var lv: int = main.combat.alert.level
	var text := ""
	var opts: Array = []
	if node == "start":
		if lv >= 2:
			text = "المرسال: الأبراج تبحث عنك. لا تُطل الوقوف هنا."
			opts = [["أين أختبئ؟", "hide"], ["أمضي", ""]]
		elif trust >= 40:
			text = "المرسال: أهلًا بصاحب الورشة. أعمدة الماء تعمل بفضلك."
			opts = [["ما الأخبار؟", "news"], ["أين أختبئ؟", "hide"], ["أمضي", ""]]
		else:
			text = "المرسال: تروسي صدئة، وذاكرتي قصيرة مع الغرباء."
			opts = [["أحتاج معلومة (60 عملة)", "buy"], ["أين أختبئ؟", "hide"], ["أمضي", ""]]
		if lv < 3: # في أعلى الخطر يُغلق الشراء الميداني
			opts.insert(opts.size() - 1, ["إمداد (40 دراهم)", "aid"])
		if progress.cases.size() == 3 and not progress.flags.has("chapter") and lv < 2:
			opts.insert(0, ["نداء المدينة القديمة", "call"])
		if not progress.flags.has("aid_done") and lv < 4:
			opts.insert(0, ["أخرج القافلة (1 إمداد)", "convoy"])
		if war.rank() >= 3 and war.ops_done() and progress.flags.has("chapter") and not progress.flags.has("zero"):
			opts.insert(0, ["ساعة الصفر", "zero"])
	elif node == "aid":
		if progress.pay({"DRH": 40}):
			progress.earn("AID_SUPPLY")
			text = "المرسال: صندوق ماء ودواء. وصّله حيث يلزم."
		else:
			text = "المرسال: خزانتك لا تكفي."
		opts = [["حسنًا", ""]]
	elif node == "convoy":
		if progress.pay({"AID_SUPPLY": 1}):
			progress.flags["aid_done"] = true
			progress.trust_add(0, 10)
			text = "المرسال: خرجت القافلة من القناة الخلفية سالمة."
		else:
			text = "المرسال: لا إمداد عندك."
		opts = [["حسنًا", ""]]
	elif node == "zero":
		war.zero_hour()
		return
	elif node == "call":
		_chapter(0)
		return
	elif node == "hide":
		text = "المرسال: المخزن أطول المخابئ صبرًا على التفتيش، ثم القارب، ثم العربة. القش للحظة عابرة."
		opts = [["فهمت", ""]]
	elif node == "buy" and progress.coins < 60:
		text = "المرسال: خزانتك لا تكفي."
		opts = [["لاحقًا", ""]]
	else:
		if node == "buy":
			progress.coins -= 60
			progress.trust_add(0, 5)
		var next := ""
		for i in range(1, Progress.REGIONS.size()):
			if not progress.open_regions.has(i):
				next = "%s: %s" % [Progress.REGIONS[i]["name"], progress.missing(i) if progress.missing(i) != "" else "جاهزة للفتح من الخريطة"]
				break
		text = "المرسال: " + (next if next != "" else "الطرق كلها مفتوحة أمامك.")
		opts = [["شكرًا", ""]]
	var out: Array = []
	for o: Array in opts:
		out.append([o[0], Callable() if o[1] == "" else func(): _say_courier(o[1])])
	dialog(text, out)

# ——— الفصل الانتقالي «نداء المدينة القديمة»: المفاتيح، الخلية النائمة، السور، الذروة ———
func _chapter(step: int) -> void:
	var p := progress
	var leave := ["لاحقًا", Callable()]
	if step == 0:
		var trusted := 0
		for i in Progress.REGIONS.size():
			trusted += 1 if p.trust_of(i) >= 10 else 0
		var keys := {"PROOF_DOC": 3, "HEX_VALVE": 2}
		if not p.can(keys) or trusted < 2:
			dialog("مفاتيح العبور: %s، وثقة 10 في قطاعين (%d/2)." % [Progress.cost_text(keys), trusted], [leave])
			return
		dialog("مفاتيح العبور جاهزة. تسليمها يُصدر «البيان الجامع».", [["سلّم المفاتيح", func():
			if p.pay(keys):
				_chapter(1)], leave])
	elif step == 1:
		var check := {"SHADOW_THREAD": 1, "SCH_SEAL": 1}
		var opts: Array = []
		if p.can(check):
			opts.append(["طابق التوقيع بهدوء (%s)" % Progress.cost_text(check), func():
				p.pay(check)
				_chapter(2)])
		opts.append(["واجه المشتبه علنًا (تنخفض الثقة)", func():
			p.trust_add(5, -10)
			_chapter(2)])
		dialog("رسالة مشفرة: عميل مزدوج يحمل نسخة محرّفة من البيان.", opts)
	elif step == 2:
		var opts: Array = [["تسلل مع دخان التفريغ", func(): _chapter(3)]]
		if p.can({"AID_SUPPLY": 1}):
			opts.append(["هدّئ العمال ليفتحوا باب الصيانة (1 إمداد)", func():
				p.pay({"AID_SUPPLY": 1})
				_chapter(3)])
		opts.append(["اقتحم القواطع (استنفار)", func():
			main.combat.alert.expose()
			main.combat.alert.level = 3
			_chapter(3)])
		dialog("السور الحراري للمجمّع السداسي: من أين تدخل؟", opts)
	else:
		var end := func(flag: String):
			p.flags["chapter"] = flag
			p.save()
			if flag == "workers_evacuated":
				p.earn("AID_SUPPLY", 2)
				p.earn("HEX_VALVE")
			elif flag == "hub_supply_crippled":
				p.trust_add(0, -10)
			p.toast("اكتمل الفصل", "التالي: ساعة الصفر")
			Comms.say("captain", "سُجّل قرارك. استعد لساعة الصفر.")
		dialog("قبل ساعة الصفر:", [["أعلن الحقيقة وثبّت سجل الختم", func(): end.call("grand_statement_broadcast")],
			["فرّغ الضغط وأخرج العمال بصمت", func(): end.call("workers_evacuated")],
			["عطّل إمداد المحور (مجازفة)", func(): end.call("hub_supply_crippled")]])

func _input(ev: InputEvent) -> void:
	if _act == "" or _talk.visible or (main.mapui != null and main.mapui.open):
		return
	var tap: bool = (ev is InputEventScreenTouch and ev.pressed and _rect.has_point(ev.position)) or (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_H)
	if ev is InputEventMouseButton and ev.pressed and _rect.has_point(ev.position) and not DisplayServer.is_touchscreen_available():
		tap = true
	if tap:
		get_viewport().set_input_as_handled()
		act()

func _paint() -> void:
	var f: Font = load("res://font.ttf")
	var s := _ui.size
	var alert: Alert = main.combat.alert
	if alert.level > 0 or alert.sus > 0.35:
		var stage := 1 if alert.level == 0 else alert.level + 1
		Hud.text(_ui, f, Vector2(s.x * 0.5 - 150, 128), STAGES[stage], 300, 17, Color(1.0, 0.55, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	if _act != "" and not _talk.visible:
		var label: String = {"leave": "اخرج من المخبأ", "notice": "انزع المنارة", "talk": "حاور المرسال", "case": _case_label, "war": _case_label, "side": _case_label}.get(_act, "")
		if _act == "hide":
			label = "اختبئ في " + str(KINDS[spots[_near][0]][0])
		_rect = Rect2(s.x * 0.5 - 130, s.y * 0.68, 260, 56)
		Hud.panel(_ui, _rect, 0.95)
		Hud.text(_ui, f, _rect.position + Vector2(10, 36), label, 240, 20, Color(1, 0.9, 0.62), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_rect = Rect2()
	if hidden >= 0: # إطار معتم وعدّاد التفتيش
		for k in 8:
			_ui.draw_rect(Rect2(Vector2.ONE * k * 14.0, s - Vector2.ONE * k * 28.0), Color(0, 0, 0, 0.42 - k * 0.045), false, 16.0)
		if _inspect > 0.0:
			var r := _inspect / _patience(spots[hidden][0])
			_ui.draw_arc(s * 0.5, 54.0, -PI / 2, -PI / 2 + TAU * r, 48, Color(1.0, 0.3, 0.15), 8.0, true)
			Hud.text(_ui, f, s * 0.5 + Vector2(-100, 92), "تفتيش…", 200, 20, Color(1.0, 0.6, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
