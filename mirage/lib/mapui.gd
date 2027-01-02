class_name MapUI
extends CanvasLayer
## شاشة الخريطة: تبويبات علوية، خريطة رقّية بست مناطق (المقفلة مضببة)، لوحة مهام مؤطرة، فتح بالشراء وانتقال سريع.

const HALF := 640.0
const GOLD := Color(0.95, 0.78, 0.38)
const TABS := ["الخريطة", "التحقيق", "القدرات", "الربط", "القيادة"]

var centre := Vector2.ZERO
var player: Node3D
var link: Link
var board: Board
var progress: Progress
var open := false
var tab := 0
var region := 0
var _root: Control
var _map: Control
var _web: Control
var _side: VBoxContainer
var _fx: Control
var _paper: TextureRect
var _fog: Control
var _noise: NoiseTexture2D
var _font: Font
var _note: Label
var _beam: MeshInstance3D
var _places: Array = []
var _shooting := false
var _target := -1
var _t := 0.0
var _unlock_t := 9.0
var _unlocked := -1
var _travelling := false
var _veil := 0.0

const FOG := """shader_type canvas_item;
uniform sampler2D n : repeat_enable, filter_linear_mipmap;
void fragment() {
	float a = texture(n, UV + vec2(TIME * .012, TIME * .007)).r;
	float b = texture(n, UV * 2.3 - vec2(TIME * .021, -TIME * .009)).r;
	float c = smoothstep(.25, .8, a * .65 + b * .35);
	COLOR = vec4(mix(vec3(.55, .45, .31), vec3(.93, .87, .72), c), COLOR.a * (.62 + .3 * c));
}"""

var _clouds: Array[Polygon2D] = []

func _ready() -> void:
	layer = 40 # فوق لوحة المهمة
	_font = load("res://font.ttf")
	_places = [["مقر الرمال", Combat.BASES[0]["at"]], ["مقر الغابة", Combat.BASES[1]["at"]], ["مقر الحديد", Combat.BASES[2]["at"]],
		["المرتفعات الخضراء", Highlands.AT], ["وادي الأعمدة", Karst.AT], ["المدينة", Vector2(-190, -70)], ["مُجَمِّع الطاقة", Combat.LAST["at"]]]
	progress = Progress.new()
	add_sibling.call_deferred(progress)
	var st := Stealth.new()
	st.main = get_parent()
	st.centre = centre
	st.progress = progress
	add_sibling.call_deferred(st)
	var cut := Cutscene.new()
	cut.main = get_parent()
	cut.st = st
	add_sibling.call_deferred(cut)
	var extra := Extra.new()
	extra.main = get_parent()
	extra.st = st
	add_sibling.call_deferred(extra)
	var pal := Palace.new()
	pal.main = get_parent()
	pal.st = st
	add_sibling.call_deferred(pal)
	link = Link.new()
	add_child(link)
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.012
	_noise = NoiseTexture2D.new()
	_noise.seamless = true
	_noise.noise = fnl

	_root = _layer(self, _draw_back)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	for i in TABS.size():
		var b := _button(TABS[i], func(): _show_tab(i), false)
		b.position = Vector2(30 + i * 156, 14)
		b.size = Vector2(148, 46)
		_root.add_child(b)

	_map = _layer(_root, _draw_frame)
	_paper = TextureRect.new()
	_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paper.material = MapShot.material()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(_paper)
	var sh := Shader.new()
	sh.code = FOG
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("n", _noise)
	for i in Progress.REGIONS.size():
		var pg := Polygon2D.new()
		pg.material = sm
		_map.add_child(pg)
		_clouds.append(pg)
	_fog = _layer(_map, _draw_regions)
	_fog.clip_contents = false
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.gui_input.connect(_map_input)
	_web = _layer(_root, func(): board.paint(_web))
	_web.mouse_filter = Control.MOUSE_FILTER_STOP
	_web.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and board.touch(ev.position):
			_web.queue_redraw())

	var scroll := ScrollContainer.new()
	scroll.anchor_left = 1.0
	scroll.anchor_right = 1.0
	scroll.anchor_bottom = 1.0
	scroll.offset_left = -350
	scroll.offset_right = -34
	scroll.offset_top = 96
	scroll.offset_bottom = -40
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(scroll)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 8)
	scroll.add_child(_side)
	_fx = _layer(self, _draw_fx)
	link.synced.connect(func(ms: Array, note: String):
		if is_instance_valid(_note):
			_note.text = note + ("\n• " + "\n• ".join(PackedStringArray(ms)) if not ms.is_empty() else ""))

