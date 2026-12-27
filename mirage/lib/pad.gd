class_name Pad
extends RefCounted
## أزرار هجينة بخامات مخبوزة: زر محوري سياقي، أزرار مدارية، وعجلة أدوات بقطاعات.
## الخامات من tools/gen_buttons.py.

const TEAL := Color(0.36, 0.88, 0.82)
const GOLD := Color(0.93, 0.76, 0.40)
const TOOLS := [["guard", "صدّ"], ["smoke", "دخان"], ["focus", "تركيز"], ["scan", "رصد"], ["mode", "تحوّل"],
	["wpn", "سلاح"], ["take", "احمل/ارمِ"], ["use", "استعمل"], ["view", "منظور"], ["sky", "أجواء"]]
const REPEAT_MS := 180
const WHEEL_IN := 82.0
const WHEEL_OUT := 208.0
const WHEEL_MID := 146.0
const ICONS := ["slash", "stealth", "ctx", "dash", "jump", "grap", "fire", "more", "close", "map", "guard",
	"smoke", "focus", "scan", "mode", "wpn", "take", "use", "view", "sky"]

var open := false
var t := 0.0 # تقدّم فتح العجلة 0..1
var held := {} # المفتاح -> true ما دام الإصبع عليه
var _last := {}
var _tween: Tween
var _tex := {}
var _sink := {} # غوص الزر 0..1
var _ms := 0
var _cache := {}
var _cache_key := []
var _wedge := PackedVector2Array()

func _init() -> void:
	for n in ["btn_main", "btn_orbit", "btn_small", "glow_teal", "glow_gold"]:
		_tex[n] = load("res://assets/ui/%s.png" % n)
	for n in ICONS:
		_tex[n] = load("res://assets/ui/ic_%s.png" % n)

func set_open(v: bool, ui: Control) -> void:
	open = v
	if _tween != null:
		_tween.kill()
	if not v:
		t = 0.0
		ui.queue_redraw()
		return
	_tween = ui.create_tween()
	_tween.tween_method(func(x: float):
		t = x
		ui.queue_redraw(), 0.0, 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## يمنع اللمس المزدوج؛ القفز مستثنى
func accept(k: String) -> bool:
	var now := Time.get_ticks_msec()
	if k != "jump" and now - int(_last.get(k, -1000)) < REPEAT_MS:
		return false
	_last[k] = now
	return true

func _wheel_center(s: Vector2) -> Vector2:
	return Vector2(s.x - 235, s.y - 214)

## المفتاح -> [المركز، نصف القطر، الاسم]
func layout(s: Vector2, ctx: String, quiet: bool) -> Dictionary:
	var key := [s, ctx, quiet, open, t]
	if key == _cache_key:
		return _cache
	var d := {"map": [Vector2(s.x - 470, 52), 34.0, "خريطة"]}
	if open:
		var m := _wheel_center(s)
		d["more"] = [m, 46.0, "إغلاق"]
		for i in TOOLS.size():
			var a := -PI / 2.0 + TAU * i / TOOLS.size()
			d[TOOLS[i][0]] = [m + Vector2(cos(a), sin(a)) * WHEEL_MID * t, 36.0, TOOLS[i][1]]
	else:
		var c := Vector2(s.x - 140, s.y - 135)
		d["ctx" if ctx != "" else "slash"] = [c, 74.0, ctx if ctx != "" else ("تعطيل" if quiet else "سيف")]
		d["dash"] = [c + Vector2(-158, 48), 48.0, "اندفاع"]
		d["jump"] = [c + Vector2(-140, -64), 48.0, "قفز"]
		d["grap"] = [c + Vector2(-48, -152), 48.0, "خطّاف"]
		d["fire"] = [c + Vector2(64, -144), 48.0, "أطلق"]
		d["more"] = [c + Vector2(-236, -152), 34.0, "أدوات"]
	_cache = d
	_cache_key = key
	return d

## داخل العجلة: بالقطاع. خارجها: الأقرب نسبةً إلى حجمه
func pick(b: Dictionary, p: Vector2) -> String:
	if open:
		var v := p - (b["more"][0] as Vector2)
		var l := v.length()
		if l >= WHEEL_IN and l <= WHEEL_OUT:
			var i := posmod(roundi((v.angle() + PI / 2.0) / (TAU / TOOLS.size())), TOOLS.size())
			return TOOLS[i][0]
	var best := ""
	var near := 1.18
	for k in b:
		if open and k != "more" and k != "map":
			continue
		var r := p.distance_to(b[k][0]) / float(b[k][1])
		if r <= near:
			near = r
			best = k
	return best

func _quad(ui: Control, key: String, c: Vector2, r: float, mod := Color.WHITE) -> void:
	var h := r * 1.25
	ui.draw_texture_rect(_tex[key], Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), false, mod)

func _image(ui: Control, key: String, c: Vector2, h: float, mod := Color.WHITE) -> void:
	ui.draw_texture_rect(_tex[key], Rect2(c - Vector2(h, h) * 0.5, Vector2(h, h)), false, mod)

func _text(ui: Control, font: Font, p: Vector2, w: float, txt: String, size: int, col: Color) -> void:
	var at := p - Vector2(w * 0.5, 0)
	ui.draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_CENTER, w, size, 4, Color(0, 0, 0, 0.8 * col.a))
	ui.draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_CENTER, w, size, col)

func _sector(ui: Control, m: Vector2, a0: float, a1: float, r0: float, r1: float, col: Color) -> void:
	_wedge.resize(26)
	for j in 13:
		var a := lerpf(a0, a1, j / 12.0)
		var v := Vector2(cos(a), sin(a))
		_wedge[j] = m + v * r1
		_wedge[25 - j] = m + v * r0
	ui.draw_colored_polygon(_wedge, col)

