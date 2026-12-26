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
			var cfg := ConfigFile.new()
			cfg.set_value("board", "got", got)
			cfg.save(SAVE)
			var b: int = CLUES[i][2]
			host._say(str(CLUES[i][0]) + (" — انكشف ضعف " + str(Combat.BASES[b]["boss"]) if known(b) else " — دليل جديد على اللوحة"))

## ترسم شبكة: القادة في صف، وتحت كلٍّ دليلاه موصولين به
func paint(on: Control) -> void:
	var f := ThemeDB.fallback_font
	var w := on.size.x
	for b in 3:
		var top := Vector2(w * (b + 0.5) / 3.0, on.size.y * 0.25)
		if b < 2:
			on.draw_line(top, top + Vector2(w / 3.0, 0), Color(1, 1, 1, 0.15), 2.0)
		var k := 0
		for i in CLUES.size():
			if CLUES[i][2] != b:
				continue
			var at := top + Vector2((-1 if k == 0 else 1) * w * 0.07, on.size.y * (0.35 if k == 0 else 0.5))
			k += 1
			var have := got.has(i)
			on.draw_line(top, at, Color(0.3, 0.95, 0.9) if have else Color(1, 1, 1, 0.2), 2.0)
			on.draw_circle(at, 12.0, Color(0.3, 0.95, 0.9) if have else Color(0.25, 0.27, 0.3))
			on.draw_string(f, at + Vector2(-80, 32), CLUES[i][0] if have else "؟", HORIZONTAL_ALIGNMENT_CENTER, 160, 15)
		on.draw_circle(top, 24.0, Color(0.9, 0.3, 0.12) if known(b) else Color(0.95, 0.78, 0.35))
		on.draw_string(f, top + Vector2(-90, -34), Combat.BASES[b]["boss"], HORIZONTAL_ALIGNMENT_CENTER, 180, 19)