func _layer(to: Node, painter: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(painter)
	to.add_child(c)
	return c

func _button(t: String, on: Callable, add := true) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_override("font", _font)
	b.add_theme_color_override("font_color", Color(0.98, 0.9, 0.7))
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.47))
	for s: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxTexture.new()
		box.texture = load("res://assets/ui/panel.png")
		box.set_texture_margin_all(16)
		box.set_content_margin_all(8)
		box.modulate_color = Color(1.5, 1.2, 0.6) if s in ["hover", "pressed"] else (Color(0.6, 0.6, 0.6) if s == "disabled" else Color.WHITE)
		b.add_theme_stylebox_override(s, box)
	b.pressed.connect(on)
	if add:
		_side.add_child(b)
	return b

func _label(t: String, size: int, col := GOLD) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	_side.add_child(l)
	return l

func _show_tab(i: int) -> void:
	tab = i
	_map.visible = i == 0
	_web.visible = i == 1
	_web.queue_redraw()
	_fill()

# خريطة القيادة: رتبتك، ثم ثلاثة أوامر للقطاع المحدد
func _command() -> void:
	var st: Stealth = null
	for c in get_parent().get_children():
		if c is Stealth:
			st = c
	if st == null or st.war == null:
		return
	_label(st.war.rank_line(), 17)
	if st.war.rank() < 3:
		return
	var sector := clampi(region, 0, Progress.REGIONS.size() - 1)
	_label("%s — ثقة %d" % [Progress.REGIONS[sector]["name"], progress.trust_of(sector)], 20)
	for i in Campaign.ORDERS.size():
		var o: Array = Campaign.ORDERS[i]
		_button("%s (%s)" % [o[0], Progress.cost_text(o[1])], func():
			st.war.order(sector, i)
			_fill()).disabled = not progress.can(o[1])

func _fill() -> void:
	for c in _side.get_children():
		c.queue_free()
	_label("الخبرة %d/%d — المستوى %d — %d عملة" % [progress.xp, Progress.need(progress.level), progress.level, progress.coins], 15, Color.WHITE)
	_label(progress.wallet_line(), 13, Color(1.0, 0.85, 0.5))
	if tab == 4:
		_command()
	elif tab == 3:
		_label("الربط المساعد", 22)
		var u := _field("https://...", link.url, false)
		var k := _field("المفتاح (لا يظهر)", "", true)
		_button("حفظ", func():
			_note.text = link.save(u.text, k.text)
			k.text = "")
		_button("مزامنة", func(): link.sync())
		_note = _label("", 14, Color.WHITE)
	elif tab == 2:
		if progress.pending() > 0:
			_label("اختيار تكتيكي (%d)" % progress.pending(), 22)
			for id: String in progress.offer():
				_button(Progress.PERKS[id], func():
					progress.pick(id)
					_fill())
		_label("جوائز المستويات", 22)
		for l in range(1, 31):
			_label(("✓ " if l <= progress.level else "🔒 ") + "%d — %s" % [l, Progress.BADGES[l]], 16, GOLD if l <= progress.level else Color(0.6, 0.55, 0.47))
	else:
		var r: Dictionary = Progress.REGIONS[region]
		var has := progress.open_regions.has(region)
		_label(r["name"], 24)
		_label("ثقة المنطقة %d/100" % progress.trust_of(region), 15, Color(0.45, 0.9, 0.85))
		if has:
			_button("انتقال سريع", func(): _travel(region))
		else:
			var miss := progress.missing(region)
			_label(miss if miss != "" else "جاهزة للفتح", 16, Color.WHITE)
			_button("فتح المنطقة — %d عملة" % progress.price(region), _unlock).disabled = miss != ""
		_label("المهام", 22)
		for i in _places.size():
			if Progress.region_of(_places[i][1]) == region:
				var b := _button(("" if has else "🔒 ") + str(_places[i][0]), func(): _pick(i))
				b.disabled = not has
	_button("إغلاق", toggle)

func _field(hint: String, value: String, secret: bool) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.text = value
	e.secret = secret
	_side.add_child(e)
	return e

