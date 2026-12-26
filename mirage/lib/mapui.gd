class_name MapUI
extends CanvasLayer
## خريطة المهام: المناطق والمقرات وموضعك، واختيار مهمة يضع عمود ضوء للتوجّه، وإعداد الربط.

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
var _target := -1

func _ready() -> void:
	layer = 8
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
	var half := 640.0
	var k := minf(_map.size.x, _map.size.y) / (half * 2.0)
	var mid := _map.size * 0.5
	_map.draw_rect(Rect2(mid - Vector2.ONE * half * k, Vector2.ONE * half * 2.0 * k), Color(0.5, 0.4, 0.26))
	_map.draw_circle(mid + Highlands.AT * k, Highlands.R * k, Color(0.2, 0.42, 0.14))
	_map.draw_circle(mid + (Highlands.AT + Vector2(5, 40)) * k, 80.0 * k, Color(0.08, 0.3, 0.42))
	_map.draw_circle(mid + Karst.AT * k, 190.0 * k, Color(0.32, 0.4, 0.38))
	var f := ThemeDB.fallback_font
	for i in _places.size():
		var at: Vector2 = mid + (_places[i][1] as Vector2) * k
		_map.draw_circle(at, 8.0, Color(1.0, 0.8, 0.3) if i == _target else (Color(0.9, 0.25, 0.15) if i < 3 else Color.WHITE))
		_map.draw_string_outline(f, at + Vector2(-60, -12), _places[i][0], HORIZONTAL_ALIGNMENT_CENTER, 120, 16, 5, Color.BLACK)
		_map.draw_string(f, at + Vector2(-60, -12), _places[i][0], HORIZONTAL_ALIGNMENT_CENTER, 120, 16)
	if player != null:
		var p := mid + (Vector2(player.global_position.x, player.global_position.z) - centre) * k
		_map.draw_circle(p, 7.0, Color(0.2, 0.95, 0.9))
		_map.draw_arc(p, 12.0, 0, TAU, 24, Color(0.2, 0.95, 0.9), 2.0)
