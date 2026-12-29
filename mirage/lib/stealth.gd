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
var _talk: PanelContainer
var _act := "" # hide / leave / notice / talk
var _near := -1
var _rect := Rect2()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2611
	for h: Vector2 in HUBS:
		var i := 0
		for kind: String in KINDS:
			var p := centre + h + Vector2.from_angle(i * TAU / 4.0 + rng.randf()) * rng.randf_range(26.0, 40.0)
			var n := _build(kind)
			add_child(n)
			n.position = Vector3(p.x, BiomeWorld.h_at(p.x, p.y), p.y)
			n.rotation.y = rng.randf() * TAU
			spots.append([kind, n.position, n])
			i += 1
	var c := centre + HUBS[0] + Vector2(12, 9)
	_courier = Vector3(c.x, BiomeWorld.h_at(c.x, c.y), c.y)
	_machine(_courier, Color(0.25, 0.9, 0.85))
	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_paint)
	ui.add_child(_ui)
	_talk = PanelContainer.new()
	_talk.set_anchors_preset(Control.PRESET_CENTER)
	_talk.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_talk.grow_vertical = Control.GROW_DIRECTION_BOTH
	_talk.custom_minimum_size = Vector2(560, 0)
	_talk.visible = false
	var box := StyleBoxTexture.new()
	box.texture = load("res://assets/ui/panel.png")
	box.set_texture_margin_all(16)
	box.set_content_margin_all(22)
	_talk.add_theme_stylebox_override("panel", box)
	ui.add_child(_talk)

# ——— البناء ———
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
	var wood := MatLib.mat("fine_grained_wood", 0.8)
	var cloth := MatLib.mat("Fabric079", 0.6)
	var wall := MatLib.mat("damaged_plaster", 0.35)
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
		var hull := CapsuleMesh.new()
		hull.radius = 0.85
		hull.height = 4.4
		var mi := _mm(n, hull, Vector3(0, 0.55, 0), wood, Vector3(PI / 2, 0, 0))
		mi.scale = Vector3(1, 1, 0.75)
		_box(n, Vector3(0.1, 0.12, 4.0), Vector3(0, 1.22, 0), wood)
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

# ——— اللعب ———
func _process(dt: float) -> void:
	if main == null or main.get("combat") == null or main.pl == null:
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
			if _inspect >= float(KINDS[s[0]][1]) * (1.0 + 0.2 * progress.perk("hide")):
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
	if _talk.visible and me.distance_to(_courier) > 6.0:
		_talk.visible = false
	_ui.queue_redraw()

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
	elif _act == "talk":
		_say_courier("start")

# ——— المرسال: محاورة بخيارات تتبع ثقة المنطقة ومرحلة المطاردة ———
func _say_courier(node: String) -> void:
	for c in _talk.get_children():
		c.queue_free()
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
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", load("res://font.ttf"))
	l.add_theme_font_size_override("font_size", 20)
	v.add_child(l)
	for o: Array in opts:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_override("font", load("res://font.ttf"))
		b.pressed.connect(func():
			if o[1] == "":
				_talk.visible = false
			else:
				_say_courier(o[1]))
		v.add_child(b)
	_talk.add_child(v)
	_talk.visible = true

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
		var label: String = {"leave": "اخرج من المخبأ", "notice": "انزع المنارة", "talk": "حاور المرسال"}.get(_act, "")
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
			var r := _inspect / (float(KINDS[spots[hidden][0]][1]) * (1.0 + 0.2 * progress.perk("hide")))
			_ui.draw_arc(s * 0.5, 54.0, -PI / 2, -PI / 2 + TAU * r, 48, Color(1.0, 0.3, 0.15), 8.0, true)
			Hud.text(_ui, f, s * 0.5 + Vector2(-100, 92), "تفتيش…", 200, 20, Color(1.0, 0.6, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