func toggle() -> void:
	open = not open
	_root.visible = open
	if not open:
		return
	if player != null:
		region = Progress.region_of(Vector2(player.global_position.x, player.global_position.z) - centre)
	_show_tab(0)
	if _paper.texture == null and not _shooting:
		_shooting = true
		_paper.texture = await MapShot.take(self, centre, HALF)
		_shooting = false

func _area() -> Rect2:
	var room := Vector2(_root.size.x - 420, _root.size.y - 130)
	var s := minf(room.x, room.y)
	return Rect2(Vector2(30 + (room.x - s) * 0.5, 84 + (room.y - s) * 0.5), Vector2(s, s))

func _screen(p: Vector2) -> Vector2:
	var a := _area()
	return a.get_center() + p * a.size.x / (HALF * 2.0)

## خلية فورونوي للمنطقة: مربع الخريطة مقصوصًا بمنصفات المسافة
func _cell(i: int) -> PackedVector2Array:
	var poly := PackedVector2Array([Vector2(-HALF, -HALF), Vector2(HALF, -HALF), Vector2(HALF, HALF), Vector2(-HALF, HALF)])
	var a: Vector2 = Progress.REGIONS[i]["at"]
	for j in Progress.REGIONS.size():
		if j == i:
			continue
		var b: Vector2 = Progress.REGIONS[j]["at"]
		var m := (a + b) * 0.5
		var n := (a - b).normalized() * 4000.0
		var side := n.orthogonal()
		var cut := Geometry2D.intersect_polygons(poly, PackedVector2Array([m + side, m + side + n, m - side + n, m - side]))
		if not cut.is_empty():
			poly = cut[0]
	return poly

func _map_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var a := _area()
		if a.has_point(ev.position):
			region = Progress.region_of((ev.position - a.get_center()) * HALF * 2.0 / a.size.x)
			_fill()

func _draw_back() -> void:
	var s := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, s), Color(0.72, 0.62, 0.44) if tab == 0 else Color(0.11, 0.08, 0.06))
	_root.draw_texture_rect(_noise, Rect2(Vector2.ZERO, s), false, Color(0.35, 0.22, 0.10, 0.22))
	for c: Vector2 in [Vector2(0, s.y), Vector2(s.x * 0.62, 0), s * 0.5]: # زخارف نجمية باهتة
		for r: float in [90.0, 130.0, 170.0]:
			var star := PackedVector2Array()
			for k in 17:
				star.append(c + Vector2.from_angle(k * TAU / 16.0) * r * (1.0 if k % 2 == 0 else 0.82))
			_root.draw_polyline(star, Color(0.55, 0.38, 0.16, 0.18), 1.5, true)
	for k in 30: # شرر
		var p := Vector2(fmod(k * 137.5 + _t * 8.0, s.x), s.y - fmod(k * 83.0 + _t * (14.0 + k % 5 * 5.0), s.y))
		_root.draw_circle(p, 1.6, Color(1.0, 0.75, 0.3, 0.5))
	_root.draw_rect(Rect2(0, 0, s.x, 72), Color(0.09, 0.06, 0.04, 0.95))
	_root.draw_line(Vector2(0, 72), Vector2(s.x, 72), GOLD, 2.0)
	_root.draw_rect(Rect2(33 + tab * 156, 62, 142, 5), Color(1.0, 0.3, 0.18))
	Hud.text(_root, _font, Vector2(s.x - 450, 46), "أسرار الساعة الميكانيكية", 390, 24, GOLD)
	_diamond(_root, Vector2(s.x - 36, 37), 13.0, GOLD)
	_diamond(_root, Vector2(s.x - 36, 37), 6.0, Color(0.1, 0.35, 0.4))
	Hud.panel(_root, Rect2(s.x - 368, 82, 352, s.y - 106), 0.97)
	Hud.text(_root, _font, Vector2(30, s.y - 14), "المس منطقة للتحديد  •  اختر مهمة لإظهار عمود الضوء" if tab == 0 else "المس ختمًا لقراءة ملفه", 500, 15, Color(1, 0.93, 0.75), HORIZONTAL_ALIGNMENT_LEFT)

func _draw_frame() -> void:
	var a := _area()
	_paper.position = a.position
	_paper.size = a.size
	var torn := PackedVector2Array() # حافة ورق ممزق
	var g := a.grow(14.0)
	var corners := [g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]
	for c in 4:
		for k in 40:
			var p: Vector2 = (corners[c] as Vector2).lerp(corners[(c + 1) % 4], k / 40.0)
			torn.append(p + (p - g.get_center()).normalized() * (absf(sin((c * 40 + k) * 12.9)) * 6.0))
	_map.draw_colored_polygon(torn, Color(0.86, 0.76, 0.54))
	torn.append(torn[0])
	_map.draw_polyline(torn, Color(0.25, 0.15, 0.07), 2.5, true)

