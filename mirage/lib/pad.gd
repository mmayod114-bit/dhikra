class_name Pad
extends RefCounted
## أزرار هجينة: زر محوري سياقي، أزرار مدارية بحجم مريح، وزر «…» يفتح حلقة الأدوات.

const TEAL := Color(0.36, 0.88, 0.82)
const GOLD := Color(0.93, 0.76, 0.40)
const TOOLS := [["guard", "صدّ"], ["smoke", "دخان"], ["focus", "تركيز"], ["scan", "رصد"], ["mode", "تحوّل"],
	["wpn", "سلاح"], ["take", "احمل/ارمِ"], ["use", "استعمل"], ["view", "منظور"], ["sky", "أجواء"]]
const REPEAT_MS := 180

var open := false
var t := 0.0 # تقدّم فتح الحلقة 0..1
var _last := {}
var _tween: Tween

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
		ui.queue_redraw(), 0.0, 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## يمنع اللمس المزدوج؛ القفز مستثنى
func accept(k: String) -> bool:
	var now := Time.get_ticks_msec()
	if k != "jump" and now - int(_last.get(k, -1000)) < REPEAT_MS:
		return false
	_last[k] = now
	return true

## المفتاح -> [المركز، نصف القطر، الاسم]
func layout(s: Vector2, ctx: String, quiet: bool) -> Dictionary:
	var d := {"map": [Vector2(s.x - 470, 52), 32.0, "خريطة"]}
	if open:
		var m := Vector2(s.x - 250, s.y - 200)
		d["more"] = [m, 36.0, "✕"]
		for i in TOOLS.size():
			var a := -PI / 2.0 + TAU * i / TOOLS.size()
			d[TOOLS[i][0]] = [m + Vector2(cos(a), sin(a)) * 148.0 * t, 36.0, TOOLS[i][1]]
		return d
	var c := Vector2(s.x - 140, s.y - 135)
	d["ctx" if ctx != "" else "slash"] = [c, 72.0, ctx if ctx != "" else ("تعطيل" if quiet else "سيف")]
	d["dash"] = [c + Vector2(-156, 46), 46.0, "اندفاع"]
	d["jump"] = [c + Vector2(-138, -62), 46.0, "قفز"]
	d["grap"] = [c + Vector2(-48, -148), 46.0, "خطّاف"]
	d["fire"] = [c + Vector2(62, -140), 46.0, "أطلق"]
	d["more"] = [c + Vector2(-232, -148), 32.0, "…"]
	return d

## الأقرب نسبةً إلى حجمه، حتى لا يتداخل زرّان متجاوران
func pick(b: Dictionary, p: Vector2) -> String:
	var best := ""
	var near := 1.18
	for k in b:
		var r := p.distance_to(b[k][0]) / float(b[k][1])
		if r <= near:
			near = r
			best = k
	return best

func draw(ui: Control, font: Font, b: Dictionary, pressed: Dictionary) -> void:
	if open:
		var m: Vector2 = b["more"][0]
		ui.draw_circle(m, 196.0 * t, Color(0.03, 0.05, 0.07, 0.55))
		ui.draw_arc(m, 196.0 * t, 0.0, TAU, 72, Color(GOLD, 0.6), 1.5, true)
		ui.draw_arc(m, 100.0 * t, 0.0, TAU, 64, Color(TEAL, 0.45), 1.5, true)
	for k in b:
		var c: Vector2 = b[k][0]
		var pr := float(pressed.get(k, 0.0))
		if pr > 0.0:
			pressed[k] = maxf(0.0, pr - 0.016)
			ui.queue_redraw()
		var r: float = b[k][1] * (1.0 - 0.1 * clampf(pr / 0.14, 0.0, 1.0))
		var main: bool = k == "slash" or k == "ctx"
		ui.draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.22))
		ui.draw_circle(c, r, Color(0.04, 0.09, 0.11, 0.58 if pr <= 0.0 else 0.8))
		ui.draw_arc(c, r, 0.0, TAU, 56, Color(TEAL if main else GOLD, 0.9), 3.0 if main else 1.6, true)
		ui.draw_arc(c, r - 5.0, 0.0, TAU, 56, Color(1, 1, 1, 0.16), 1.0, true)
		if main:
			ui.draw_arc(c, r + 7.0, -2.4, -0.7, 24, Color(TEAL, 0.55), 2.0, true)
			ui.draw_arc(c, r + 7.0, 0.7, 2.4, 24, Color(TEAL, 0.55), 2.0, true)
		if k == "more":
			ui.draw_string(font, c + Vector2(-r, 8), String(b[k][2]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 26, Color.WHITE)
			continue
		var has := _icon(ui, k, c + Vector2(0, -r * 0.16), r * 0.4, Color(0.92, 0.98, 0.96))
		ui.draw_string(font, c + Vector2(-r, r * 0.62 if has else 6.0), String(b[k][2]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 19 if main else 15, Color(1, 1, 1, 0.95))

## أيقونات مرسومة، بلا صور ولا كائنات
func _icon(ui: Control, k: String, c: Vector2, u: float, col: Color) -> bool:
	var w := maxf(2.0, u * 0.14)
	var line := func(pts: Array):
		var v := PackedVector2Array()
		for p: Vector2 in pts:
			v.append(c + p * u)
		ui.draw_polyline(v, col, w, true)
	match k:
		"slash":
			line.call([Vector2(-0.8, 0.8), Vector2(0.75, -0.75), Vector2(0.9, -0.9)])
			line.call([Vector2(-0.75, 0.1), Vector2(-0.1, 0.75)])
		"jump":
			line.call([Vector2(-0.7, 0.0), Vector2(0.0, -0.7), Vector2(0.7, 0.0)])
			line.call([Vector2(-0.7, 0.65), Vector2(0.0, -0.05), Vector2(0.7, 0.65)])
		"dash":
			line.call([Vector2(-0.3, -0.6), Vector2(0.3, 0.0), Vector2(-0.3, 0.6)])
			line.call([Vector2(0.3, -0.6), Vector2(0.9, 0.0), Vector2(0.3, 0.6)])
			line.call([Vector2(-1.0, 0.0), Vector2(-0.4, 0.0)])
		"grap":
			line.call([Vector2(0.2, -0.9), Vector2(0.2, 0.35), Vector2(-0.1, 0.75), Vector2(-0.5, 0.6), Vector2(-0.6, 0.2)])
		"fire":
			ui.draw_arc(c, u * 0.62, 0.0, TAU, 32, col, w, true)
			for i in 4:
				var a := Vector2.RIGHT.rotated(PI / 2.0 * i)
				line.call([a * 0.4, a * 1.0])
		_:
			return false
	return true

## قاعدة عصا الحركة حين لا يلمسها أحد
func stick(ui: Control) -> void:
	var c := Vector2(170, ui.size.y - 140)
	ui.draw_circle(c, 70.0, Color(1, 1, 1, 0.08))
	ui.draw_arc(c, 70.0, 0.0, TAU, 56, Color(1, 1, 1, 0.32), 2.0, true)
	ui.draw_circle(c, 28.0, Color(1, 1, 1, 0.35))
