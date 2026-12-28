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

## لوحة التحقيق: ثلاثة أختام ذهبية للقادة، تمتد منها خيوط إلى أدلة مقفلة
func paint(on: Control) -> void:
	var f: Font = load("res://font.ttf")
	var area := Vector2(on.size.x - 390.0, on.size.y - 72.0)
	var seals := [Vector2(0.24, 0.3), Vector2(0.74, 0.34), Vector2(0.48, 0.66)]
	for b in 3:
		var top: Vector2 = Vector2(0, 72) + area * (seals[b] as Vector2)
		on.draw_line(top, Vector2(0, 72) + area * (seals[(b + 1) % 3] as Vector2), Color(0.85, 0.65, 0.25, 0.3), 1.5, true)
		var k := 0
		for i in CLUES.size():
			if CLUES[i][2] != b:
				continue
			var at := top + Vector2((-1 if k == 0 else 1) * area.x * 0.14, area.y * (0.19 if b < 2 else 0.22))
			k += 1
			var have := got.has(i)
			on.draw_line(top, at, Color(1.0, 0.78, 0.3, 0.95 if have else 0.4), 3.0 if have else 1.5, true)
			on.draw_circle(at, 27.0, Color(0.55, 0.42, 0.18))
			on.draw_circle(at, 23.0, Color(0.12, 0.36, 0.38) if have else Color(0.15, 0.11, 0.08))
			if not have: # قفل
				on.draw_arc(at + Vector2(0, -4), 7.0, PI, TAU, 12, Color(0.85, 0.7, 0.4), 3.0, true)
				on.draw_rect(Rect2(at + Vector2(-10, -4), Vector2(20, 15)), Color(0.85, 0.7, 0.4))
			Hud.text(on, f, at + Vector2(-80, 48), CLUES[i][0] if have else "؟", 160, 14, Color(1, 0.93, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
		var rays := PackedVector2Array()
		for j in 24:
			rays.append(top + Vector2.from_angle(j * TAU / 24.0) * (54.0 if j % 2 == 0 else 45.0))
		on.draw_colored_polygon(rays, Color(0.75, 0.55, 0.2))
		on.draw_circle(top, 40.0, Color(0.6, 0.16, 0.1) if known(b) else Color(0.93, 0.76, 0.38))
		on.draw_arc(top, 32.0, 0, TAU, 40, Color(0.35, 0.22, 0.08), 2.5, true)
		Hud.panel(on, Rect2(top.x - 64, top.y - 90, 128, 28), 0.95)
		Hud.text(on, f, top + Vector2(-60, -71), Combat.BASES[b]["boss"], 120, 17, Color(1, 0.85, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
