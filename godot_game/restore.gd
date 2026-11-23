extends Node
# ترميم الدروب: اجمع قطع الإعمار في كل حي، ثم أعِد إليه الماء والضوء والأثاث
var r: Node
var m: Node
var done: Array = []
var got: Dictionary = {}
var nodes: Dictionary = {}
var cur := -1
const D := [
	{"n": "سوق الورّاقين", "c": Vector3(0, 0, -62), "s": "كان السوق يعجّ بالمخطوطات قبل أن ينقطع الماء عن قنواته.", "col": Color(1.0, 0.72, 0.35), "f": ["i64", "i34"]},
	{"n": "حي الأفلاج", "c": Vector3(0, 0, -112), "s": "تحت هذا الحي قناة قديمة، إن جرى فيها الماء عاد الحي كله.", "col": Color(0.45, 0.85, 1.0), "f": ["i23", "i83"]},
	{"n": "ساحة الفوانيس", "c": Vector3(0, 0, -162), "s": "فوانيس الساحة انطفأت واحدًا بعد واحد، ولم يبقَ من يشعلها.", "col": Color(1.0, 0.55, 0.3), "f": ["i34", "i64"]},
	{"n": "قاعة الضيافة الكبرى", "c": Vector3(0, 0, -204), "s": "استقبلت هذه القاعة المسافرين ثم أُغلقت بابها على الغبار.", "col": Color(0.75, 0.6, 1.0), "f": ["i83", "i23"]}
]

func setup(rr: Node) -> void:
	r = rr
	m = rr.m
	for i in D.size():
		if i in done:
			_restored(i, false)
		else:
			_spawn(i)

func _spawn(i: int) -> void:
	var c: Vector3 = D[i].c
	var arr: Array = []
	for k in 4:
		var a := TAU * float(k) / 4.0 + 0.6
		var p := c + Vector3(cos(a) * 9.0, 0.7, sin(a) * 6.0)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.7, 0.7, 0.7)
		mi.mesh = bm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.6, 0.4, 0.15)
		mt.emission_enabled = true
		mt.emission = Color(1.0, 0.7, 0.25)
		mt.emission_energy_multiplier = 1.4
		mi.material_override = mt
		mi.position = p
		m.add_child(mi)
		arr.append(mi)
	nodes[i] = arr
	got[i] = got.get(i, 0)

func _restored(i: int, fx: bool) -> void:
	var c: Vector3 = D[i].c
	var col: Color = D[i].col
	for k in 3:
		var l := OmniLight3D.new()
		l.light_color = col
		l.omni_range = 11.0
		l.light_energy = 1.6
		l.position = c + Vector3(-7.0 + 7.0 * k, 3.4, 0)
		m.add_child(l)
	var w := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.4, 0.06, 14.0)
	w.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.2, 0.55, 0.9)
	mt.emission_enabled = true
	mt.emission = Color(0.15, 0.5, 0.95)
	mt.emission_energy_multiplier = 0.9
	w.material_override = mt
	w.position = c + Vector3(12.0, 0.08, 0)
	m.add_child(w)
	var fs: Array = D[i].f
	for k in fs.size():
		m.furn(fs[k], c + Vector3(-12.0 + 3.0 * k, 0, -3.0 + 6.0 * k), 2.0, 0.6, 0.0)
	if fx:
		r.burst(c + Vector3(0, 1.5, 0), col, 40)

func tick(dt: float) -> void:
	var pp: Vector3 = m.player.global_position
	for i in D.size():
		if i in done:
			continue
		var c: Vector3 = D[i].c
		if not nodes.has(i):
			continue
		var arr: Array = nodes[i]
		for n in arr.duplicate():
			var mi: MeshInstance3D = n
			mi.rotation.y += dt
			if mi.position.distance_to(pp + Vector3(0, -0.3, 0)) < 2.4:
				arr.erase(n)
				mi.queue_free()
				got[i] = int(got[i]) + 1
				r.burst(mi.position, D[i].col, 16)
				r.say("%s: قطعة الإعمار %d من 4" % [D[i].n, int(got[i])])
		if int(got[i]) >= 4 and Vector2(pp.x - c.x, pp.z - c.z).length() < 9.0:
			done.append(i)
			_restored(i, true)
			r.add_xp(70, "ترميم " + D[i].n)
			r.card("رُمِّم " + D[i].n, D[i].s)
			cur = -1
	# أقرب حي لم يُرمَّم يصبح وجهة الدليل
	var best := -1
	var bd := 1e9
	for i in D.size():
		if i in done:
			continue
		var d := pp.distance_to(D[i].c)
		if d < bd:
			bd = d
			best = i
	cur = best
	if best >= 0 and m.guide_custom == Vector3.INF and m.g_target_override == Vector3.INF:
		m.guide_custom = D[best].c
		m.guide_custom_name = D[best].n