func _draw_regions() -> void:
	var a := _area()
	var k := a.size.x / (HALF * 2.0)
	for i in Progress.REGIONS.size():
		var poly := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in _cell(i):
			var q := a.get_center() + p * k
			poly.append(q)
			uv.append(q / 300.0 * 256.0)
		var haze := 0.0 if progress.open_regions.has(i) else 1.0
		if i == _unlocked and _unlock_t < 2.0:
			haze = 1.0 - _unlock_t / 2.0
		_clouds[i].polygon = poly
		_clouds[i].texture = _noise
		_clouds[i].uv = uv
		_clouds[i].color = Color(1, 1, 1, haze)
		poly.append(poly[0])
		_fog.draw_polyline(poly, Color(GOLD, 0.95) if i == region else Color(0.22, 0.13, 0.06, 0.8), 4.0 if i == region else 1.8, true)
	var home := _screen(Progress.REGIONS[0]["at"])
	for i in progress.open_regions: # طرق متوهجة بين المناطق المفتوحة
		if i != 0:
			var to := _screen(Progress.REGIONS[i]["at"])
			var bend := home.lerp(to, 0.5) + (to - home).orthogonal() * 0.15
			var road := PackedVector2Array()
			for j in 25:
				road.append(home.lerp(bend, j / 24.0).lerp(bend.lerp(to, j / 24.0), j / 24.0))
			_fog.draw_polyline(road, Color(1.0, 0.75, 0.25, 0.3), 9.0, true)
			_fog.draw_polyline(road, Color(1.0, 0.92, 0.6), 2.0, true)
			var t := fmod(_t * 0.3, 1.0)
			_diamond(_fog, road[int(t * 24.0)], 5.0, Color.WHITE)
	var rose := a.position + Vector2(48, a.size.y - 48) # بوصلة
	_fog.draw_arc(rose, 30.0, 0, TAU, 40, Color(0.25, 0.14, 0.06), 2.0, true)
	for j in 8:
		var d := Vector2.from_angle(j * TAU / 8.0 - PI / 2)
		var len := 38.0 if j % 2 == 0 else 22.0
		_fog.draw_colored_polygon(PackedVector2Array([rose + d * len, rose + d.orthogonal() * 5.0, rose - d.orthogonal() * 5.0]), Color(0.55, 0.14, 0.08) if j == 0 else Color(0.3, 0.18, 0.08))
	_fog.draw_circle(rose, 5.0, GOLD)
	Hud.text(_fog, _font, rose + Vector2(-20, -42), "ش", 40, 15, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	for i in _places.size():
		var at := _screen(_places[i][1])
		if not progress.open_regions.has(Progress.region_of(_places[i][1])):
			continue # لا تفاصيل داخل الضباب
		_diamond(_fog, at, 10.0, Color(0.16, 0.09, 0.04))
		_diamond(_fog, at, 7.0, GOLD if i == _target else (Color(0.62, 0.16, 0.09) if i < 3 else Color(0.11, 0.30, 0.34)))
		if i != 5: # اسم المدينة على لوحة المنطقة
			Hud.text(_fog, _font, at + Vector2(-60, 26), _places[i][0], 120, 12, Color(1, 0.95, 0.82), HORIZONTAL_ALIGNMENT_CENTER)
	for i in Progress.REGIONS.size():
		var at := _screen(Progress.REGIONS[i]["at"]) + Vector2(0, -26)
		var has := progress.open_regions.has(i)
		Hud.panel(_fog, Rect2(at.x - 66, at.y - 14, 132, 26), 0.95)
		_diamond(_fog, at + Vector2(-66, -1), 7.0, Color(0.2, 0.55, 0.75) if has else Color(0.7, 0.18, 0.1))
		Hud.text(_fog, _font, at + Vector2(-60, 5), ("" if has else "🔒 ") + str(Progress.REGIONS[i]["name"]), 120, 14, Color(1, 0.93, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	if player != null:
		var p := _screen(Vector2(player.global_position.x, player.global_position.z) - centre)
		_diamond(_fog, p, 10.0, Color(0.2, 0.95, 0.9))
		_fog.draw_arc(p, 14.0 + sin(_t * 4.0) * 3.0, 0, TAU, 32, Color(0.05, 0.25, 0.28), 2.5, true)

func _unlock() -> void:
	if progress.buy(region):
		_unlocked = region
		_unlock_t = 0.0
		_fill()

## أنيميشن فتح المنطقة (على الخريطة) وستارة الانتقال السريع
func _draw_fx() -> void:
	var s := _fx.size
	if open and _unlocked >= 0 and _unlock_t < 4.0:
		var at := _screen(Progress.REGIONS[_unlocked]["at"])
		var a := clampf(4.0 - _unlock_t, 0.0, 1.0)
		for k in 3:
			var t := _unlock_t - k * 0.25
			if t > 0.0 and t < 1.6:
				_fx.draw_arc(at, t * 190.0, 0, TAU, 64, Color(1.0, 0.82, 0.35, 1.0 - t / 1.6), 5.0, true)
		for k in 40:
			var d := Vector2.from_angle(k * 2.4) * (30.0 + _unlock_t * (50.0 + k % 7 * 22.0))
			_diamond(_fx, at + d + Vector2(0, _unlock_t * _unlock_t * 14.0), 3.5, Color(1.0, 0.8, 0.3, a))
		var w := 430.0 * ease(minf(1.0, _unlock_t * 1.6), 0.3)
		var c := Vector2(_area().get_center().x, s.y * 0.5)
		Hud.panel(_fx, Rect2(c.x - w * 0.5, c.y - 60, w, 120), 0.97 * a)
		Hud.text(_fx, _font, c + Vector2(-210, -18), "انفتحت: " + str(Progress.REGIONS[_unlocked]["name"]), 420, 28, Color(1.0, 0.85, 0.4, a), HORIZONTAL_ALIGNMENT_CENTER)
		Hud.text(_fx, _font, c + Vector2(-210, 26), "الجوائز: +150 XP  •  انتقال سريع  •  مهام المنطقة", 420, 17, Color(1, 0.95, 0.82, a), HORIZONTAL_ALIGNMENT_CENTER)
	if _veil > 0.0:
		_fx.draw_rect(Rect2(Vector2.ZERO, s), Color(0.06, 0.04, 0.02, _veil))
		var c := s * 0.5
		for k in 3: # تروس الساعة تدور أثناء الانتقال
			var r := 40.0 + k * 26.0
			var from := _t * (3.0 - k) * (-1.0 if k == 1 else 1.0)
			for j in 6:
				_fx.draw_arc(c, r, from + j * TAU / 6.0, from + j * TAU / 6.0 + 0.7, 8, Color(GOLD, _veil), 6.0, true)
		Hud.text(_fx, _font, c + Vector2(-200, 150), "الانتقال إلى " + str(Progress.REGIONS[region]["name"]), 400, 24, Color(1, 0.93, 0.75, _veil), HORIZONTAL_ALIGNMENT_CENTER)

func _travel(i: int) -> void:
	if _travelling or player == null:
		return
	_travelling = true
	await create_tween().tween_property(self, "_veil", 1.0, 0.45).finished
	var p: Vector2 = centre + Progress.REGIONS[i]["at"]
	player.global_position = Vector3(p.x, BiomeWorld.h_at(p.x, p.y) + 3.0, p.y)
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO
	toggle()
	await get_tree().create_timer(0.8).timeout
	await create_tween().tween_property(self, "_veil", 0.0, 0.6).finished
	_travelling = false

func _pick(i: int) -> void:
	_target = i
	if _beam == null:
		_beam = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.2
		c.bottom_radius = 1.2
		c.height = 160.0
		c.radial_segments = 10
		c.cap_top = false
		c.cap_bottom = false
		_beam.mesh = c
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1.0, 0.8, 0.3, 0.28)
		m.disable_fog = true
		_beam.material_override = m
		get_parent().add_child(_beam)
	var p: Vector2 = centre + _places[i][1]
	_beam.global_position = Vector3(p.x, BiomeWorld.h_at(p.x, p.y) + 80.0, p.y)
	toggle()

func _process(dt: float) -> void:
	_t += dt
	_unlock_t += dt
	if open:
		_root.queue_redraw()
		_map.queue_redraw()
		_fog.queue_redraw()
	_fx.queue_redraw()

func _diamond(on: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)