func _wheel(ui: Control, font: Font, b: Dictionary, pressed: Dictionary) -> void:
	var m: Vector2 = b["more"][0]
	var k := maxf(t, 0.01)
	var step := TAU / TOOLS.size()
	ui.draw_circle(m, (WHEEL_OUT + 12.0) * k, Color(0, 0, 0, 0.3))
	for i in TOOLS.size():
		var id: String = TOOLS[i][0]
		var mid := -PI / 2.0 + step * i
		var hot := held.has(id) or float(pressed.get(id, 0.0)) > 0.0
		_sector(ui, m, mid - step * 0.5 + 0.018, mid + step * 0.5 - 0.018, WHEEL_IN * k, WHEEL_OUT * k,
			Color(0.10, 0.42, 0.40, 0.92) if hot else Color(0.035, 0.065, 0.08, 0.84))
		ui.draw_arc(m, (WHEEL_OUT - 3.0) * k, mid - step * 0.5 + 0.03, mid + step * 0.5 - 0.03, 16,
			Color(TEAL, 0.95) if hot else Color(GOLD, 0.55), 5.0 if hot else 2.5, true)
		var p: Vector2 = m + Vector2(cos(mid), sin(mid)) * WHEEL_MID * k
		_image(ui, id, p + Vector2(0, -10), 46.0 * k, Color(1, 1, 1, clampf(t, 0.0, 1.0)))
		_text(ui, font, p + Vector2(0, 28), 84.0, TOOLS[i][1], 14, Color(1, 1, 1, clampf(t, 0.0, 1.0)))
	ui.draw_arc(m, WHEEL_OUT * k, 0.0, TAU, 96, Color(GOLD, 0.9), 2.0, true)
	ui.draw_arc(m, WHEEL_IN * k, 0.0, TAU, 64, Color(GOLD, 0.7), 2.0, true)

## cool: المفتاح -> نسبة التبريد المتبقية 0..1
func draw(ui: Control, font: Font, b: Dictionary, pressed: Dictionary, cool := {}) -> void:
	var now := Time.get_ticks_msec()
	var dt := clampf((now - _ms) / 1000.0, 0.0, 0.05)
	_ms = now
	ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if open:
		_wheel(ui, font, b, pressed)
	for k in b:
		var pr := float(pressed.get(k, 0.0))
		if pr > 0.0:
			pressed[k] = maxf(0.0, pr - dt)
			ui.queue_redraw()
		if open and k != "more" and k != "map":
			continue
		var target := 1.0 if held.has(k) or pr > 0.06 else 0.0
		var s: float = move_toward(_sink.get(k, 0.0), target, dt * 14.0)
		_sink[k] = s
		if s != target:
			ui.queue_redraw()
		var c: Vector2 = b[k][0]
		var base: float = b[k][1]
		var r := base * (1.0 - 0.08 * s)
		c += Vector2(0, 3.0 * s)
		var main: bool = k == "slash" or k == "ctx"
		var small: bool = k == "more" or k == "map"
		if pr > 0.0: # موجة اللمس
			var w := 1.0 - clampf(pr / 0.14, 0.0, 1.0)
			ui.draw_arc(c, base * (1.02 + 0.4 * w), 0.0, TAU, 56, Color(TEAL, 1.0 - w), 3.0, true)
		if s > 0.0 or k == "ctx":
			var pulse := 0.65 + 0.35 * sin(now * 0.006) if k == "ctx" else 0.0
			_quad(ui, "glow_gold" if k == "ctx" and s == 0.0 else "glow_teal", c, r * 1.12, Color(1, 1, 1, maxf(s, pulse)))
		_quad(ui, "btn_main" if main else ("btn_small" if small else "btn_orbit"), c, r, Color(1, 1, 1).lerp(Color(1.35, 1.35, 1.35), s))
		var ic: String = k
		if k == "slash" and b[k][2] == "تعطيل":
			ic = "stealth"
		elif k == "more" and open:
			ic = "close"
		var left := float(cool.get(k, 0.0))
		var ih := r * (1.02 if small else 0.92)
		_image(ui, ic, c + Vector2(0, 0.0 if small else -r * 0.13), ih, Color(0.45, 0.45, 0.45) if left > 0.0 else Color.WHITE)
		if left > 0.0:
			_sector(ui, c, -PI / 2.0 + TAU * (1.0 - left), PI * 1.5, 0.0, r * 0.74, Color(0, 0, 0, 0.55))
			ui.draw_arc(c, r * 0.76, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - left), 48, GOLD, 3.0, true)
		if not small:
			_text(ui, font, c + Vector2(0, r * 0.57), r * 2.0, String(b[k][2]), 19 if main else 15, Color(1.0, 0.95, 0.84))

## قاعدة عصا الحركة؛ knob: موضع المقبض
func stick(ui: Control, c := Vector2.INF, knob := Vector2.INF) -> void:
	var idle := c == Vector2.INF
	if idle:
		c = Vector2(170, ui.size.y - 140)
		knob = c
	var a := 0.6 if idle else 1.0
	_quad(ui, "btn_small", c, 76.0, Color(1, 1, 1, 0.55 * a))
	for i in 4:
		var d := Vector2.RIGHT.rotated(PI / 2.0 * i)
		var side := d.orthogonal() * 8.0
		ui.draw_polyline(PackedVector2Array([c + d * 46.0 + side, c + d * 56.0, c + d * 46.0 - side]), Color(GOLD, 0.8 * a), 3.0, true)
	if not idle:
		_quad(ui, "glow_teal", knob, 40.0, Color(1, 1, 1, 0.8))
	_quad(ui, "btn_orbit", knob, 33.0, Color(1, 1, 1, a))
