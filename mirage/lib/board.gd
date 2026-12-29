class_name Board
extends Node3D
## لوحة التحقيق: نوى بيانات متوهجة في العالم؛ كل نواتين تكشفان نقطة ضعف قائد (+50% ضرر عليه).

const SAVE := "user://board.cfg"
# [الاسم، الموضع من مركز العالم، رقم المقر]
const CLUES := [
	["سجلّ الدوريات", Vector2(95, -95), 0], ["مخطط الدرع", Vector2(215, -215), 0],
	["شيفرة الطائرات", Vector2(-105, -105), 1], ["خريطة الوقود", Vector2(-260, -90), 1],
	["ختم المصنع", Vector2(-20, 195), 2], ["نواة التبريد", Vector2(130, 300), 2],
]

var host: Node
var centre := Vector2.ZERO
var got: Array = []
var _cores := {}
var _t := 0.0

func setup(h: Node, c: Vector2) -> void:
	host = h
	centre = c
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		got = cfg.get_value("board", "got", [])
	for i in CLUES.size():
		if got.has(i):
			continue
		var at: Vector2 = c + CLUES[i][1]
		var n := Node3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(0.7, 0.7, 0.7)
		n.add_child(_glow(cube, Color(0.25, 0.95, 0.9, 1.0)))
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.12
		shaft.bottom_radius = 0.35
		shaft.height = 30.0
		var beam := _glow(shaft, Color(0.25, 0.95, 0.9, 0.25))
		beam.position.y = 15.0
		n.add_child(beam)
		add_child(n)
		n.position = Vector3(at.x, BiomeWorld.h_at(at.x, at.y) + 1.2, at.y)
		_cores[i] = n

