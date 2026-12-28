class_name MapUI
extends CanvasLayer
## خريطة المهام: المناطق والمقرات وموضعك، واختيار مهمة يضع عمود ضوء للتوجّه، وإعداد الربط.

const HALF := 640.0

var centre := Vector2.ZERO
var player: Node3D
var link: Link
var board: Board
var _web: Control
var open := false
var _root: Control
var _map: Control
var _list: VBoxContainer
var _note: Label
var _beam: MeshInstance3D
var _places: Array = []
var _paper: TextureRect
var _shooting := false
var _target := -1

func _ready() -> void:
	layer = 40 # فوق لوحة المهمة
	_places = [["مقر الرمال", Combat.BASES[0]["at"]], ["مقر الغابة", Combat.BASES[1]["at"]], ["مقر الحديد", Combat.BASES[2]["at"]],
		["المرتفعات الخضراء", Highlands.AT], ["وادي الأعمدة", Karst.AT], ["المدينة", Vector2(-190, -70)], ["مُجَمِّع الطاقة", Combat.LAST["at"]]]
	link = Link.new()
	add_child(link)
	_root = ColorRect.new()
	_root.color = Color(0.03, 0.05, 0.07, 0.93)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 30
	row.offset_top = 24
	row.offset_right = -30
	row.offset_bottom = -24
	row.add_theme_constant_override("separation", 24)
	_root.add_child(row)
	_map = Control.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.draw.connect(_draw_map)
	_paper = TextureRect.new()
	_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paper.material = MapShot.material()
	_paper.show_behind_parent = true
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(_paper)
	row.add_child(_map)
	_web = Control.new()
	_web.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_web.visible = false
	_web.draw.connect(func(): board.paint(_web))
	row.add_child(_web)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, 0)
	row.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	_button("لوحة التحقيق / الخريطة", func():
		_web.visible = not _web.visible
		_map.visible = not _web.visible
		_web.queue_redraw())
	_title("المهام")
	for i in _places.size():
		_button(_places[i][0], func(): _pick(i))
	_title("الربط المساعد")
	var u := _field("https://...", link.url, false)
	var k := _field("المفتاح (لا يظهر)", "", true)
	_button("حفظ", func():
		_note.text = link.save(u.text, k.text)
		k.text = "")
	_button("مزامنة", func(): link.sync())
	_note = Label.new()
	_list.add_child(_note)
	_button("إغلاق الخريطة", toggle)
	link.synced.connect(func(ms: Array, note: String):
		_note.text = note + ("\n• " + "\n• ".join(PackedStringArray(ms)) if not ms.is_empty() else ""))

func _title(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color(0.95, 0.78, 0.35))
	_list.add_child(l)

func _button(t: String, on: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 46)
	b.pressed.connect(on)
	_list.add_child(b)

func _field(hint: String, value: String, secret: bool) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.text = value
	e.secret = secret
	_list.add_child(e)
	return e

func toggle() -> void:
	open = not open
	_root.visible = open
	if open and _paper.texture == null and not _shooting:
		_shooting = true
		_paper.texture = await MapShot.take(self, centre, HALF)
		_shooting = false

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

func _process(_dt: float) -> void:
	if open:
		_map.queue_redraw()

func _draw_map() -> void:
	var k := minf(_map.size.x, _map.size.y) / (HALF * 2.0)
	var mid := _map.size * 0.5
	var area := Rect2(mid - Vector2.ONE * HALF * k, Vector2.ONE * HALF * 2.0 * k)
	_paper.position = area.position
	_paper.size = area.size
	_map.draw_rect(area.grow(4.0), Color(0.93, 0.76, 0.40), false, 3.0)
	_map.draw_rect(area.grow(10.0), Color(0.93, 0.76, 0.40, 0.45), false, 1.5)
	var f: Font = load("res://font.ttf")
	for i in _places.size():
		var at: Vector2 = mid + (_places[i][1] as Vector2) * k
		var col := Color(1.0, 0.8, 0.3) if i == _target else (Color(0.62, 0.16, 0.09) if i < 3 else Color(0.11, 0.30, 0.34))
		_diamond(at, 11.0, Color(0.16, 0.09, 0.04))
		_diamond(at, 8.0, col)
		var up := 32.0 if i != 5 else -30.0 # «المدينة» تحت علامتها كي لا تغطي مقر الغابة
		Hud.panel(_map, Rect2(at.x - 58, at.y - up - 4, 116, 20), 0.92)
		Hud.text(_map, f, at + Vector2(-60, 11 - up), _places[i][0], 120, 14, Color(1, 0.95, 0.82), HORIZONTAL_ALIGNMENT_CENTER)
	if player != null:
		var p := mid + (Vector2(player.global_position.x, player.global_position.z) - centre) * k
		_diamond(p, 10.0, Color(0.2, 0.95, 0.9))
		_map.draw_arc(p, 15.0, 0, TAU, 32, Color(0.05, 0.25, 0.28), 2.5, true)

func _diamond(c: Vector2, r: float, col: Color) -> void:
	_map.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)