func _glow(mesh: Mesh, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	mi.material_override = m
	mi.visibility_range_end = 400.0
	return mi

func known(base: int) -> bool:
	if base < 0:
		return false
	var n := 0
	for i: int in got:
		n += 1 if CLUES[i][2] == base else 0
	return n >= 2

func tick(dt: float, me: Vector3) -> void:
	_t += dt
	for i: int in _cores.keys():
		var n: Node3D = _cores[i]
		n.rotation.y = _t * 1.5
		if Vector2(me.x - n.position.x, me.z - n.position.z).length() < 2.5:
			got.append(i)
			_cores.erase(i)
			React.ring(self, n.position + Vector3.DOWN, 4.0, Color(0.3, 0.95, 0.9, 0.9), 0.5)
			n.queue_free()
			if Progress.inst != null:
				Progress.inst.event("clue")
			var cfg := ConfigFile.new()
			cfg.set_value("board", "got", got)
			cfg.save(SAVE)
			var b: int = CLUES[i][2]
			host._say(str(CLUES[i][0]) + (" — انكشف ضعف " + str(Combat.BASES[b]["boss"]) if known(b) else " — دليل جديد على اللوحة"))

var picked := 0 # الكتيبة المعروض ملفها
var _hits: Array = [] # مواضع الأختام على الشاشة

func touch(p: Vector2) -> bool:
	for i in _hits.size():
		if p.distance_to(_hits[i]) < 48.0:
			picked = i
			return true
	return false

## لوحة التحقيق: ختم لكل كتيبة (ينكشف ملفها بفتح قطاعها)، وأسفلها القضايا الثلاث وخيوطها
func paint(on: Control) -> void:
	var f: Font = load("res://font.ttf")
	var pr := Progress.inst
	var area := Vector2(on.size.x - 390.0, on.size.y - 72.0)
	var cream := Color(1, 0.93, 0.75)
	_hits.clear()
	for i in 6:
		var at := Vector2(area.x * (0.09 + 0.164 * i), 72.0 + area.y * (0.16 if i % 2 == 0 else 0.24))
		_hits.append(at)
	for c in Factions.CASES.size(): # خيط من كل قضية إلى القطاع المبرَّأ
		var to: Vector2 = _hits[Factions.CASES[c]["good"]]
		var from := Vector2(area.x * (0.18 + 0.32 * c), 72.0 + area.y * 0.66)
		var done: bool = pr != null and pr.cases.has(str(c))
		on.draw_line(from, to, Color(1.0, 0.78, 0.3, 0.9 if done else 0.22), 3.0 if done else 1.5, true)
	for i in 6:
		var band: Dictionary = Factions.LIST[i]
		var at: Vector2 = _hits[i]
		var seen: bool = pr != null and pr.open_regions.has(i)
		var rays := PackedVector2Array()
		for j in 24:
			rays.append(at + Vector2.from_angle(j * TAU / 24.0) * (44.0 if j % 2 == 0 else 37.0) * (1.12 if i == picked else 1.0))
		on.draw_colored_polygon(rays, Color(0.93, 0.76, 0.38) if i == picked else Color(0.6, 0.45, 0.18))
		on.draw_circle(at, 32.0, band["col"] if seen else Color(0.16, 0.12, 0.09))
		var badge := PackedVector2Array() # شارة هندسية بعدد أضلاع الكتيبة
		for j in int(band["sides"]) + 1:
			badge.append(at + Vector2.from_angle(j * TAU / float(band["sides"]) - PI / 2) * 19.0)
		on.draw_polyline(badge, cream if seen else Color(0.6, 0.5, 0.3), 2.5, true)
		Hud.text(on, f, at + Vector2(-66, 66), band["name"], 132, 14, cream, HORIZONTAL_ALIGNMENT_CENTER)
	var band: Dictionary = Factions.LIST[picked]
	var card := Rect2(30, 72.0 + area.y * 0.38, area.x - 40.0, area.y * 0.2)
	Hud.panel(on, card, 0.95)
	var lines: Array = ["%s — %s" % [band["name"], "معسكر نافع" if band["good"] else "معسكر مفسد"], band["does"], "نقطة الضعف: " + str(band["flaw"])]
	if pr == null or not pr.open_regions.has(picked):
		lines = [band["name"], "الملف مقفل: افتح قطاع %s من الخريطة." % Progress.REGIONS[picked]["name"], ""]
	elif picked >= 1 and picked <= 3 and known(picked - 1):
		lines[2] += " • انكشف ضعف " + str(Combat.BASES[picked - 1]["boss"])
	for k in 3:
		Hud.text(on, f, card.position + Vector2(16, 28 + k * card.size.y * 0.3), lines[k], card.size.x - 32, 19 if k == 0 else 15, Color(1.0, 0.85, 0.45) if k == 0 else cream, HORIZONTAL_ALIGNMENT_CENTER)
	for c in Factions.CASES.size():
		var data: Dictionary = Factions.CASES[c]
		var mid := Vector2(area.x * (0.18 + 0.32 * c), 72.0 + area.y * 0.7)
		Hud.panel(on, Rect2(mid.x - 105, mid.y - 20, 210, 40), 0.95)
		Hud.text(on, f, mid + Vector2(-100, 6), data["name"], 200, 14, Color(1.0, 0.85, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
		for k in 3:
			var at := mid + Vector2((k - 1) * 70.0, area.y * 0.14)
			var have: bool = pr != null and pr.found_clue(c, k)
			on.draw_line(mid + Vector2(0, 20), at, Color(1.0, 0.78, 0.3, 0.9 if have else 0.3), 1.8, true)
			on.draw_circle(at, 19.0, Color(0.55, 0.42, 0.18))
			on.draw_circle(at, 16.0, Color(0.12, 0.36, 0.38) if have else Color(0.15, 0.11, 0.08))
			if not have:
				on.draw_arc(at + Vector2(0, -3), 5.0, PI, TAU, 10, Color(0.85, 0.7, 0.4), 2.0, true)
				on.draw_rect(Rect2(at + Vector2(-7, -3), Vector2(14, 11)), Color(0.85, 0.7, 0.4))
			Hud.text(on, f, at + Vector2(-36, 34), data["clues"][k][0] if have else "؟", 72, 10, cream, HORIZONTAL_ALIGNMENT_CENTER)
	if pr != null and pr.cases.size() == 3:
		Hud.text(on, f, Vector2(area.x * 0.5 - 200, on.size.y - 40), "✦ ختم تبريد رقم 6 — داخل مُجمّع الطاقة السداسي ✦", 400, 18, Color(0.4, 0.95, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
