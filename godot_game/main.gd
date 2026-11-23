extends Node3D
# دروب العلم — الفصل الأول (حيّ الوراقين). عالم مغلق، آلات وإضاءة صناعية فقط، بلا ذوات أرواح.
const Player := preload("res://player.gd")
var texcache := {}
var mats := {}
var flames: Array = []
var vehicles: Array = []
var bc_got := false
var bc_prog := 0.0
var bc_lbl: Label
var bc_text := "«إنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى» — عمر بن الخطاب رضي الله عنه، متفق عليه"
const BC_POSTS := [Vector3(-9.8, 0, -172), Vector3(9.8, 0, -208)]
var ms_seen := {}
var act_btns := {}
var book_layer: CanvasLayer
var st_posts: Array = []
var st_fixed := false
var st_phase := 0.0
var last_glb: Node3D
var gears: Array = []
var player: CharacterBody3D
var world_env: Environment
var quality := 1  # 0 أساسي (G81) 1 متوسط 2 عالٍ
const QN := ["أساسي", "متوسط", "عالٍ"]
var hud_label: Label
var near_ms := false
var chip: Label
var gate: Node3D
var wheel: Node3D
var west_water: MeshInstance3D
var slab: Node3D
var lever_arm: Node3D
var gate_open := false
var radio_done := false
var freq := 88.0
var radio_pos := Vector3(-8.0, 0, -96.0)
var astro_rings: Array = []
var astro_idx := 0
var astro_off := [3, 2, 1]
var astro_done := false
var astro_pos := Vector3(8.0, 0, -124.0)
var astro_slab: Node3D
var end_layer: CanvasLayer
var radio_dial: Node3D
var radio_pb: AudioStreamGeneratorPlayback
var radio_slab: Node3D
const TARGET_FREQ := 104.5
var btn: Button
var quest: Label
var menu_panel: Control
var done_text_shown := false
var chip_t := 0.0
var chip_taps := 0
var chip_tap_t := 0
var typing := false

const ALIAS := {"wall": ["wallA", 0.22], "plaster": ["wallC", 0.22], "cobble": ["floorB", 0.2], "zel": ["floorB", 0.2], "marble": ["floorC", 0.12], "sandB": ["large_sandstone_blocks_01", 0.2, 3], "redtile": ["red_sandstone_tiles", 0.07, 3], "mosaic": ["marble_mosaic_tiles", 0.08, 3], "mixed": ["mixed_stone_tiles", 0.09, 3], "brownf": ["brown_floor_tiles", 0.1, 3], "blueplaster": ["blue_plaster_weathered", 0.2, 3], "coral": ["coral_stone_wall", 0.2, 3], "cobb": ["cobblestone_01", 0.2, 3]}

func tex(n: String) -> Texture2D:
	if not texcache.has(n):
		var p := ("res://tex2/%s.jpg" % n.substr(3)) if n.begins_with("t2:") else (("res://tex3/%s.jpg" % n.substr(3)) if n.begins_with("t3:") else ("res://tex/%s.jpg" % n))
		var t: Texture2D = null
		if ResourceLoader.exists(p):
			t = load(p)
		if t == null:
			var img := Image.load_from_file(p)
			if img == null:
				img = Image.create(4, 4, false, Image.FORMAT_RGB8)
				img.fill(Color(0.5, 0.5, 0.5))
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
		texcache[n] = t
	return texcache[n]

func mat(n: String, sc := 0.3, tint := Color.WHITE) -> StandardMaterial3D:
	var k := "%s%s" % [n, tint]
	if mats.has(k): return mats[k]
	var m := StandardMaterial3D.new()
	if ALIAS.has(n):
		var a: Array = ALIAS[n]
		var pre := "t3:" if a.size() > 2 else "t2:"
		var dr := "tex3" if a.size() > 2 else "tex2"
		m.albedo_texture = tex("%s%s_c" % [pre, a[0]])
		m.normal_texture = tex("%s%s_n" % [pre, a[0]])
		m.roughness_texture = tex("%s%s_r" % [pre, a[0]])
		if ResourceLoader.exists("res://%s/%s_ao.jpg" % [dr, a[0]]):
			m.ao_enabled = true
			m.ao_texture = tex("%s%s_ao" % [pre, a[0]])
			m.ao_light_affect = 0.7
		m.roughness = 1.0
		sc = a[1]
	else:
		m.albedo_texture = tex(n + "_d")
		m.normal_texture = tex(n + "_n")
		m.roughness = 0.85
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_scale = 1.3
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(sc, sc, sc)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if n == "cobble" or n == "zel" or n == "marble":
		m.metallic_specular = 0.5
	mats[k] = m
	return m

func plain(c: Color, rough := 0.6, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

func box(p: Vector3, s: Vector3, m: Material, col := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	n.mesh = b
	n.material_override = m
	n.position = p
	add_child(n)
	if col:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s
		cs.shape = sh
		sb.add_child(cs)
		n.add_child(sb)
	return n

func cyl(p: Vector3, r: float, h: float, m: Material, col := false, seg := 16) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = seg
	n.mesh = c
	n.material_override = m
	n.position = p
	add_child(n)
	if col:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		sb.add_child(cs)
		n.add_child(sb)
	return n

func lamp_at(z: float) -> Color:
	if z < -140.0: return Color(1.0, 0.82, 0.55)
	if z > -35.0: return Color(1.0, 0.78, 0.5)
	if z > -70.0: return Color(0.55, 0.85, 0.8)
	if z > -88.0: return Color(0.95, 0.8, 0.5)
	if z > -108.0: return Color(1.0, 0.45, 0.18)
	return Color(0.55, 0.65, 1.0)

func glb(nm: String, p: Vector3, h: float, ry := 0.0) -> bool:
	var path := "res://models_custom/%s.glb" % nm
	if nm.is_valid_int():
		path = "res://models_custom/t%s.glb" % nm
		if not ResourceLoader.exists(path): path = "res://models_custom/p%s.glb" % nm
		if nm.is_valid_int() and path.contains("/p"): nm = "p" + nm
	if not ResourceLoader.exists(path): return false
	var ps = load(path)
	if ps == null or not (ps is PackedScene): return false
	var n: Node3D = ps.instantiate()
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := Vector3(-1e9, -1e9, -1e9)
	var vm := StandardMaterial3D.new()
	vm.vertex_color_use_as_albedo = true
	vm.roughness = 0.62
	vm.metallic = 0.25
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		var bb: AABB = m3.get_aabb()
		mn = mn.min(bb.position)
		mx = mx.max(bb.end)
		if nm.begins_with("p"): m3.material_override = vm
	var sc: float = h / maxf(0.01, mx.y - mn.y)
	n.scale = Vector3.ONE * sc
	n.position = p - Vector3(0, mn.y * sc, 0)
	n.rotation.y = ry
	add_child(n)
	n.add_to_group("props_glb")
	last_glb = n
	return true

func load_model(id: String, p: Vector3, sc := 1.0, ry := 0.0, target_h := 0.0) -> bool:
	var path := "res://models/%s/%s.gltf" % [id, id]
	if not ResourceLoader.exists(path): return false
	var ps = load(path)
	if ps == null or not (ps is PackedScene): return false
	var n: Node3D = ps.instantiate()
	if target_h > 0.0:
		var mn := Vector3(1e9, 1e9, 1e9)
		var mx := Vector3(-1e9, -1e9, -1e9)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (mi as MeshInstance3D).get_aabb()
			mn = mn.min(bb.position)
			mx = mx.max(bb.end)
		if mx.y > mn.y: sc = target_h / (mx.y - mn.y)
	n.position = p
	n.scale = Vector3.ONE * sc
	n.rotation.y = ry
	add_child(n)
	return true

func niches(c: Vector3, w: float, d: float, h: float) -> void:
	var z := -d / 2.0 + 4.0
	while z < d / 2.0 - 3.0:
		for side in [-1.0, 1.0]:
			var p := c + Vector3(side * (w / 2.0 - 0.15), h * 0.5, z)
			var yw: float = -float(side) * PI / 2.0
			if not glb("p_wallsconce", Vector3(p.x, p.y - 0.3, p.z), 0.7, yw):
				cyl(p + Vector3(-side * 0.15, -0.2, 0), 0.05, 0.4, plain(Color(0.4, 0.28, 0.1), 0.4, 0.8), false, 8)
			var fl := MeshInstance3D.new()
			var fs := SphereMesh.new()
			fs.radius = 0.07
			fs.height = 0.2
			fl.mesh = fs
			fl.material_override = plain(lamp_at(c.z), 1.0, 0.0, 1.6)
			fl.position = p + Vector3(-side * 0.25, 0.05, 0)
			add_child(fl)
			light(p + Vector3(-side * 0.8, 0, 0), 0.7, 7.0, lamp_at(c.z))
		z += 7.0

func props(c: Vector3, w: float, d: float, n: int, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var wd := mat("wood", 0.4)
	var cop := plain(Color(0.72, 0.42, 0.2), 0.35, 0.8)
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := c + Vector3(side * (w / 2.0 - 1.4 - rng.randf() * 1.2), 0, rng.randf_range(-d / 2.0 + 2.5, d / 2.0 - 2.5))
		match rng.randi() % 12:
			0:
				box(p + Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), wd)
				if rng.randf() < 0.6:
					box(p + Vector3(0.1, 1.2, 0), Vector3(0.7, 0.7, 0.7), wd)
			1:
				if not load_model("Barrel_0%d" % (1 + rng.randi() % 2), p, 1.0, rng.randf() * TAU):
					cyl(p + Vector3(0, 0.5, 0), 0.42, 1.0, wd, true)
					cyl(p + Vector3(0, 0.78, 0), 0.44, 0.06, cop)
			2:
				box(p + Vector3(0, 0.45, 0), Vector3(2.0, 0.9, 1.0), wd)
				manuscript(p + Vector3(0, 0.9, 0))
			3:
				box(p + Vector3(0, 1.1, 0), Vector3(0.5, 2.2, 1.8), wd)
				for k in 3:
					var sc := cyl(p + Vector3(0.28, 0.5 + k * 0.7, rng.randf_range(-0.6, 0.6)), 0.1, 0.5, plain(Color(0.85, 0.75, 0.55), 0.9))
					sc.rotation.x = PI / 2
			4:
				cyl(p + Vector3(0, 0.6, 0), 0.5, 1.2, cop, true)
				cyl(p + Vector3(0, 1.3, 0), 0.25, 0.4, cop)
			5:
				box(p + Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 0.7), mat("plaster", 0.3), true)
				box(p + Vector3(0, 0.53, 0), Vector3(1.5, 0.06, 0.62), plain(Color(0.55, 0.32, 0.22), 0.95))
				box(p + Vector3(-0.5, 0.65, 0), Vector3(0.3, 0.2, 0.3), plain(Color(0.75, 0.7, 0.58), 0.95))
			_:
				var it: Array = PROPS[rng.randi() % PROPS.size()]
				var yaw := -side * PI / 2.0 if it[2] else rng.randf() * TAU
				glb(it[0], p, it[1], yaw)
				if it[0] == "66" or it[0] == "69" or it[0] == "90":
					glb(["67", "103", "101", "99"][rng.randi() % 4], p + Vector3(0, it[1], 0), 0.22, rng.randf() * TAU)

const PROPS := [
	["63", 1.0, true], ["64", 2.0, true], ["65", 0.9, true], ["66", 1.1, true], ["75", 1.2, true],
	["76", 2.0, true], ["77", 2.0, true], ["78", 1.1, true], ["79", 1.0, false], ["81", 1.6, true],
	["82", 1.3, true], ["83", 1.5, false], ["85", 1.0, false], ["86", 1.2, true], ["87", 1.9, true],
	["88", 1.0, true], ["89", 1.2, true], ["90", 0.8, true], ["91", 2.2, true], ["93", 1.8, true],
	["95", 0.5, false], ["102", 0.9, false], ["104", 0.3, false], ["107", 0.5, true], ["p42", 1.9, true],
	["p38", 1.1, true], ["p46", 0.8, false], ["p37", 0.35, false],
	["108", 0.5, false], ["117", 3.0, false], ["121", 0.6, true], ["122", 0.9, true], ["124", 2.2, true],
	["127", 2.8, false], ["131", 1.2, true], ["133", 0.4, false], ["161", 0.55, true], ["163", 0.8, false],
	["164", 0.35, false], ["165", 0.4, false], ["167", 1.4, false], ["168", 0.6, true], ["170", 0.8, true],
	["171", 0.8, false], ["172", 1.5, true], ["173", 0.9, true], ["174", 0.8, false], ["177", 1.9, true],
	["178", 1.7, false], ["180", 0.5, false], ["181", 0.5, true], ["185", 1.5, true], ["187", 1.8, true],
	["191", 0.4, false], ["193", 1.6, true], ["198", 1.2, true], ["199", 0.5, true], ["205", 0.55, true],
	["210", 1.6, false], ["212", 2.2, true],
	["p_waterclock", 1.8, true], ["p_pump2", 1.2, true], ["p_gearset", 0.9, false], ["p_armillary", 1.4, false],
	["p_astrolabe", 0.5, false], ["p_quadrant", 1.0, true], ["p_copperglobe", 0.8, false], ["p_sundial", 0.4, false],
	["p_distill", 1.0, true], ["p_coalstove", 1.0, true], ["p_tannour", 0.9, false], ["p_cauldron", 0.7, false],
	["p_copperbasin", 0.4, false], ["p_claypots", 0.6, false], ["p_bookpress", 1.1, true], ["p_paperpress", 1.2, true],
	["p_inkpots", 0.25, false], ["p_chisels", 0.3, false], ["p_handsaw", 0.4, false], ["p_carpenterbench", 0.9, true],
	["p_cart", 1.0, true], ["p_chest2", 0.8, true], ["p_cabinet2", 1.8, true], ["p_lectern2", 1.2, true],
	["p_readingdesk", 0.9, true], ["p_scrollrack", 1.8, true], ["p_foldtable", 0.8, true], ["p_stonebench", 0.5, true],
	["p_bronzemirror", 0.6, true], ["p_candelabra", 1.6, false], ["p_oillamp", 0.3, false], ["p_magnifier", 0.2, false],
	["p_scale", 0.8, true], ["p_stoneballs", 0.5, false], ["p_stonedisc", 0.3, false], ["p_leverstand", 1.1, true],
	["p_pressuregauge", 0.6, true], ["p_radiobox", 0.5, true], ["p_radiohorn", 0.8, false], ["p_trafficpost", 2.2, false],
	["p_sluicegate", 1.8, true], ["p_steampipe", 1.5, false], ["p_waterchannel", 0.4, true], ["p_leatherbag", 0.4, false],
	["p_globe2", 0.7, false],
]

const CENTER := [["p_readingdesk", 0.9], ["p_lectern2", 1.2], ["p_foldtable", 0.8], ["p_stonebench", 0.5],
	["p_scrollrack", 1.8], ["p_chest2", 0.8], ["p_bookpress", 1.1], ["p_candelabra", 1.6], ["p_scale", 0.8],
	["p_cart", 1.0], ["p_claypots", 0.6], ["p_copperglobe", 0.8], ["p_carpenterbench", 0.9], ["p_paperpress", 1.2]]

func center_set(c: Vector3, w: float, d: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var z := -d / 2.0 + 3.0
	while z < d / 2.0 - 2.5:
		for xs in [-1.0, 1.0]:
			var x: float = xs * (3.0 + rng.randf() * 1.3)
			if abs(abs(x) - 6.0) < 1.0:
				x = xs * 3.4
			var it: Array = CENTER[rng.randi() % CENTER.size()]
			glb(it[0], c + Vector3(x, 0, z + rng.randf_range(-0.8, 0.8)), it[1], rng.randf() * TAU)
		if rng.randf() < 0.5:
			glb("p_rug2", c + Vector3(0, 0.02, z), 0.04, 0.0)
		z += 2.0

func light(p: Vector3, e := 2.0, r := 14.0, c := Color(1.0, 0.66, 0.32), sh := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_energy = e
	l.omni_range = r
	l.light_color = c
	l.shadow_enabled = sh
	add_child(l)
	flames.append([l, e, randf() * 10.0])
	return l

# ---- غرفة: جدران بفتحات أبواب (side: n,s,e,w -> عرض الباب) ----
func room(c: Vector3, w: float, d: float, h: float, doors: Dictionary, wall := "wall", floor := "cobble") -> void:
	var wm := mat(wall, 0.15)
	var t := 1.2
	box(c + Vector3(0, -0.25, 0), Vector3(w + t * 2, 0.5, d + t * 2), mat(floor, 0.055, Color(0.82, 0.74, 0.62)))
	box(c + Vector3(0, h + 0.25, 0), Vector3(w + t * 2, 0.5, d + t * 2), mat("wood", 0.12, Color(0.55, 0.5, 0.45)))
	for side in ["n", "s", "e", "w"]:
		var horiz: bool = side == "n" or side == "s"
		var len := w if horiz else d
		var sgn := -1.0 if (side == "n" or side == "w") else 1.0
		var off := (d if horiz else w) / 2.0 + t / 2.0
		var dw: float = doors.get(side, 0.0)
		var pos := c + (Vector3(0, h / 2.0, sgn * off) if horiz else Vector3(sgn * off, h / 2.0, 0))
		if dw <= 0.0:
			box(pos, Vector3(len + t * 2, h, t) if horiz else Vector3(t, h, len + t * 2), wm)
		else:
			var seg := (len + t * 2 - dw) / 2.0
			var sh := Vector3(seg, h, t) if horiz else Vector3(t, h, seg)
			var o := (dw + seg) / 2.0
			box(pos + (Vector3(-o, 0, 0) if horiz else Vector3(0, 0, -o)), sh, wm)
			box(pos + (Vector3(o, 0, 0) if horiz else Vector3(0, 0, o)), sh, wm)
			var lh := h - 4.2
			var lt := Vector3(dw, lh, t) if horiz else Vector3(t, lh, dw)
			box(pos + Vector3(0, (h - lh) / 2.0, 0), lt, wm)

func column(p: Vector3, h: float) -> void:
	var sm := mat("sandB", 0.2)
	cyl(p + Vector3(0, h / 2.0, 0), 0.45, h, sm, true)
	cyl(p + Vector3(0, 0.2, 0), 0.65, 0.4, sm)
	cyl(p + Vector3(0, h - 0.2, 0), 0.65, 0.4, sm)

func tripod(p: Vector3) -> void:
	var wd := plain(Color(0.25, 0.17, 0.1), 0.8)
	for i in 3:
		var a := TAU * i / 3.0
		var leg := cyl(p + Vector3(cos(a) * 0.28, 0.9, sin(a) * 0.28), 0.04, 1.8, wd)
		leg.rotation = Vector3(sin(a) * 0.16, 0, -cos(a) * 0.16)
	cyl(p + Vector3(0, 1.78, 0), 0.34, 0.16, plain(Color(0.5, 0.3, 0.12), 0.4, 0.8))
	var f := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.5
	f.mesh = s
	f.material_override = plain(lamp_at(p.z), 1.0, 0.0, 4.0)
	f.position = p + Vector3(0, 2.05, 0)
	add_child(f)
	light(p + Vector3(0, 2.3, 0), 2.4, 15.0, lamp_at(p.z))

func lantern(p: Vector3, hang: float, sh := false) -> void:
	cyl(p + Vector3(0, hang / 2.0 + 0.25, 0), 0.015, hang, plain(Color(0.35, 0.3, 0.25), 0.5, 0.9), false, 6)
	var fl := MeshInstance3D.new()
	var fs := SphereMesh.new()
	fs.radius = 0.09
	fs.height = 0.22
	fl.mesh = fs
	fl.material_override = plain(lamp_at(p.z), 1.0, 0.0, 6.0)
	fl.position = p
	add_child(fl)
	var lnm: String = ["p28", "h28", "p45", "h45", "p44", "h44", "p47", "h47"][int(abs(p.x * 3.0 + p.z)) % 8]
	if not glb(lnm, p - Vector3(0, 0.42, 0), 0.95) and not load_model("Lantern_01", p - Vector3(0, 0.42, 0), 1.0, 0.0, 0.95):
		box(p + Vector3(0, 0, 0), Vector3(0.38, 0.5, 0.38), plain(lamp_at(p.z), 0.7, 0.0, 2.6), false)
		box(p + Vector3(0, 0.33, 0), Vector3(0.5, 0.1, 0.5), plain(Color(0.4, 0.28, 0.1), 0.4, 0.8), false)
	light(p, 1.8, 13.0, lamp_at(p.z), sh)

func brazier(p: Vector3, face: float) -> void:
	box(p, Vector3(0.9, 0.18, 0.5), plain(Color(0.3, 0.2, 0.1), 0.5, 0.8), false)
	var refl := cyl(p + Vector3(0, 0.45, 0), 0.42, 0.04, plain(Color(0.85, 0.5, 0.25), 0.2, 1.0), false, 24)
	refl.rotation = Vector3(PI / 2, 0, 0)
	refl.rotation.y = face
	var f := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.17
	s.height = 0.4
	f.mesh = s
	f.material_override = plain(lamp_at(p.z), 1.0, 0.0, 4.0)
	f.position = p + Vector3(0, 0.3, 0)
	add_child(f)
	light(p + Vector3(0, 0.6, 0), 1.6, 11.0, lamp_at(p.z))

func cog(p: Vector3, r: float, teeth: int, axis: Vector3, spd: float) -> void:
	var g := Node3D.new()
	g.position = p
	var cm := plain(Color(0.5, 0.34, 0.2), 0.4, 0.95)
	var dk := plain(Color(0.3, 0.22, 0.15), 0.5, 0.9)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r * 0.82
	tm.outer_radius = r
	ring.mesh = tm
	ring.material_override = cm
	ring.scale = Vector3(1, 1.6, 1)
	g.add_child(ring)
	for i in 6:
		var sp := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(r * 1.7, 0.1, r * 0.12)
		sp.mesh = b
		sp.material_override = dk
		sp.rotation.y = PI * i / 6.0
		g.add_child(sp)
	var hub := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r * 0.2
	c.bottom_radius = r * 0.2
	c.height = 0.5
	hub.mesh = c
	hub.material_override = cm
	g.add_child(hub)
	for i in teeth:
		var a := TAU * i / teeth
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(r * 0.22, 0.2, r * 0.26)
		t.mesh = b
		t.material_override = cm
		t.position = Vector3(cos(a) * (r + r * 0.06), 0, sin(a) * (r + r * 0.06))
		t.rotation.y = -a
		g.add_child(t)
	add_child(g)
	g.rotation = Vector3(PI / 2, 0, 0)
	gears.append([g, spd])

func beams(c: Vector3, w: float, d: float, h: float) -> void:
	var wm := mat("wood", 0.3)
	var n := int(d / 3.0)
	for i in n + 1:
		box(Vector3(c.x, h - 0.35, c.z - d / 2.0 + i * d / n), Vector3(w, 0.35, 0.4), wm, false)
	for x in [-w / 4.0, w / 4.0]:
		box(Vector3(c.x + x, h - 0.75, c.z), Vector3(0.5, 0.4, d), wm, false)

func arch(c: Vector3, w: float, spring: float, th: float, yaw: float) -> void:
	var a := w / 2.0
	var R := w * 0.75
	var Ri := R - th
	var t0 := acos((a - R) / R)
	var ti0 := acos((a - R) / Ri)
	var N := 12
	var ol: Array = []
	var il: Array = []
	for i in N + 1:
		var f := float(i) / N
		var t := lerpf(PI, t0, f)
		ol.append(Vector2(-a + R + R * cos(t), R * sin(t)))
		var u := lerpf(PI, ti0, f)
		il.append(Vector2(-a + R + Ri * cos(u), Ri * sin(u)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d := 0.9
	for hf in [1.0, -1.0]:
		for i in N:
			var o0: Vector2 = ol[i]
			var o1: Vector2 = ol[i + 1]
			var i0: Vector2 = il[i]
			var i1: Vector2 = il[i + 1]
			var V := func(p: Vector2, z: float) -> Vector3: return Vector3(p.x * hf, p.y, z)
			for q in [[V.call(o0, 0.0), V.call(o1, 0.0), V.call(i1, 0.0), V.call(i0, 0.0)], [V.call(o0, d), V.call(o1, d), V.call(i1, d), V.call(i0, d)], [V.call(o0, 0.0), V.call(o1, 0.0), V.call(o1, d), V.call(o0, d)], [V.call(i0, 0.0), V.call(i1, 0.0), V.call(i1, d), V.call(i0, d)]]:
				for k in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(q[k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var am := mat("plaster", 0.2).duplicate() as StandardMaterial3D
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = am
	mi.position = c + Vector3(0, spring, -0.45)
	mi.rotation.y = yaw
	add_child(mi)

func channel(a: Vector3, b: Vector3, w: float) -> MeshInstance3D:
	var mid := (a + b) / 2.0
	var len := a.distance_to(b)
	var stone := mat("plaster", 0.3)
	box(mid + Vector3(0, -0.2, 0), Vector3(len, 0.4, w + 1.2), stone)
	box(mid + Vector3(0, 0.15, w / 2.0 + 0.3), Vector3(len, 0.5, 0.6), stone)
	box(mid + Vector3(0, 0.15, -w / 2.0 - 0.3), Vector3(len, 0.5, 0.6), stone)
	var wn := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(len, w)
	wn.mesh = q
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode blend_mix,specular_schlick_ggx;\nuniform vec3 deep=vec3(.03,.16,.2);\nuniform vec3 shallow=vec3(.12,.45,.5);\nvoid fragment(){float t=TIME*.5;float w1=sin(UV.x*60.+t*4.+sin(UV.y*20.+t)*2.);float w2=sin(UV.x*35.-t*3.+UV.y*25.);float cau=pow(abs(sin(UV.x*90.+w1*2.)*sin(UV.y*30.+w2*2.)),.6);vec3 n=normalize(vec3(w1*.05,1.,w2*.05));NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);ALBEDO=mix(deep,shallow,.35+.4*cau);ALPHA=.88;ROUGHNESS=.04;SPECULAR=1.;METALLIC=.2;EMISSION=shallow*(.25*cau+f*.3);}"
	sm.shader = sh
	wn.material_override = sm
	wn.position = mid + Vector3(0, 0.02, 0)
	add_child(wn)
	return wn

func manuscript(p: Vector3) -> void:
	box(p + Vector3(0, 0.55, 0), Vector3(1.0, 1.1, 0.7), plain(Color(0.35, 0.22, 0.12), 0.7))
	var pg := box(p + Vector3(0, 1.14, 0), Vector3(0.8, 0.05, 0.5), plain(Color(0.9, 0.82, 0.62), 0.9, 0.0, 0.25), false)
	pg.rotation.x = -0.25

func build_puzzle() -> void:
	var wd := mat("wood", 0.4)
	# بوابة مجرى (تُرفع)
	gate = Node3D.new()
	gate.position = Vector3(0, 0.7, -50)
	add_child(gate)
	var gm := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(0.4, 1.8, 3.2)
	gm.mesh = gb
	gm.material_override = wd
	gate.add_child(gm)
	# رافعة
	box(Vector3(0, 0.55, -47.4), Vector3(0.6, 1.1, 0.6), mat("plaster", 0.3), true)
	lever_arm = Node3D.new()
	lever_arm.position = Vector3(0, 1.15, -47.4)
	add_child(lever_arm)
	var la := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(0.12, 0.9, 0.12)
	la.mesh = lb
	la.material_override = plain(Color(0.5, 0.3, 0.12), 0.5, 0.6)
	la.position.y = 0.45
	lever_arm.add_child(la)
	lever_arm.rotation.x = -0.7
	# دولاب الماء
	wheel = Node3D.new()
	wheel.position = Vector3(-8, 1.9, -50)
	add_child(wheel)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.5
	tm.outer_radius = 1.75
	ring.mesh = tm
	ring.material_override = wd
	ring.rotation.x = PI / 2
	wheel.add_child(ring)
	for i in 8:
		var a := TAU * i / 8.0
		var sp := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.18, 3.4, 0.18)
		sp.mesh = sb
		sp.material_override = wd
		sp.rotation.z = a
		wheel.add_child(sp)
		var pd := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.5, 0.7, 2.6)
		pd.mesh = pb
		pd.material_override = wd
		pd.position = Vector3(cos(a) * 1.7, sin(a) * 1.7, 0)
		pd.rotation.z = a
		wheel.add_child(pd)
	for z in [-52.2, -47.8]:
		box(Vector3(-8, 1.2, z), Vector3(0.6, 2.4, 0.6), mat("plaster", 0.3))
	# بوابة حجرية ثقيلة تُفتح بعد تشغيل الآلة
	slab = box(Vector3(0, 2.1, -68.6), Vector3(5, 4.2, 0.8), mat("plaster", 0.2, Color(0.8, 0.75, 0.7)))
	room(Vector3(0, 0, -77), 5, 14, 5.5, {"s": 5.0, "n": 3.6}, "plaster", "cobble")
	tripod(Vector3(-1.6, 0, -72))
	lantern(Vector3(0, 4.2, -77), 1.2)
	manuscript(Vector3(0, 0, -81))

func build_workshop() -> void:
	var c := Vector3(0, 0, -96)
	room(c, 22, 22, 9, {"s": 3.6, "n": 4.0}, "sandB", "brownf")
	beams(c, 22.0, 22.0, 9.0)
	var cop := plain(Color(0.72, 0.42, 0.2), 0.35, 0.8)
	for z in [-90.0, -102.0]:
		var p := cyl(Vector3(0, 6.5, z), 0.35, 20.0, cop)
		p.rotation.z = PI / 2
	for x in [-9.0, 9.0]:
		cyl(Vector3(x, 3.5, -96), 0.4, 7.0, cop)
		cog(Vector3(x * 0.9, 3.2, -100), 1.6, 12, Vector3.RIGHT if x < 0 else Vector3.LEFT, 0.5)
	cog(Vector3(0, 6.2, -104.5), 2.2, 14, Vector3.FORWARD, -0.35)
	for p in [Vector3(-9, 0, -90), Vector3(9, 0, -90), Vector3(-9, 0, -103), Vector3(9, 0, -103)]:
		tripod(p)
	lantern(Vector3(0, 7.0, -96), 1.5)
	props(c, 22, 22, 56, 33)
	center_set(c, 22, 22, 7)
	niches(c, 22, 22, 9)
	box(radio_pos + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.0), mat("wood", 0.4), true)
	box(radio_pos + Vector3(0, 1.1, 0), Vector3(1.0, 0.5, 0.5), mat("wood", 0.4, Color(0.5, 0.4, 0.3)), false)
	radio_dial = Node3D.new()
	radio_dial.position = radio_pos + Vector3(0.1, 1.12, 0.27)
	add_child(radio_dial)
	var dm := cyl(Vector3.ZERO, 0.16, 0.06, cop)
	remove_child(dm)
	dm.rotation.x = PI / 2
	radio_dial.add_child(dm)
	var nd := MeshInstance3D.new()
	var nb := BoxMesh.new()
	nb.size = Vector3(0.03, 0.14, 0.04)
	nd.mesh = nb
	nd.material_override = plain(Color(0.1, 0.07, 0.04))
	nd.position = Vector3(0, 0.08, 0.04)
	radio_dial.add_child(nd)
	var rl := OmniLight3D.new()
	rl.position = radio_pos + Vector3(0, 2.0, 0.6)
	rl.light_color = Color(1.0, 0.7, 0.35)
	rl.light_energy = 1.2
	rl.omni_range = 7.0
	add_child(rl)
	radio_slab = box(Vector3(0, 2.2, -107.6), Vector3(4.0, 4.4, 0.8), mat("plaster", 0.2, Color(0.8, 0.75, 0.7)))

func setup_radio_audio() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.2
	var pl := AudioStreamPlayer3D.new()
	pl.stream = gen
	pl.position = radio_pos + Vector3(0, 1.2, 0)
	pl.unit_size = 4.0
	pl.max_distance = 14.0
	add_child(pl)
	pl.play()
	radio_pb = pl.get_stream_playback()

func pump_radio() -> void:
	if radio_pb == null: return
	var d: float = clamp(abs(freq - TARGET_FREQ) / 8.0, 0.0, 1.0)
	var amp := 0.0 if radio_done else 0.05 + 0.25 * d
	var n: int = radio_pb.get_frames_available()
	for i in n:
		var v := randf_range(-1.0, 1.0) * amp
		if int(Time.get_ticks_msec() / 90) % 7 == 0 and not radio_done: v *= 0.3
		radio_pb.push_frame(Vector2(v, v))

func star_tex() -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	img.fill(Color(0.06, 0.11, 0.17))
	var gold := Color(0.85, 0.68, 0.3)
	var pts := []
	for k in 2:
		var ring := []
		for i in 4:
			var a := PI / 4.0 * k + i * PI / 2.0
			ring.append(Vector2(n / 2.0 + cos(a) * n * 0.42, n / 2.0 + sin(a) * n * 0.42))
		pts.append(ring)
	for ring in pts:
		for i in 4:
			_line(img, ring[i], ring[(i + 1) % 4], gold)
	for i in 64:
		var a1 := TAU * i / 64.0
		var a2 := TAU * (i + 1) / 64.0
		_line(img, Vector2(n / 2.0 + cos(a1) * n * 0.2, n / 2.0 + sin(a1) * n * 0.2), Vector2(n / 2.0 + cos(a2) * n * 0.2, n / 2.0 + sin(a2) * n * 0.2), gold)
	for i in 8:
		var a := TAU * i / 8.0
		_line(img, Vector2(n / 2.0 + cos(a) * n * 0.2, n / 2.0 + sin(a) * n * 0.2), Vector2(n / 2.0 + cos(a) * n * 0.42, n / 2.0 + sin(a) * n * 0.42), gold)
	for e in [[Vector2(2, 2), Vector2(n - 3, 2)], [Vector2(n - 3, 2), Vector2(n - 3, n - 3)], [Vector2(n - 3, n - 3), Vector2(2, n - 3)], [Vector2(2, n - 3), Vector2(2, 2)]]:
		_line(img, e[0], e[1], gold)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var steps := int(a.distance_to(b)) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		for dx in 2:
			for dy in 2:
				var x := int(p.x) + dx
				var y := int(p.y) + dy
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, c)

func build_streets() -> void:
	var c := Vector3(0, 0, -190)
	room(c, 44, 108, 16, {"s": 5.0, "n": 8.0}, "sandB", "cobble")
	beams(c, 44.0, 108.0, 16.0)
	var road := mat("cobble", 0.12, Color(0.34, 0.32, 0.3))
	box(Vector3(0, 0.03, -190), Vector3(15.0, 0.06, 108.0), road, false)
	box(Vector3(0, 0.03, -190), Vector3(44.0, 0.06, 15.0), road, false)
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	box(Vector3(0, 0.08, -163), Vector3(0.12, 0.04, 50.0), brass, false)
	box(Vector3(0, 0.08, -217), Vector3(0.12, 0.04, 50.0), brass, false)
	box(Vector3(-15, 0.08, -190), Vector3(28.0, 0.04, 0.12), brass, false)
	box(Vector3(15, 0.08, -190), Vector3(28.0, 0.04, 0.12), brass, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for z in range(-140, -244, -8):
		column(Vector3(-20.5, 0, z), 15.6)
		column(Vector3(20.5, 0, z), 15.6)
	for z in range(-146, -244, -12):
		for sd in [-1.0, 1.0]:
			var yaw: float = -float(sd) * PI / 2.0
			var nm: String = ["p_oakdoor", "p_horseshoearch", "p_oakdoor", "p_irongate"][rng.randi() % 4]
			glb(nm, Vector3(sd * 21.4, 0, z - 4.0), {"p_oakdoor": 4.4, "p_horseshoearch": 7.0, "p_irongate": 4.6}[nm], yaw)
			glb("p_mashrabiya", Vector3(sd * 21.5, 6.0, z - 4.0), 4.6, yaw)
			glb("p_muqarnas", Vector3(sd * 21.3, 11.0, z - 4.0), 3.4, yaw)
	for z in [-150.0, -170.0, -210.0, -232.0]:
		for sd in [-1.0, 1.0]:
			lantern(Vector3(sd * 8.0, 13.0, z), 3.0, false)
	for z in [-160.0, -190.0, -220.0]:
		light(Vector3(0, 12.0, z), 2.2, 24.0, Color(1.0, 0.85, 0.6), false)
		glb("p_chandelier", Vector3(0, 10.2, z), 2.4)
	for z in [-150.0, -176.0, -204.0, -230.0]:
		for sd in [-1.0, 1.0]:
			glb("p_radiohorn", Vector3(sd * 9.5, 5.0, z), 1.4, -float(sd) * PI / 2.0)
	for sd in [-1.0, 1.0]:
		glb("p_armillary", Vector3(sd * 14.0, 0, -190), 4.5)
		cyl(Vector3(sd * 14.0, 0.4, -170), 1.8, 0.8, stone_mat(Color(1.0, 0.92, 0.78)), true, 20)
		cyl(Vector3(sd * 14.0, 0.76, -170), 1.6, 0.06, plain(Color(0.2, 0.45, 0.6), 0.1, 0.3, 0.4), false, 20)
		furn("i183", Vector3(sd * 14.0, 0.8, -170), 1.0, 0.4, -float(sd) * PI / 2.0)
		furn("i186", Vector3(sd * 14.0, 0, -210), 3.0, 0.5, -float(sd) * PI / 2.0)
	for z in range(-146, -240, -18):
		for sd in [-1.0, 1.0]:
			light(Vector3(sd * 12.0, 11.0, z), 3.2, 20.0, Color(1.0, 0.8, 0.5), false)
			box(Vector3(sd * 12.0, 14.6, z), Vector3(1.6, 0.12, 4.0), plain(Color(1.0, 0.7, 0.35), 1.0, 0.0, 1.5), false)
	var curb := plain(Color(0.55, 0.45, 0.32), 0.7, 0.1)
	for sd in [-1.0, 1.0]:
		box(Vector3(sd * 7.7, 0.1, -190), Vector3(0.4, 0.2, 108.0), curb, false)
	for z in [-190.0]:
		box(Vector3(-15, 0.1, z + 7.7), Vector3(28.0, 0.2, 0.4), curb, false)
		box(Vector3(15, 0.1, z + 7.7), Vector3(28.0, 0.2, 0.4), curb, false)
		box(Vector3(-15, 0.1, z - 7.7), Vector3(28.0, 0.2, 0.4), curb, false)
		box(Vector3(15, 0.1, z - 7.7), Vector3(28.0, 0.2, 0.4), curb, false)
	var stone := mat("sandB", 0.2)
	for bz in [-160.0, -222.0]:
		box(Vector3(0, 5.2, bz), Vector3(44.0, 0.7, 5.0), stone, false)
		box(Vector3(0, 6.1, bz - 2.3), Vector3(44.0, 0.18, 0.2), brass, false)
		box(Vector3(0, 6.1, bz + 2.3), Vector3(44.0, 0.18, 0.2), brass, false)
		for px in [-10.0, 10.0]:
			box(Vector3(px, 2.6, bz), Vector3(1.6, 5.2, 4.0), stone, true)
		box(Vector3(0, 4.8, bz), Vector3(30.0, 0.08, 0.5), plain(Color(1.0, 0.72, 0.38), 1.0, 0.0, 2.0), false)
		light(Vector3(0, 4.2, bz), 2.4, 14.0, Color(1.0, 0.8, 0.5), false)
	for off in [Vector3(0, 10.5, -190), Vector3(-3.2, 12.0, -187), Vector3(3.2, 12.0, -193)]:
		var hs := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 1.1
		hm.height = 2.2
		hs.mesh = hm
		hs.material_override = plain(Color(1.0, 0.75, 0.4), 0.6, 0.0, 2.4)
		hs.position = off
		add_child(hs)
		cyl(off + Vector3(0, (15.8 - off.y) / 2.0 + 1.0, 0), 0.03, 15.8 - off.y, brass, false, 6)
	light(Vector3(0, 9.0, -190), 3.5, 22.0, Color(1.0, 0.8, 0.5), false)
	for bp in BC_POSTS:
		cyl(bp + Vector3(0, 0.9, 0), 0.1, 1.8, brass, false, 10)
		glb("p_radiobox", bp + Vector3(0, 1.8, 0), 0.7)
		var bl := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.12
		bm.height = 0.24
		bl.mesh = bm
		bl.material_override = plain(Color(1.0, 0.75, 0.3), 1.0, 0.0, 2.4)
		bl.position = bp + Vector3(0, 2.7, 0)
		add_child(bl)
	props(c, 40, 108, 90, 77)
	# إشارات المرور الميكانيكية الأربع
	for cx in [-8.5, 8.5]:
		for cz in [-198.5, -181.5]:
			var pp := Vector3(cx, 0, cz)
			cyl(Vector3(cx, 1.7, cz), 0.09, 3.4, brass, false, 10)
			box(Vector3(cx, 3.1, cz), Vector3(0.5, 0.9, 0.3), brass, false)
			var ind := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.16
			sm.height = 0.32
			ind.mesh = sm
			ind.material_override = plain(Color(0.9, 0.2, 0.1), 1.0, 0.0, 3.0)
			ind.position = pp + Vector3(0, 3.4, 0)
			add_child(ind)
			st_posts.append([pp, ind, false])
	# المركبات الآلية (بلا ملامح) على أربعة مسارات
	for lane in [-3.5, 3.5]:
		for ax in [0, 1]:
			var d := 1.0 if lane < 0 else -1.0
			for k in 4:
				var t := -45.0 + k * 25.0 + rng.randf() * 5.0
				var nm: String = ["p_cart", "p_cart"][k % 2]
				if nm != "" and make_cart(0.0 if ax == 0 else PI / 2.0):
					var vn: Node3D = last_glb
					vehicles.append([vn, ax, d, lane, t])
					place_vehicle(vehicles[vehicles.size() - 1])
					if ax == 0 and k % 2 == 0 and glb("p_radiohorn", Vector3(0, 0, -190), 1.4, 0.0):
						vehicles[vehicles.size() - 1].append(last_glb)
						place_vehicle(vehicles[vehicles.size() - 1])

func update_broadcast(dt: float) -> void:
	if vehicles.is_empty():
		return
	if bc_lbl == null:
		bc_lbl = Label.new()
		bc_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
		bc_lbl.offset_left = -330
		bc_lbl.offset_right = 330
		bc_lbl.offset_top = 80
		bc_lbl.custom_minimum_size = Vector2(660, 0)
		bc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bc_lbl.text_direction = Control.TEXT_DIRECTION_RTL
		bc_lbl.add_theme_font_override("font", Gov.font)
		bc_lbl.add_theme_font_size_override("font_size", 24)
		bc_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62))
		bc_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		bc_lbl.add_theme_constant_override("outline_size", 8)
		quest.get_parent().add_child(bc_lbl)
	if bc_got:
		bc_lbl.text = ""
		return
	var near_post := false
	for pp in BC_POSTS:
		if player.global_position.distance_to(pp) < 3.6:
			for v in vehicles:
				if v.size() > 5 and (v[0] as Node3D).global_position.distance_to(pp) < 14.0:
					near_post = true
	if near_post and st_fixed:
		bc_prog += dt
		var n := int(bc_text.length() * clampf(bc_prog / 8.0, 0.0, 1.0))
		bc_lbl.text = "📻  " + bc_text.substr(0, n)
		if bc_prog >= 8.0:
			bc_got = true
			sfx("bc_hadith", Vector3.INF, -3.0)
			bc_lbl.text = ""
			Gov.toast.emit("دُوِّن الحديث في دفتر التحصيل")
			save_game()
	else:
		bc_lbl.text = ""

func cone(p: Vector3, r: float, h: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = m
	mi.position = p
	add_child(mi)
	return mi

func dome(p: Vector3, r: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	mi.mesh = sm
	mi.material_override = m
	mi.position = p
	add_child(mi)
	return mi

var doors: Array = []
const FURN := [["p_cabinet2", 2.0], ["p_chest2", 0.8], ["p_readingdesk", 1.0], ["p_foldtable", 0.8], ["p_claypots", 0.7], ["p_scrollrack", 1.6], ["p_lectern2", 1.3], ["p_copperbasin", 0.5], ["p_tannour", 1.0], ["p_oillamp", 0.5]]

func ramp(c: Vector3, ln: float, wd: float, rz: float, m: Material) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(ln, 0.5, wd)
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bs.size
	mi.mesh = bm
	mi.material_override = m
	sb.add_child(mi)
	sb.position = c
	sb.rotation.z = rz
	add_child(sb)

func house(x: float, z: float, y0: float, w: float, d: float, h: float, sd: float, wallm: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(x * 31.0 + z * 17.0)) + 7
	var fh := 3.6
	var nf: int = maxi(1, int(h / fh))
	var th: float = nf * fh
	var trim := plain(Color(0.45, 0.32, 0.18), 0.6, 0.1)
	var woodm := plain(Color(0.42, 0.28, 0.15), 0.8)
	var slabm: Material = stone_mat(Color(0.62, 0.5, 0.36))
	box(Vector3(x - sd * (w / 2.0 - 0.2), y0 + th / 2.0, z), Vector3(0.4, th, d), wallm, true)
	for s in [-1.0, 1.0]:
		box(Vector3(x, y0 + th / 2.0, z + s * (d / 2.0 - 0.2)), Vector3(w, th, 0.4), wallm, true)
		var seg: float = d / 2.0 - 0.9
		box(Vector3(x + sd * (w / 2.0 - 0.2), y0 + th / 2.0, z + s * (0.9 + seg / 2.0)), Vector3(0.4, th, seg), wallm, true)
	box(Vector3(x + sd * (w / 2.0 - 0.2), y0 + 2.8 + (th - 2.8) / 2.0, z), Vector3(0.4, th - 2.8, 1.8), wallm, true)
	box(Vector3(x, y0 + th + 0.15, z), Vector3(w, 0.3, d), slabm, true)
	box(Vector3(x, y0 + th + 0.6, z), Vector3(w + 0.5, 0.6, d + 0.5), trim, false)
	if rng.randf() < 0.35:
		dome(Vector3(x, y0 + th + 0.9, z), minf(w, d) / 3.0, plain(Color(0.25, 0.45, 0.4), 0.4, 0.3))
	var r2 := RandomNumberGenerator.new()
	r2.seed = int(absf(x * 13.0 + z * 29.0)) + 3
	var sty: int = r2.randi() % 4
	var ry: float = y0 + th + 0.9
	if sty == 1:
		for k in range(int(w / 1.6)):
			var bx: float = x - w / 2.0 + 0.8 + k * 1.6
			box(Vector3(bx, ry + 0.15, z - d / 2.0 + 0.2), Vector3(0.8, 0.7, 0.4), wallm, false)
			box(Vector3(bx, ry + 0.15, z + d / 2.0 - 0.2), Vector3(0.8, 0.7, 0.4), wallm, false)
	elif sty == 2:
		box(Vector3(x - sd * 1.0, ry + 1.3, z), Vector3(w * 0.45, 2.6, d * 0.4), wallm, true)
		box(Vector3(x - sd * 1.0, ry + 2.75, z), Vector3(w * 0.5, 0.3, d * 0.45), trim, false)
		cyl(Vector3(x + sd * (w / 4.0), ry + 0.8, z + d / 4.0), 0.9, 1.6, plain(Color(0.55, 0.38, 0.22), 0.6, 0.5), true, 14)
	elif sty == 3 and nf >= 2:
		var by: float = y0 + fh + 0.1
		box(Vector3(x + sd * (w / 2.0 + 0.6), by, z), Vector3(1.4, 0.2, d * 0.45), slabm, true)
		box(Vector3(x + sd * (w / 2.0 + 1.25), by + 0.55, z), Vector3(0.1, 0.9, d * 0.45), trim, false)
		for sbz in [-1.0, 1.0]:
			box(Vector3(x + sd * (w / 2.0 + 0.6), by - 0.55, z + sbz * d * 0.2), Vector3(0.2, 1.1, 0.2), trim, false)
	var zb0: float = z - d / 2.0 + 0.4
	var zb1: float = zb0 + 1.8
	var ln: float = w - 3.0
	var t0: float = -w / 2.0 + 0.6
	var t1: float = t0 + ln
	var th_a: float = atan2(fh, ln)
	for k in range(1, nf):
		var yy: float = y0 + k * fh - 0.15
		var za: float = zb1
		var zbend: float = z + d / 2.0 - 0.4
		box(Vector3(x, yy, (za + zbend) / 2.0), Vector3(w - 0.8, 0.3, zbend - za), slabm, true)
		var lt: float = w / 2.0 - 0.4 - t1
		box(Vector3(x + sd * (t1 + lt / 2.0), yy, zb0 + 0.9), Vector3(lt, 0.3, 1.8), slabm, true)
	for k in range(0, nf - 1):
		var tm: float = (t0 + t1) / 2.0
		var nx: float = -sd * sin(th_a)
		var ny: float = cos(th_a)
		var mid := Vector3(x + sd * tm, y0 + k * fh + fh / 2.0, zb0 + 0.9)
		ramp(mid - 0.25 * Vector3(nx, ny, 0.0), sqrt(ln * ln + fh * fh) + 0.2, 1.8, sd * th_a, woodm)
	var pv := Node3D.new()
	pv.position = Vector3(x + sd * (w / 2.0 - 0.2), y0, z + 0.9)
	add_child(pv)
	var db := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(0.12, 2.8, 1.8)
	dcs.shape = dbs
	db.add_child(dcs)
	var dmi := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = dbs.size
	dmi.mesh = dbm
	dmi.material_override = woodm
	db.add_child(dmi)
	db.position = Vector3(0, 1.4, -0.9)
	pv.add_child(db)
	if ResourceLoader.exists("res://fac/i186.png"):
		var dm := StandardMaterial3D.new()
		dm.albedo_texture = load("res://fac/i186.png")
		dm.roughness = 0.8
		dmi.material_override = dm
	doors.append({"pv": pv, "open": false, "sd": sd, "pos": Vector3(x + sd * (w / 2.0), y0 + 1.0, z)})
	house_r.append([Rect2(x - w / 2.0 + 0.5, z - d / 2.0 + 0.5, w - 1.0, d - 1.0), y0])
	var rugc := [Color(0.5, 0.15, 0.12), Color(0.12, 0.3, 0.35), Color(0.45, 0.35, 0.12)]
	for k in nf:
		var by: float = y0 + k * fh
		box(Vector3(x - sd * 0.5, by + 0.03, z + 1.5), Vector3(w * 0.45, 0.05, d * 0.35), plain(rugc[rng.randi() % 3], 0.95), false)
		var nfu: int = 3 + rng.randi() % 2
		var zz: float = z + d / 2.0 - 0.7
		for q in nfu:
			var f: Array = STOR[rng.randi() % STOR.size()]
			var tt: float = lerpf(-w / 2.0 + 1.6, w / 2.0 - 2.0, (q + 0.5) / float(nfu + 1))
			furn(str(f[0]), Vector3(x + sd * tt, by + 0.05, zz), float(f[1]), float(f[2]), PI)
		var lf: Array = LAMPF[rng.randi() % LAMPF.size()]
		furn(str(lf[0]), Vector3(x + sd * (w / 2.0 - 1.8), by + 0.05, zz), float(lf[1]), float(lf[2]), PI)
		var tb: Array = TABS[rng.randi() % TABS.size()]
		var wx: float = x - sd * (w / 2.0 - 1.0)
		var tz0: float = z + rng.randf_range(-1.0, 0.5)
		var wy: float = sd * PI / 2.0
		furn(str(tb[0]), Vector3(wx, by + 0.05, tz0), float(tb[1]), float(tb[2]), wy)
		var sm: Array = SMALLS[rng.randi() % SMALLS.size()]
		furn(str(sm[0]), Vector3(wx, by + 0.05 + float(tb[1]), tz0), float(sm[1]), float(sm[2]), wy)
		var st1: Array = SEATS[rng.randi() % SEATS.size()]
		furn(str(st1[0]), Vector3(wx, by + 0.05, tz0 + 1.7), float(st1[1]), float(st1[2]), wy)
		fac_quad(str(WALLD[rng.randi() % WALLD.size()]), Vector3(x - sd * (w / 2.0 - 0.45), by + 1.2, z + rng.randf_range(-1.5, 1.5)), 1.0, sd * PI / 2.0)
	light(Vector3(x, y0 + 2.8, z), 1.6, 9.0, Color(1.0, 0.8, 0.5), false)
	var fx: float = x + sd * (w / 2.0 + 0.02)
	var yaw: float = sd * PI / 2.0
	for fz in [-3.6, 0.0, 3.6]:
		fac_quad("i142", Vector3(fx + sd * 0.03, y0 + th - 0.9, z + fz), 0.55, yaw)
	for fl in range(0, nf):
		fac_quad("i145", Vector3(fx + sd * 0.02, y0 + fh * fl + 0.6, z + 3.2), 2.2, yaw)
		fac_quad("i145", Vector3(fx + sd * 0.02, y0 + fh * fl + 0.6, z - 3.2), 2.2, yaw)

func fac_quad(nm: String, c: Vector3, h: float, yaw: float, glow := 0.0) -> MeshInstance3D:
	var path := "res://fac/%s.png" % nm
	if not ResourceLoader.exists(path):
		return null
	var tx: Texture2D = load(path)
	var ar: float = float(tx.get_width()) / float(tx.get_height())
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(h * ar, h)
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tx
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = tx
		m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.position = c + Vector3(0, h / 2.0, 0)
	mi.rotation.y = yaw
	add_child(mi)
	return mi

func furn(nm: String, p: Vector3, h: float, dp: float, yaw: float) -> void:
	var path := "res://fac/%s.png" % nm
	if not ResourceLoader.exists(path):
		return
	var tx: Texture2D = load(path)
	var wd: float = h * float(tx.get_width()) / float(tx.get_height())
	var body := plain(Color(0.36, 0.24, 0.13), 0.8)
	var root := Node3D.new()
	root.position = p
	root.rotation.y = yaw
	root.add_to_group("props")
	add_child(root)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(wd, h, dp)
	cs.shape = bs
	sb.add_child(cs)
	sb.position = Vector3(0, h / 2.0, 0)
	root.add_child(sb)
	var bm := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(wd * 0.96, h * 0.96, dp * 0.4)
	bm.mesh = bx
	bm.material_override = body
	bm.position = Vector3(0, h / 2.0, 0)
	root.add_child(bm)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(wd, h)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tx
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 0.8
	q.material_override = m
	q.position = Vector3(0, h / 2.0, dp * 0.2 + 0.012)
	root.add_child(q)
	var q2 := MeshInstance3D.new()
	q2.mesh = qm
	q2.material_override = m
	q2.position = Vector3(0, h / 2.0, -dp * 0.2 - 0.012)
	q2.rotation.y = PI
	root.add_child(q2)

const STOR := [["i64", 2.2, 0.6], ["i42", 1.6, 0.5], ["i76", 2.0, 0.5], ["i77", 2.0, 0.4], ["i81", 2.0, 0.4], ["i35", 2.0, 0.35], ["i87", 1.8, 0.5], ["i93", 1.3, 0.45], ["i82", 1.2, 0.5], ["i74", 0.7, 0.6], ["i86", 0.6, 0.5], ["i107", 0.6, 0.5]]
const TABS := [["i46", 0.8, 0.9], ["i66", 1.0, 0.7], ["i69", 1.1, 0.9], ["i89", 1.2, 0.9], ["i90", 0.9, 0.8], ["i92", 0.8, 0.8]]
const SEATS := [["i33", 0.5, 0.4], ["i63", 1.2, 0.6], ["i78", 1.3, 0.6], ["i88", 1.0, 0.7], ["i65", 0.9, 0.9], ["i122", 1.1, 0.9]]
const SMALLS := [["i106", 0.45, 0.2], ["i80", 0.5, 0.25], ["i79", 0.45, 0.2], ["i101", 0.12, 0.25], ["i102", 0.4, 0.25], ["i103", 0.2, 0.2], ["i108", 0.5, 0.2], ["i85", 0.5, 0.3]]
const LAMPF := [["i34", 1.6, 0.45], ["i23", 1.4, 0.4], ["i83", 1.2, 0.35]]
const WALLD := ["i71", "i72", "i84", "i153", "i158", "i157", "i159"]
const FURN2 := [["f03", 2.2, 0.6], ["f04", 0.8, 0.6], ["f05", 0.85, 0.8], ["f06", 1.0, 0.5], ["f07", 2.0, 0.4], ["f10", 1.2, 0.5], ["f09", 0.6, 0.6]]

func build_facades() -> void:
	var k := 0
	for side in [-1.0, 1.0]:
		var fz := -148.0
		var i := 0
		while fz > -236.0:
			var nm := "b%02d" % (1 + (i * 3 + k) % 10)
			var q := fac_quad(nm, Vector3(side * 21.85, 0.0, fz), 9.0, -side * PI / 2.0, 0.35)
			var wq: float = 12.0
			if q != null:
				wq = (q.mesh as QuadMesh).size.x
			fz -= wq + 1.5
			i += 1
		k += 4

var cut_seen := {}
var cut_on := false
var house_r: Array = []
const CUTS := {
	"street": ["الشوارع: مدينة مغلقة تحت سقف واحد.", "المخطوطة: «العلم صيدٌ والكتابة قيدُه»؛ اقرأ لتفتح مغاليق النور.", "الآلات تدير الإشارات، وصوت الإذاعة يمرّ بين الأحياء.", "اقترب من محطات الاستماع حين تمرّ المركبة الإذاعية."],
	"upper": ["المدينة العليا: صعدتَ الدرج الكبير.", "المخطوطة: «هَلْ يَسْتَوِي الَّذِينَ يَعْلَمُونَ وَالَّذِينَ لَا يَعْلَمُونَ».", "هنا المسجد والبيوت القديمة، والسقف بعيد حتى لا يُرى.", "ادخل البيوت، وافتح أبوابها، واصعد أدوارها."],
	"house": ["بيتٌ من بيوت أهل العلم.", "في كل طابق مكان للقراءة والتفكر."],
	"lib": ["الفصل السابع: مكتبة الحكمة الكبرى.", "المخطوطة: سُنن الله في خلقه لا تتبدل؛ فاقرأ في الآفاق وفي نفسك.", "«وَقُل رَّبِّ زِدْنِي عِلْماً».", "اصعد بالمصعد الميكانيكي إلى المنظومة المركزية: قف على المنصّة واضغط زر التفاعل."],
	"end": ["ختام الرحلة.", "المخطوطة الأخيرة: «رَبَّنَا مَا خَلَقْتَ هَذَا بَاطِلًا».", "«وَمَا أُوتِيتُم مِّنَ الْعِلْمِ إِلَّا قَلِيلاً».", "بلغتَ مسرج الحكمة الكبرى. تُفتح الآن المدن كلها بوضع التفكر والاستكشاف الكامل."],
	"mt": ["الفصل السادس: جبال الصمت.", "المخطوطة: في الثقل ميزان، وفي الميزان عدل.", "«وَأَقِيمُوا الْوَزْنَ بِالْقِسْطِ وَلَا تُخْسِرُوا الْمِيزَانَ».", "اخطُ على أحجار الضغط بالترتيب: من الأصغر حجمًا إلى الأكبر."],
	"mir": ["الفصل الخامس: طرق القوافل.", "المخطوطة: الضياء هدى، وبالبصيرة نرى ما لا تراه الأبصار.", "أدر المرايا النحاسية لتوجّه شعاع الفانوس إلى المستقبِل في آخر القاعة."],
	"falaj": ["الفصل الرابع: قاعة الأفلاج.", "المخطوطة: «أَفَرَأَيْتُمُ الْمَاءَ الَّذِي تَشْرَبُونَ»؛ انظر كيف يجري الماء بتقدير.", "«وَجَعَلْنَا مِنَ الْمَاءِ كُلَّ شَيْءٍ حَيٍّ».", "الماء يجري من العين الأم: افتح البوابة الأولى، وأغلق بوابة التصريف، وافتح الثالثة."],
	"fort": ["الفصل الثالث: حصن الأصول.", "المخطوطة: «وَالسَّمَاءَ رَفَعَهَا وَوَضَعَ الْمِيزَانَ».", "ضع الأثقال على كفّة الميزان حتى يتعادل مع الثقل المقابل."],
}

func cut_check() -> void:
	if cut_on or player == null or end_layer != null or OS.get_cmdline_user_args().has("--shots"):
		return
	var pp: Vector3 = player.global_position
	if pp.y < 5.0 and pp.z < -146.0 and pp.z > -236.0 and not cut_seen.has("street"):
		play_cut("street")
	elif pp.y > 13.0 and pp.x > 232.0 and pp.x < 318.0 and pp.z < -346.0 and not cut_seen.has("lib"):
		play_cut("lib")
	elif pp.y > 13.0 and pp.x > 140.0 and pp.x < 227.0 and pp.z < -346.0 and not cut_seen.has("mt"):
		play_cut("mt")
	elif pp.y > 13.0 and pp.x > 46.0 and pp.x < 136.0 and pp.z < -346.0 and pp.z > -380.0 and not cut_seen.has("mir"):
		play_cut("mir")
	elif pp.y > 13.0 and pp.x > 26.0 and pp.x < 46.0 and pp.z < -300.0 and pp.z > -324.0 and not cut_seen.has("falaj"):
		play_cut("falaj")
	elif pp.y > 13.0 and pp.x > -46.0 and pp.x < -26.0 and pp.z < -300.0 and pp.z > -324.0 and not cut_seen.has("fort"):
		play_cut("fort")
	elif pp.y > 13.0 and pp.z < -268.0 and not cut_seen.has("upper"):
		play_cut("upper")
	else:
		for hr in house_r:
			var rc: Rect2 = hr[0]
			if rc.has_point(Vector2(pp.x, pp.z)) and pp.y > hr[1] - 0.5 and pp.y < hr[1] + 12.0 and not cut_seen.has("house"):
				play_cut("house")
				break

func play_cut(id: String) -> void:
	cut_seen[id] = true
	cut_on = true
	var lines: Array = CUTS[id]
	var cl := CanvasLayer.new()
	cl.layer = 60
	add_child(cl)
	var top := ColorRect.new()
	top.color = Color(0, 0, 0, 1)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.custom_minimum_size = Vector2(0, 0)
	top.size = Vector2(0, 0)
	cl.add_child(top)
	var bot := ColorRect.new()
	bot.color = Color(0, 0, 0, 1)
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cl.add_child(bot)
	var lab := Label.new()
	lab.add_theme_font_override("font", Gov.font)
	lab.add_theme_font_size_override("font_size", 26)
	lab.add_theme_color_override("font_color", Color(0.96, 0.9, 0.74))
	lab.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	lab.add_theme_constant_override("shadow_offset_x", 2)
	lab.add_theme_constant_override("shadow_offset_y", 2)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD
	lab.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lab.offset_top = -120
	lab.offset_bottom = -30
	lab.offset_left = 40
	lab.offset_right = -40
	cl.add_child(lab)
	var vh: float = get_viewport().get_visible_rect().size.y
	top.offset_bottom = 0.0
	bot.offset_top = 0.0
	var bar: float = vh * 0.12
	var tw := create_tween().set_parallel(true)
	tw.tween_property(top, "offset_bottom", bar, 0.6)
	tw.tween_property(bot, "offset_top", -bar, 0.6)
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	var fov0: float = player.cam.fov
	create_tween().tween_property(player.cam, "fov", fov0 - 12.0, 3.0 * lines.size())
	lab.offset_top = -bar - 90.0
	lab.offset_bottom = -bar - 10.0
	for ln in lines:
		lab.text = str(ln)
		lab.modulate.a = 0.0
		var t2 := create_tween()
		t2.tween_property(lab, "modulate:a", 1.0, 0.5)
		await get_tree().create_timer(3.0).timeout
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(top, "offset_bottom", 0.0, 0.5)
	tw2.tween_property(bot, "offset_top", 0.0, 0.5)
	tw2.tween_property(player.cam, "fov", fov0, 0.5)
	await get_tree().create_timer(0.6).timeout
	cl.queue_free()
	player.set_physics_process(true)
	player.set_process_unhandled_input(true)
	cut_on = false

var mq_q: AudioStreamPlayer = null
var mq_a := false
var mq_adh: AudioStreamPlayer = null
func mosque_audio() -> void:
	if player == null:
		return
	var d: float = player.global_position.distance_to(Vector3(0, 14.0, -338.0))
	if mq_q == null:
		mq_q = sfx("quran", Vector3.INF, -80.0, true)
		return
	var adhan_on: bool = mq_adh != null and is_instance_valid(mq_adh) and mq_adh.playing
	var want := lerpf(-60.0, -13.0, clampf(1.0 - d / 50.0, 0.0, 1.0))
	if adhan_on:
		want = -80.0
	mq_q.volume_db = lerpf(mq_q.volume_db, want, 0.06)
	if d < 30.0 and not mq_a and not adhan_on:
		mq_a = true
		mq_adh = sfx("adhan", Vector3.INF, -8.0)
	elif d > 70.0:
		mq_a = false

func stone_mat(tint: Color, sc := 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists("res://fac/i203.png"):
		m.albedo_texture = load("res://fac/i203.png")
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(sc, sc, sc)
	m.roughness = 0.92
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

var h3_open := false
var h3_on := [false, false, false]
var h3_doors: Array = []
var h3_stones: Array = []
var h3_beam: Node3D
var h3_pl: Node3D
var h3_pr: Node3D
const H3_V := [1, 2, 3]
const H3_TOP := 15.0

func blk(c: Vector3, sz: Vector3, m: Material, col := true) -> Node3D:
	var sb := StaticBody3D.new()
	if col:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	sb.add_child(mi)
	sb.position = c
	add_child(sb)
	return sb

func build_fortress() -> void:
	var y0 := 14.0
	var stone := stone_mat(Color(0.95, 0.86, 0.7), 0.2)
	var dark := plain(Color(0.2, 0.15, 0.1), 0.8)
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	# gate doors (two leaves) closed
	for sd in [-1.0, 1.0]:
		var lf := blk(Vector3(-45.0, y0 + 4.5, -312.0 + sd * 2.0), Vector3(0.5, 9.0, 4.0), plain(Color(0.4, 0.27, 0.14), 0.8))
		h3_doors.append(lf)
		var q1 := fac_quad("i186", Vector3(-44.7, y0 + 0.2, -312.0 + sd * 2.0), 8.6, -PI / 2.0)
		var q2 := fac_quad("i186", Vector3(-45.3, y0 + 0.2, -312.0 + sd * 2.0), 8.6, PI / 2.0)
		if q1 != null:
			q1.reparent(lf)
			q2.reparent(lf)
	# balance in front of the gate
	var bx := -37.0
	cyl(Vector3(bx, y0 + 2.5, -312.0), 0.35, 5.0, brass, true, 12)
	h3_beam = Node3D.new()
	h3_beam.position = Vector3(bx, y0 + 5.0, -312.0)
	add_child(h3_beam)
	var bm := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.3, 0.3, 7.0)
	bm.mesh = bb
	bm.material_override = brass
	h3_beam.add_child(bm)
	h3_pl = Node3D.new()
	h3_pl.position = Vector3(0, -1.8, -3.2)
	h3_beam.add_child(h3_pl)
	h3_pr = Node3D.new()
	h3_pr.position = Vector3(0, -1.8, 3.2)
	h3_beam.add_child(h3_pr)
	for pn in [h3_pl, h3_pr]:
		var pm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.3
		cm.bottom_radius = 1.0
		cm.height = 0.2
		pm.mesh = cm
		pm.material_override = brass
		pn.add_child(pm)
		for zz in [-0.9, 0.9]:
			var ch := MeshInstance3D.new()
			var chm := BoxMesh.new()
			chm.size = Vector3(0.04, 1.8, 0.04)
			ch.mesh = chm
			ch.material_override = brass
			ch.position = Vector3(0, 0.9, zz)
			pn.add_child(ch)
	# fixed weight (3) on the left pan
	var fw := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(1.0, 1.0, 1.0)
	fw.mesh = fb
	fw.material_override = plain(Color(0.3, 0.3, 0.34), 0.5, 0.6)
	fw.position = Vector3(0, 0.6, 0)
	h3_pl.add_child(fw)
	# three loose weights on the floor
	for i in 3:
		var sz: float = 0.5 + 0.2 * H3_V[i]
		var wm := blk(Vector3(bx + 4.0, y0 + sz / 2.0, -318.0 + i * 3.0), Vector3(sz, sz, sz), plain(Color(0.42 + 0.1 * i, 0.3, 0.2), 0.6, 0.4), false)
		h3_stones.append(wm)
	light(Vector3(bx, y0 + 6.0, -312.0), 2.5, 14.0, Color(1.0, 0.85, 0.6), false)
	# fortress hall behind the gate
	var cx := -90.0
	box(Vector3(cx, y0 - 0.5, -312.0), Vector3(90.0, 1.0, 60.0), mat("cobble", 0.15, Color(0.7, 0.62, 0.5)), true)
	box(Vector3(cx, 100.5, -312.0), Vector3(92.0, 1.0, 62.0), dark, false)
	box(Vector3(-135.5, 57.0, -312.0), Vector3(1.0, 86.0, 62.0), stone, true)
	for zz in [-342.5, -281.5]:
		box(Vector3(cx, 57.0, zz), Vector3(91.0, 86.0, 1.0), stone, true)
	for colx in [-60.0, -80.0, -100.0, -120.0]:
		for colz in [-326.0, -298.0]:
			cyl(Vector3(colx, y0 + 15.0, colz), 1.1, 30.0, stone, true, 16)
			cyl(Vector3(colx, y0 + 0.3, colz), 1.6, 0.6, brass, false, 16)
	for lx in [-60.0, -90.0, -120.0]:
		light(Vector3(lx, y0 + 18.0, -312.0), 3.5, 45.0, Color(1.0, 0.82, 0.58), false)
	var shelf := ["i35", "i76", "i77", "i81", "i64", "i87"]
	var n := 0
	for sx in range(-64, -132, -6):
		furn(shelf[n % shelf.size()], Vector3(sx, y0, -341.4), 2.4, 0.5, 0.0)
		furn(shelf[(n + 3) % shelf.size()], Vector3(sx, y0, -282.6), 2.4, 0.5, PI)
		n += 1
	for tx in [-75.0, -105.0]:
		furn("i174", Vector3(tx, y0, -312.0), 0.9, 0.9, 0.0)
		furn("i175", Vector3(tx + 6.0, y0, -312.0), 0.7, 1.2, 0.0)
		furn("i188", Vector3(tx - 3.0, y0, -314.0), 1.2, 0.5, 0.0)
	fac_quad("i201", Vector3(-134.9, y0, -312.0), 9.0, PI / 2.0)
	fac_quad("i153", Vector3(-134.9, y0 + 11.0, -320.0), 3.0, PI / 2.0)

func h3_update() -> void:
	var sum := 0
	for i in 3:
		if h3_on[i]:
			sum += H3_V[i]
	var diff := 3 - sum
	var tw := create_tween().set_parallel(true)
	tw.tween_property(h3_beam, "rotation:x", clampf(float(diff), -3.0, 3.0) * 0.06, 0.6)
	tw.tween_property(h3_pl, "position:y", -1.8 - clampf(float(diff), -3.0, 3.0) * 0.14, 0.6)
	tw.tween_property(h3_pr, "position:y", -1.8 + clampf(float(diff), -3.0, 3.0) * 0.14, 0.6)
	if diff == 0 and not h3_open:
		h3_open = true
		sfx("lever", Vector3.INF, -4.0)
		sfx("gate", Vector3.INF, -2.0)
		quest.text = "اتزن الميزان بالقسط: انفتح باب الحصن"
		for i in 2:
			var d: Node3D = h3_doors[i]
			var tz: float = (-312.0 + (2.0 if i == 1 else -2.0)) + (4.5 if i == 1 else -4.5)
			create_tween().tween_property(d, "position:z", tz, 3.0)

func h3_near() -> int:
	for i in 3:
		var st: Node3D = h3_stones[i]
		if player.global_position.distance_to(st.global_position) < 2.6:
			return i
	return -1

func h3_toggle(i: int) -> void:
	if h3_open:
		return
	h3_on[i] = not h3_on[i]
	var st: Node3D = h3_stones[i]
	var sz: float = 0.5 + 0.2 * H3_V[i]
	var tgt: Vector3
	if h3_on[i]:
		tgt = h3_pr.global_position + Vector3(0.0, 0.2 + sz / 2.0, -0.5 + i * 0.5)
	else:
		tgt = Vector3(-33.0, 14.0 + sz / 2.0, -318.0 + i * 3.0)
	create_tween().tween_property(st, "global_position", tgt, 0.6)
	sfx("lever", Vector3.INF, -8.0)
	get_tree().create_timer(0.7).timeout.connect(h3_update)

func door_near() -> int:
	for i in doors.size():
		if player.global_position.distance_to(doors[i]["pos"]) < 2.8:
			return i
	return -1

func toggle_door(i: int) -> void:
	var dd: Dictionary = doors[i]
	dd["open"] = not dd["open"]
	var a: float = -float(dd["sd"]) * PI / 2.0 * 0.95 if dd["open"] else 0.0
	create_tween().tween_property(dd["pv"], "rotation:y", a, 0.7)
	sfx("door", Vector3.INF, -6.0)

func build_upper_city() -> void:
	var y0 := 14.0
	var stone := mat("sandB", 0.2)
	var dark := plain(Color(0.2, 0.15, 0.1), 0.8)
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	for i in 40:
		var hh := (i + 1) * 0.35
		box(Vector3(0, hh / 2.0, -244.0 - i * 0.7 - 0.35), Vector3(8.0, hh, 0.7), stone, false)
	var ang := atan2(14.0, 28.0)
	var rb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8.4, 0.5, 31.3)
	cs.shape = bs
	rb.add_child(cs)
	rb.position = Vector3(0, 7.0 - 0.25, -258.0)
	rb.rotation.x = ang
	add_child(rb)
	for sd in [-1.0, 1.0]:
		box(Vector3(sd * 4.5, 10.0, -258.0), Vector3(1.0, 20.0, 28.0), stone, true)
	box(Vector3(0, 17.4, -258.0), Vector3(10.0, 0.8, 28.0), dark, false)
	for k in 5:
		light(Vector3(0, 5.0 + k * 2.6, -248.0 - k * 5.5), 2.0, 9.0, Color(1.0, 0.8, 0.5), false)
	var fl := mat("cobble", 0.15, Color(0.7, 0.62, 0.5))
	box(Vector3(0, y0 - 0.5, -312.0), Vector3(90.0, 1.0, 84.0), fl, true)
	box(Vector3(0, 1000.5, -312.0), Vector3(92.0, 1.0, 86.0), dark, false)
	for bx in range(-40, 41, 10):
		box(Vector3(bx, 58.6, -312.0), Vector3(1.4, 2.4, 84.0), plain(Color(0.34, 0.22, 0.12), 0.7), false)
	for sd in [-1.0, 1.0]:
		if sd < 0.0:
			box(Vector3(-45.5, 507.0, -333.5), Vector3(1.0, 986.0, 43.0), stone, true)
			box(Vector3(-45.5, 507.0, -290.5), Vector3(1.0, 986.0, 43.0), stone, true)
			box(Vector3(-45.5, 509.0, -312.0), Vector3(1.0, 982.0, 8.0), stone, false)
		else:
			box(Vector3(45.5, 507.0, -333.5), Vector3(1.0, 986.0, 43.0), stone, true)
			box(Vector3(45.5, 507.0, -290.5), Vector3(1.0, 986.0, 43.0), stone, true)
			box(Vector3(45.5, 509.0, -312.0), Vector3(1.0, 982.0, 8.0), stone, false)
		box(Vector3(sd * 25.0, 507.0, -272.5), Vector3(40.0, 986.0, 1.0), stone, true)
	box(Vector3(0, 507.0, -354.5), Vector3(92.0, 986.0, 1.0), stone, true)
	for lx in [-30.0, 0.0, 30.0]:
		for lz in [-290.0, -330.0]:
			light(Vector3(lx, 42.0, lz), 4.5, 50.0, Color(1.0, 0.88, 0.66), false)
			dome(Vector3(lx, 54.0, lz), 1.6, plain(Color(1.0, 0.8, 0.5), 0.6, 0.0, 2.2))
			if lx == 0.0:
				light(Vector3(lx, 150.0, lz), 3.0, 260.0, Color(1.0, 0.9, 0.75), false)
	var mz := -338.0
	var mw := plain(Color(0.88, 0.82, 0.68), 0.8)
	var green := plain(Color(0.22, 0.45, 0.4), 0.4, 0.3)
	var mst: Material = stone_mat(Color(1.0, 0.94, 0.82), 0.22)
	box(Vector3(0, y0 + 8.0, mz - 9.7), Vector3(24.0, 16.0, 0.6), mst, true)
	for sdw in [-1.0, 1.0]:
		box(Vector3(sdw * 11.7, y0 + 8.0, mz), Vector3(0.6, 16.0, 20.0), mst, true)
		box(Vector3(sdw * 7.5, y0 + 8.0, mz + 9.7), Vector3(9.0, 16.0, 0.6), mst, true)
	box(Vector3(0, y0 + 11.0, mz + 9.7), Vector3(6.0, 10.0, 0.6), mst, true)
	box(Vector3(0, y0 + 15.7, mz), Vector3(24.0, 0.6, 20.0), plain(Color(0.35, 0.24, 0.13), 0.8), false)
	for rx in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		box(Vector3(rx, y0 + 0.03, mz + 1.0), Vector3(2.4, 0.05, 15.0), plain(Color(0.1, 0.32, 0.3), 0.95), false)
		box(Vector3(rx, y0 + 0.06, mz + 1.0), Vector3(2.0, 0.03, 14.4), plain(Color(0.55, 0.42, 0.18), 0.9), false)
	for cz in [mz + 5.0, mz - 1.0, mz - 6.5]:
		for cx in [-6.0, 6.0]:
			cyl(Vector3(cx, y0 + 6.5, cz), 0.55, 13.0, mst, true, 14)
			cyl(Vector3(cx, y0 + 0.2, cz), 0.8, 0.4, brass, false, 14)
			cyl(Vector3(cx, y0 + 13.1, cz), 0.8, 0.4, brass, false, 14)
	fac_quad("i201", Vector3(0, y0, mz - 9.35), 7.5, 0.0)
	furn("i168", Vector3(7.2, y0, mz - 8.6), 4.2, 1.4, 0.0)
	for qx in [-9.0, -3.0, 3.0]:
		furn("i164", Vector3(qx, y0, mz - 2.0), 0.9, 0.5, 0.0)
	for lx2 in [-8.5, 8.5]:
		for lz2 in [mz + 5.0, mz - 4.0]:
			furn("i188", Vector3(lx2, y0, lz2), 1.2, 0.5, 0.0)
	for lz3 in [mz + 4.0, mz - 5.0]:
		light(Vector3(0, y0 + 9.0, lz3), 3.2, 20.0, Color(1.0, 0.85, 0.6), false)
	box(Vector3(0, y0 + 16.3, mz), Vector3(25.0, 0.6, 21.0), brass, false)
	dome(Vector3(0, y0 + 16.0, mz), 9.0, green)
	cyl(Vector3(0, y0 + 26.6, mz), 0.15, 3.4, brass, false, 8)
	dome(Vector3(0, y0 + 28.4, mz), 0.6, brass)
	for sd in [-1.0, 1.0]:
		cyl(Vector3(sd * 14.0, y0 + 19.0, mz + 7.0), 1.25, 38.0, mw, true, 14)
		cyl(Vector3(sd * 14.0, y0 + 31.0, mz + 7.0), 1.9, 0.7, brass, false, 14)
		cyl(Vector3(sd * 14.0, y0 + 36.0, mz + 7.0), 1.15, 9.0, mw, false, 14)
		cone(Vector3(sd * 14.0, y0 + 42.5, mz + 7.0), 1.5, 4.5, green)
		box(Vector3(sd * 14.0, y0 + 5.0, mz + 7.0 + 1.25), Vector3(1.6, 3.4, 0.2), dark, false)
		for wy in [10.0, 16.0, 22.0, 27.0]:
			box(Vector3(sd * 14.0, y0 + wy, mz + 8.27), Vector3(0.5, 1.3, 0.1), plain(Color(1.0, 0.72, 0.36), 1.0, 0.0, 1.3), false)
	for wx in [-8.5, 8.5]:
		box(Vector3(wx, y0 + 7.0, mz + 10.1), Vector3(2.0, 5.0, 0.2), dark, false)
		box(Vector3(wx, y0 + 7.0, mz + 10.2), Vector3(1.2, 4.2, 0.08), plain(Color(1.0, 0.72, 0.36), 1.0, 0.0, 1.1), false)
	light(Vector3(0, y0 + 6.0, mz + 13.0), 3.0, 22.0, Color(1.0, 0.82, 0.55), false)
	cyl(Vector3(0, y0 + 0.45, -300.0), 3.0, 0.9, stone_mat(Color(1.0, 0.92, 0.78)), true, 24)
	cyl(Vector3(0, y0 + 0.86, -300.0), 2.7, 0.08, plain(Color(0.2, 0.45, 0.6), 0.1, 0.3, 0.4), false, 24)
	furn("i183", Vector3(0, y0 + 0.9, -300.0), 1.6, 0.5, 0.0)
	light(Vector3(0, y0 + 3.0, -300.0), 2.0, 12.0, Color(0.6, 0.85, 1.0), false)
	for sd in [-1.0, 1.0]:
		cyl(Vector3(sd * 8.0, y0 + 0.4, -312.0), 1.0, 0.8, stone_mat(Color(1.0, 0.92, 0.78)), true, 16)
		for z in [-286.0, -300.0, -314.0, -328.0]:
			furn("i161", Vector3(sd * 6.0, y0, z), 0.9, 0.5, -sd * PI / 2.0)
			cyl(Vector3(sd * 10.5, y0 + 2.2, z), 0.1, 4.4, brass, false, 8)
			var lamp := MeshInstance3D.new()
			var lm := SphereMesh.new()
			lm.radius = 0.28
			lm.height = 0.56
			lamp.mesh = lm
			lamp.material_override = plain(Color(1.0, 0.75, 0.38), 0.6, 0.0, 2.0)
			lamp.position = Vector3(sd * 10.5, y0 + 4.6, z)
			add_child(lamp)
	var rng := RandomNumberGenerator.new()
	rng.seed = 313
	var wallsets := [stone_mat(Color(1.0, 0.94, 0.8)), stone_mat(Color(0.95, 0.82, 0.62)), stone_mat(Color(1.0, 0.9, 0.76)), stone_mat(Color(0.86, 0.74, 0.58))]
	for sd in [-1.0, 1.0]:
		for i in 6:
			var z := -284.0 - i * 11.5
			var h := 7.0 + float(rng.randi() % 3) * 3.6
			if i == 2 or i == 3:
				continue
			house(sd * 26.0, z, y0, 12.0, 10.0, h, -sd, wallsets[rng.randi() % wallsets.size()])
		for i in 3:
			var z := -288.0 - i * 20.0
			var h := 8.0 + float(rng.randi() % 2) * 3.6
			if i == 1:
				continue
			house(sd * 40.0, z, y0, 8.0, 14.0, h, -sd, wallsets[rng.randi() % wallsets.size()])
	for sd in [-1.0, 1.0]:
		for z in [-290.0, -318.0]:
			light(Vector3(sd * 18.0, y0 + 5.0, z), 2.2, 14.0, Color(1.0, 0.8, 0.5), false)
	light(Vector3(0, y0 + 12.0, mz + 16.0), 3.0, 30.0, Color(0.85, 0.95, 1.0), false)

var seals: Array = []
var seal_n := 0
var seal_got: Array = []
var fl_amb: AudioStreamPlayer
var mlbl: Label
var run_state := 0
var run_t := 0.0
var run_wins := 0
const SEAL_AT := [Vector3(-13, 1.2, -160), Vector3(13, 1.2, -172), Vector3(-13, 1.2, -186), Vector3(13, 1.2, -200), Vector3(-13, 1.2, -214), Vector3(13, 1.2, -228),
	Vector3(8, 15.2, -296), Vector3(-8, 15.2, -306), Vector3(30, 15.2, -318), Vector3(-30, 15.2, -330),
	Vector3(-70, 15.2, -300), Vector3(-118, 15.2, -326)]
const RUN_A := Vector3(-17, 0, -150)
const RUN_B := Vector3(17, 0, -232)

func build_missions() -> void:
	var gold := plain(Color(0.95, 0.72, 0.25), 0.25, 0.9)
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.7, 0.2)
	gold.emission_energy_multiplier = 1.6
	for p in SEAL_AT:
		var n := Node3D.new()
		n.position = p
		var d := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.38
		cm.bottom_radius = 0.38
		cm.height = 0.1
		d.mesh = cm
		d.material_override = gold
		d.rotation.x = PI / 2.0
		n.add_child(d)
		var r2 := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, 0.3, 0.14)
		r2.mesh = bm
		r2.material_override = gold
		r2.rotation.z = PI / 4.0
		n.add_child(r2)
		add_child(n)
		seals.append(n)
	for pt in [RUN_A, RUN_B]:
		var pl := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.4
		cy.bottom_radius = 1.4
		cy.height = 0.08
		pl.mesh = cy
		pl.material_override = gold
		pl.position = pt + Vector3(0, 0.05, 0)
		add_child(pl)

func update_missions(dt: float) -> void:
	if player == null or quest == null:
		return
	if mlbl == null:
		mlbl = Label.new()
		mlbl.add_theme_font_override("font", Gov.font)
		mlbl.add_theme_font_size_override("font_size", 22)
		mlbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
		mlbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		mlbl.add_theme_constant_override("outline_size", 6)
		mlbl.position = Vector2(12, 200)
		mlbl.text = "الأختام الذهبية: 0/%d" % SEAL_AT.size()
		(quest.get_parent() as Node).add_child(mlbl)
	var t := Time.get_ticks_msec() / 1000.0
	var pp := player.global_position
	var inf: bool = pp.y > 13.0 and pp.x > 46.0 and pp.x < 136.0 and fl_v[0]
	if inf and fl_amb == null:
		fl_amb = sfx("water", Vector3.INF, -12.0, true)
	elif not inf and fl_amb != null:
		fl_amb.queue_free()
		fl_amb = null
	for i in seals.size():
		var n: Node3D = seals[i]
		if not n.visible:
			continue
		n.rotation.y = t * 2.0
		n.position.y = SEAL_AT[i].y + sin(t * 2.5 + i) * 0.12
		if n.global_position.distance_to(pp + Vector3(0, 1.0, 0)) < 1.7:
			n.visible = false
			seal_n += 1
			seal_got.append(i)
			sfx("clock", Vector3.INF, -8.0)
			sfx("lever", Vector3.INF, -6.0)
			var msg := "الأختام الذهبية: %d/%d" % [seal_n, SEAL_AT.size()]
			if seal_n == SEAL_AT.size():
				msg += "  ✓ جمعتها كلها! أنت من أهل الاستقصاء"
			mlbl.text = msg
	# سباق الآلات: من القرص الأول إلى الثاني خلال 30 ثانية
	if run_state == 0 and pp.distance_to(RUN_A) < 1.6:
		run_state = 1
		run_t = 30.0
	elif run_state == 1:
		run_t -= dt
		mlbl.text = "سباق الآلات: %.0f ثانية — اركض إلى القرص الذهبي الآخر\nالأختام: %d/%d" % [maxf(run_t, 0.0), seal_n, SEAL_AT.size()]
		if pp.distance_to(RUN_B) < 1.8:
			run_state = 2
			run_wins += 1
			sfx("gate", Vector3.INF, -8.0)
			mlbl.text = "✓ فزت بسباق الآلات (بقي %.0f ث)\nالأختام: %d/%d" % [run_t, seal_n, SEAL_AT.size()]
		elif run_t <= 0.0:
			run_state = 3
			mlbl.text = "انتهى الوقت! عد إلى القرص الأول وحاول ثانية\nالأختام: %d/%d" % [seal_n, SEAL_AT.size()]
	elif run_state >= 2 and pp.distance_to(RUN_A) > 4.0 and pp.distance_to(RUN_B) > 4.0:
		run_state = 0

var fl_v := [false, true, false]
var fl_x := [54.0, 76.0, 100.0]
var fl_z := [-306.0, -299.0, -306.0]
var fl_wheel: Array = []
var fl_seg: Array = []
var fl_water: MeshInstance3D
var fl_wall: Node3D
var fl_done := false
var fl_mw: StandardMaterial3D
var fl_md: StandardMaterial3D

func build_falaj() -> void:
	var y0 := 14.0
	var stone := stone_mat(Color(0.93, 0.84, 0.68), 0.2)
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	fl_mw = plain(Color(0.15, 0.5, 0.75), 0.1, 0.2)
	fl_mw.emission_enabled = true
	fl_mw.emission = Color(0.1, 0.4, 0.7)
	fl_md = plain(Color(0.12, 0.1, 0.08), 0.9)
	var cx := 91.0
	box(Vector3(cx, y0 - 0.5, -312.0), Vector3(90.0, 1.0, 60.0), mat("cobble", 0.15, Color(0.7, 0.62, 0.5)), true)
	box(Vector3(cx, 100.5, -312.0), Vector3(92.0, 1.0, 62.0), plain(Color(0.2, 0.15, 0.1), 0.8), false)
	box(Vector3(136.5, 57.0, -312.0), Vector3(1.0, 86.0, 62.0), stone, true)
	box(Vector3(cx, 57.0, -281.5), Vector3(91.0, 86.0, 1.0), stone, true)
	box(Vector3(76.75, 57.0, -342.5), Vector3(62.5, 86.0, 1.0), stone, true)
	box(Vector3(126.25, 57.0, -342.5), Vector3(20.5, 86.0, 1.0), stone, true)
	box(Vector3(112.0, 62.0, -342.5), Vector3(8.0, 76.0, 1.0), stone, false)
	for colx in [62.0, 84.0, 106.0, 126.0]:
		for colz in [-328.0, -296.0]:
			cyl(Vector3(colx, y0 + 15.0, colz), 1.0, 30.0, stone, true, 16)
	for lx in [60.0, 90.0, 120.0]:
		light(Vector3(lx, y0 + 16.0, -312.0), 3.2, 45.0, Color(0.7, 0.9, 1.0), false)
	# قناة الفلج: مصدر ثم ثلاثة مقاطع وفرع تصريف
	var defs := [[Vector3(63.0, 0, -312.0), Vector3(28.0, 0.08, 3.0)], [Vector3(76.0, 0, -304.0), Vector3(3.0, 0.08, 16.0)], [Vector3(88.0, 0, -312.0), Vector3(24.0, 0.08, 3.0)], [Vector3(112.0, 0, -312.0), Vector3(24.0, 0.08, 3.0)]]
	for dd in defs:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = dd[1]
		m.mesh = bm
		m.material_override = fl_md
		m.position = Vector3(dd[0].x, y0 + 0.05, dd[0].z)
		add_child(m)
		fl_seg.append(m)
	var src := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(8.0, 0.08, 3.0)
	src.mesh = sbm
	src.material_override = fl_mw
	src.position = Vector3(50.0, y0 + 0.05, -312.0)
	add_child(src)
	for i in 3:
		cyl(Vector3(fl_x[i], y0 + 0.9, fl_z[i]), 0.12, 1.8, brass, true, 8)
		var w := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.7
		cm.bottom_radius = 0.7
		cm.height = 0.12
		cm.radial_segments = 12
		w.mesh = cm
		w.material_override = brass
		w.rotation.x = PI / 2.0
		w.position = Vector3(fl_x[i], y0 + 1.7, fl_z[i])
		add_child(w)
		var sp := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.3, 0.12, 0.12)
		sp.mesh = sm
		sp.material_override = brass
		sp.position = w.position
		add_child(sp)
		fl_wheel.append(sp)
	# الحوض النهائي
	cyl(Vector3(126.0, y0 + 0.6, -312.0), 3.0, 1.2, stone, true, 24)
	fl_water = MeshInstance3D.new()
	var wc := CylinderMesh.new()
	wc.top_radius = 2.6
	wc.bottom_radius = 2.6
	wc.height = 0.1
	fl_water.mesh = wc
	fl_water.material_override = fl_mw
	fl_water.position = Vector3(126.0, y0 + 0.2, -312.0)
	add_child(fl_water)
	# جدار الخزانة الخلفية يهبط عند التمام
	fl_wall = blk(Vector3(131.5, y0 + 5.0, -312.0), Vector3(1.0, 10.0, 12.0), stone, true)
	fac_quad("i201", Vector3(136.0, y0, -312.0), 9.0, -PI / 2.0)
	for sx in [-1.0, 1.0]:
		furn("i64", Vector3(134.0, y0, -312.0 + sx * 7.0), 2.2, 0.6, -PI / 2.0)
	for sx in range(52, 130, 12):
		furn("i76", Vector3(sx, y0, -341.4), 2.4, 0.5, 0.0)
		furn("i81", Vector3(sx + 6, y0, -282.6), 2.4, 0.5, PI)
	fac_quad("i183", Vector3(60.0, y0, -341.2), 3.0, 0.0)
	fl_update()

func fl_near() -> int:
	for i in 3:
		if player.global_position.distance_to(Vector3(fl_x[i], player.global_position.y, fl_z[i])) < 2.4 and player.global_position.y > 13.0:
			return i
	return -1

func fl_toggle(i: int) -> void:
	if fl_done:
		return
	fl_v[i] = not fl_v[i]
	sfx("lever", Vector3.INF, -6.0)
	fl_update()

func fl_update() -> void:
	var a: bool = fl_v[0]
	var main_flow: bool = a and not fl_v[1]
	var flows := [a, a and fl_v[1], main_flow, main_flow and fl_v[2]]
	for k in 4:
		(fl_seg[k] as MeshInstance3D).material_override = fl_mw if flows[k] else fl_md
	for i in 3:
		(fl_wheel[i] as Node3D).rotation.y = (PI / 2.0 if fl_v[i] else 0.0)
	if flows[3] and not fl_done:
		fl_done = true
		sfx("gate", Vector3.INF, -2.0)
		create_tween().tween_property(fl_water, "position:y", 14.0 + 1.3, 3.0)
		create_tween().tween_property(fl_wall, "position:y", 14.0 - 6.0, 4.0)
		create_tween().tween_property(mr_gate, "position:y", 14.0 - 6.0, 4.0)
		quest.text = "✓ جرى الماء في الفلج وامتلأ الحوض: انفتحت الخزانة"

const MR_POS := [Vector2(80, -352), Vector2(80, -390), Vector2(112, -390), Vector2(96, -390)]
const MR_SRC := Vector2(52, -352)
const MR_TGT := Vector2(112, -424)
var mr_st := [0, 0, 0, 0]
var mr_node: Array = []
var mr_beams: Node3D
var mr_gate: Node3D
var mr_gate2: Node3D
var mr_wall: Node3D
var mr_done := false
var mr_mat: StandardMaterial3D

func build_mirrors() -> void:
	var y0 := 14.0
	var stone := stone_mat(Color(0.93, 0.84, 0.68), 0.2)
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	var glass := plain(Color(0.85, 0.9, 0.95), 0.05, 1.0)
	mr_mat = plain(Color(1.0, 0.85, 0.4), 0.2)
	mr_mat.emission_enabled = true
	mr_mat.emission = Color(1.0, 0.8, 0.3)
	mr_mat.emission_energy_multiplier = 2.5
	mr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# فتحة في جدار الأفلاج الشمالي (تُغلق ببوابة حتى يمتلئ الحوض)
	mr_gate = blk(Vector3(112.0, y0 + 5.0, -342.5), Vector3(8.0, 10.0, 1.0), stone, true)
	var cx := 91.0
	box(Vector3(cx, y0 - 0.5, -388.5), Vector3(90.0, 1.0, 91.0), mat("cobble", 0.15, Color(0.7, 0.62, 0.5)), true)
	box(Vector3(cx, 100.5, -388.5), Vector3(92.0, 1.0, 93.0), plain(Color(0.2, 0.15, 0.1), 0.8), false)
	box(Vector3(136.5, 57.0, -414.0), Vector3(1.0, 86.0, 40.0), stone, true)
	box(Vector3(136.5, 57.0, -364.5), Vector3(1.0, 86.0, 43.0), stone, true)
	box(Vector3(136.5, 62.0, -390.0), Vector3(1.0, 76.0, 8.0), stone, false)
	mr_gate2 = blk(Vector3(136.5, y0 + 5.0, -390.0), Vector3(1.0, 10.0, 8.0), stone, true)
	box(Vector3(45.5, 57.0, -400.0), Vector3(1.0, 86.0, 90.0), stone, true)
	box(Vector3(cx, 57.0, -434.5), Vector3(92.0, 86.0, 1.0), stone, true)
	for sx in [-1.0, 1.0]:
		cyl(Vector3(cx + sx * 40.0, y0 + 15.0, -345.0), 1.0, 30.0, stone, true, 16)
	var lcols := [Color(1.0, 0.78, 0.5), Color(0.8, 0.9, 1.0), Color(1.0, 0.7, 0.4)]
	var li := 0
	for lz in [-362.0, -390.0, -420.0]:
		for lx in [62.0, 91.0, 124.0]:
			light(Vector3(lx, y0 + 8.0, lz), 5.0, 34.0, lcols[li % 3], false)
			li += 1
	# منبع الضوء الصناعي (فانوس نحاسي)
	cyl(Vector3(MR_SRC.x - 1.0, y0 + 0.5, MR_SRC.y), 0.6, 1.0, brass, true, 12)
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	lamp.mesh = sm
	lamp.material_override = mr_mat
	lamp.position = Vector3(MR_SRC.x - 1.0, y0 + 1.4, MR_SRC.y)
	add_child(lamp)
	for i in MR_POS.size():
		var n := Node3D.new()
		n.position = Vector3(MR_POS[i].x, y0, MR_POS[i].y)
		cyl(Vector3(MR_POS[i].x, y0 + 0.5, MR_POS[i].y), 0.45, 1.0, brass, true, 12)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.2, 1.8, 0.1)
		m.mesh = bm
		m.material_override = glass
		m.position = Vector3(0, 1.5, 0)
		n.add_child(m)
		add_child(n)
		mr_node.append(m)
	# المستقبِل
	cyl(Vector3(MR_TGT.x, y0 + 0.5, MR_TGT.y), 0.9, 1.0, brass, true, 16)
	var tg := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.7
	tc.bottom_radius = 0.7
	tc.height = 0.12
	tg.mesh = tc
	tg.material_override = brass
	tg.rotation.x = PI / 2.0
	tg.position = Vector3(MR_TGT.x, y0 + 1.5, MR_TGT.y + 0.5)
	add_child(tg)
	mr_wall = blk(Vector3(112.0, y0 + 5.0, -432.0), Vector3(10.0, 10.0, 1.0), stone, true)
	fac_quad("i201", Vector3(112.0, y0, -433.9), 7.0, PI)
	for sx in range(52, 130, 12):
		furn("i76", Vector3(sx, y0, -346.0), 2.4, 0.5, PI)
		furn("i81", Vector3(sx + 6, y0, -433.5), 2.4, 0.5, PI)
	fac_quad("i183", Vector3(46.2, y0, -392.0), 3.0, -PI / 2.0)
	mr_beams = Node3D.new()
	add_child(mr_beams)
	mr_update()

func mr_near() -> int:
	var pp := player.global_position
	if pp.y < 13.0 or pp.z > -345.0:
		return -1
	for i in MR_POS.size():
		if Vector2(pp.x, pp.z).distance_to(MR_POS[i]) < 2.4:
			return i
	return -1

func mr_toggle(i: int) -> void:
	if mr_done:
		return
	mr_st[i] = (mr_st[i] + 1) % (3 if i == 3 else 2)
	sfx("lever", Vector3.INF, -6.0)
	mr_update()

func mr_update() -> void:
	for i in MR_POS.size():
		var rot: float = [-PI / 4.0, PI / 4.0, 0.0][mr_st[i]]
		(mr_node[i] as Node3D).rotation.y = rot
	for c in mr_beams.get_children():
		c.queue_free()
	var pos := MR_SRC + Vector2(2.0, 0.0)
	var dir := Vector2(1, 0)
	var hit := false
	for it in 8:
		var best := 999.0
		var bi := -1
		for i in MR_POS.size():
			if mr_st[i] == 2:
				continue
			var d: Vector2 = MR_POS[i] - pos
			var along: float = d.dot(dir)
			var side: float = absf(d.x * dir.y - d.y * dir.x)
			if along > 0.5 and side < 0.3 and along < best:
				best = along
				bi = i
		var tlen := 70.0
		if bi >= 0:
			tlen = best
		var td := MR_TGT - pos
		if td.dot(dir) > 0.0 and absf(td.x * dir.y - td.y * dir.x) < 0.3 and td.dot(dir) < tlen and dir.x == 0.0:
			tlen = td.dot(dir)
			hit = true
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(maxf(absf(dir.x) * tlen, 0.08), 0.08, maxf(absf(dir.y) * tlen, 0.08))
		seg.mesh = bm
		seg.material_override = mr_mat
		var mid := pos + dir * (tlen / 2.0)
		seg.position = Vector3(mid.x, 15.4, mid.y)
		mr_beams.add_child(seg)
		if hit or bi < 0:
			break
		pos = MR_POS[bi]
		dir = Vector2(dir.y, dir.x) if mr_st[bi] == 0 else Vector2(-dir.y, -dir.x)
	if hit and not mr_done:
		mr_done = true
		sfx("gate", Vector3.INF, -2.0)
		create_tween().tween_property(mr_wall, "position:y", 14.0 - 6.0, 4.0)
		create_tween().tween_property(mr_gate2, "position:y", 14.0 - 6.0, 4.0)
		quest.text = "✓ بلغ الضوء المستقبِل: انفتحت محطة القوافل"

const PL_X := [160.0, 175.0, 190.0, 205.0]
const PL_SZ := [3, 1, 4, 2]
var pl_node: Array = []
var pl_next := 1
var pl_lock := 0.0
var pl_dn := [false, false, false, false]
var pl_done := false
var pl_gate: Node3D
var pl_wall: Node3D

func build_plates() -> void:
	var y0 := 14.0
	var stone := stone_mat(Color(0.9, 0.82, 0.66), 0.2)
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	var cx := 182.0
	box(Vector3(cx, y0 - 0.5, -388.5), Vector3(90.0, 1.0, 91.0), mat("cobble", 0.15, Color(0.62, 0.56, 0.48)), true)
	box(Vector3(cx, 100.5, -388.5), Vector3(92.0, 1.0, 93.0), plain(Color(0.2, 0.15, 0.1), 0.8), false)
	box(Vector3(227.5, 57.0, -414.0), Vector3(1.0, 86.0, 40.0), stone, true)
	box(Vector3(227.5, 57.0, -364.5), Vector3(1.0, 86.0, 43.0), stone, true)
	box(Vector3(227.5, 62.0, -390.0), Vector3(1.0, 76.0, 8.0), stone, false)
	for zz in [-343.0, -434.5]:
		box(Vector3(cx, 57.0, zz), Vector3(92.0, 86.0, 1.0), stone, true)
	pl_gate = blk(Vector3(227.5, y0 + 5.0, -390.0), Vector3(1.0, 10.0, 8.0), stone, true)
	for colx in [150.0, 182.0, 214.0]:
		for colz in [-360.0, -418.0]:
			cyl(Vector3(colx, y0 + 15.0, colz), 1.3, 30.0, stone, true, 16)
			cyl(Vector3(colx, y0 + 0.3, colz), 1.8, 0.6, brass, false, 16)
	var lc := [Color(0.85, 0.92, 1.0), Color(1.0, 0.75, 0.45), Color(0.9, 0.85, 1.0)]
	var li := 0
	for lz in [-362.0, -390.0, -420.0]:
		for lx in [155.0, 182.0, 212.0]:
			light(Vector3(lx, y0 + 8.0, lz), 5.0, 34.0, lc[li % 3], false)
			li += 1
	for i in 4:
		var sz: int = PL_SZ[i]
		var pn := cyl(Vector3(PL_X[i], y0 + 0.15, -390.0), 0.7 + sz * 0.3, 0.3, stone, false, 24)
		pl_node.append(pn)
		cyl(Vector3(PL_X[i], y0 + 0.32, -390.0), 0.4 + sz * 0.3, 0.05, brass, false, 24)
	for sx in range(140, 222, 12):
		furn("i76", Vector3(sx, y0, -342.4), 2.4, 0.5, PI)
		furn("i81", Vector3(sx + 6, y0, -433.6), 2.4, 0.5, 0.0)
	pl_wall = blk(Vector3(214.0, y0 + 5.0, -433.0), Vector3(10.0, 10.0, 1.0), stone, true)
	fac_quad("i201", Vector3(214.0, y0, -433.9), 7.0, PI)
	fac_quad("i183", Vector3(137.2, y0, -420.0), 3.0, -PI / 2.0)

func pl_update() -> void:
	if pl_node.size() != 4 or pl_done:
		return
	var pp := player.global_position
	if pp.y < 13.0 or pp.x < 138.0 or pp.x > 227.0 or pp.z > -343.0:
		return
	if Time.get_ticks_msec() / 1000.0 < pl_lock:
		return
	for i in 4:
		var pn: Node3D = pl_node[i]
		if absf(pp.x - PL_X[i]) < 1.6 and absf(pp.z + 390.0) < 1.6 and not pl_dn[i]:
			if PL_SZ[i] == pl_next:
				pl_dn[i] = true
				create_tween().tween_property(pn, "position:y", 14.04, 0.3)
				sfx("lever", Vector3.INF, -5.0)
				pl_next += 1
				quest.text = "أحسنت (%d/4)" % (pl_next - 1)
				if pl_next > 4:
					pl_done = true
					sfx("gate", Vector3.INF, -2.0)
					create_tween().tween_property(pl_wall, "position:y", 14.0 - 6.0, 4.0)
					create_tween().tween_property(pl_gate, "position:y", 14.0 - 6.0, 4.0)
					quest.text = "✓ اتزن الضغط وانفتحت بوابة العزل"
			else:
				pl_next = 1
				pl_lock = Time.get_ticks_msec() / 1000.0 + 1.5
				for k in 4:
					pl_dn[k] = false
					create_tween().tween_property(pl_node[k], "position:y", 14.15, 0.3)
				sfx("gear", Vector3.INF, -6.0)
				quest.text = "اختلّ الترتيب: ابدأ من الأخفّ حجمًا فالأكبر"

var el_plat: Node3D
var el_up := false
var el_busy := false
var el_t := 0.0
var lib_rings: Array = []
var lib_done := false
const EL_C := Vector2(273.0, -388.0)

func build_library() -> void:
	var y0 := 14.0
	var stone := stone_mat(Color(0.95, 0.88, 0.72), 0.2)
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	var cx := 273.0
	box(Vector3(cx, y0 - 0.5, -388.5), Vector3(90.0, 1.0, 91.0), mat("cobble", 0.15, Color(0.75, 0.66, 0.52)), true)
	box(Vector3(cx, 100.5, -388.5), Vector3(92.0, 1.0, 93.0), plain(Color(0.2, 0.15, 0.1), 0.8), false)
	box(Vector3(318.5, 57.0, -388.5), Vector3(1.0, 86.0, 91.0), stone, true)
	for zz in [-343.0, -434.5]:
		box(Vector3(cx, 57.0, zz), Vector3(92.0, 86.0, 1.0), stone, true)
	for colx in [240.0, 306.0]:
		for colz in [-360.0, -418.0]:
			cyl(Vector3(colx, y0 + 15.0, colz), 1.3, 30.0, stone, true, 16)
			cyl(Vector3(colx, y0 + 0.3, colz), 1.8, 0.6, brass, false, 16)
	var lc := [Color(1.0, 0.82, 0.55), Color(0.85, 0.92, 1.0), Color(1.0, 0.72, 0.42)]
	var li := 0
	for lz in [-362.0, -390.0, -420.0]:
		for lx in [245.0, 273.0, 303.0]:
			light(Vector3(lx, y0 + 8.0, lz), 5.0, 34.0, lc[li % 3], false)
			li += 1
	light(Vector3(273.0, 38.0, -402.0), 4.0, 22.0, Color(1.0, 0.85, 0.5), false)
	for gl in [Vector2(258, -374), Vector2(288, -374), Vector2(258, -402), Vector2(288, -402)]:
		light(Vector3(gl.x, 38.0, gl.y), 3.5, 20.0, Color(1.0, 0.78, 0.5), false)
	for sx in range(236, 316, 8):
		furn("i76", Vector3(sx, y0, -342.4), 2.4, 0.5, PI)
		furn("i81", Vector3(sx + 4, y0, -433.6), 2.4, 0.5, 0.0)
		furn("i64", Vector3(318.0, y0, -350.0 - (sx - 236) * 1.0), 2.2, 0.6, -PI / 2.0)
	# المصعد الميكانيكي
	el_plat = blk(Vector3(EL_C.x, y0 + 0.15, EL_C.y), Vector3(6.0, 0.3, 6.0), brass, true)
	for px in [-2.8, 2.8]:
		for pz in [-2.8, 2.8]:
			cyl(Vector3(EL_C.x + px, y0 + 1.0, EL_C.y + pz), 0.1, 2.0, brass, false, 8)
	var gy := 34.0
	var gm := stone_mat(Color(0.85, 0.74, 0.55), 0.3)
	box(Vector3(259.5, gy - 0.25, -388.0), Vector3(19.0, 0.5, 48.0), gm, true)
	box(Vector3(286.5, gy - 0.25, -388.0), Vector3(19.0, 0.5, 48.0), gm, true)
	box(Vector3(273.0, gy - 0.25, -374.0), Vector3(8.0, 0.5, 20.0), gm, true)
	box(Vector3(273.0, gy - 0.25, -402.0), Vector3(8.0, 0.5, 20.0), gm, true)
	for sz2 in [-364.0, -412.0]:
		box(Vector3(273.0, gy + 0.55, sz2), Vector3(46.0, 1.1, 0.3), brass, true)
	for sx2 in [250.0, 296.0]:
		box(Vector3(sx2, gy + 0.55, -388.0), Vector3(0.3, 1.1, 48.0), brass, true)
	# المنظومة الفلكية المركزية: حلقات نحاسية دوّارة
	cyl(Vector3(273.0, gy + 0.4, -402.0), 2.6, 0.8, stone, true, 24)
	var rmat := plain(Color(0.9, 0.62, 0.25), 0.3, 0.2)
	rmat.emission_enabled = true
	rmat.emission = Color(0.8, 0.5, 0.15)
	rmat.emission_energy_multiplier = 1.2
	for k in 3:
		var tm := MeshInstance3D.new()
		var tr := TorusMesh.new()
		tr.outer_radius = 2.4 - k * 0.5
		tr.inner_radius = tr.outer_radius - 0.12
		tm.mesh = tr
		tm.material_override = rmat
		tm.position = Vector3(273.0, gy + 3.2, -402.0)
		tm.rotation = Vector3(k * 1.05, 0.0, k * 0.6)
		add_child(tm)
		lib_rings.append(tm)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	core.mesh = sm
	var cm := plain(Color(1.0, 0.8, 0.4), 0.2)
	cm.emission_enabled = true
	cm.emission = Color(1.0, 0.7, 0.2)
	core.material_override = cm
	core.position = Vector3(273.0, gy + 3.2, -402.0)
	add_child(core)
	fac_quad("i183", Vector3(250.2, gy, -388.0), 3.0, -PI / 2.0)

func el_near() -> bool:
	var pp := player.global_position
	return Vector2(pp.x, pp.z).distance_to(EL_C) < 3.6 and pp.x > 228.0 and absf(pp.y - el_plat.position.y) < 1.5

func el_go() -> void:
	if el_busy:
		return
	el_busy = true
	el_up = not el_up
	sfx("gear", Vector3.INF, -4.0)
	var ty := 34.15 if el_up else 14.15
	var tw := create_tween()
	tw.tween_property(el_plat, "position:y", ty, 6.0)
	tw.tween_callback(func(): el_busy = false)

func lib_update(dt: float) -> void:
	if el_plat == null or player == null:
		return
	for k in lib_rings.size():
		(lib_rings[k] as Node3D).rotate_y(dt * (0.5 + k * 0.3))
		(lib_rings[k] as Node3D).rotate_x(dt * 0.25)
	if el_busy:
		var pp := player.global_position
		if Vector2(pp.x, pp.z).distance_to(EL_C) < 4.2:
			player.global_position = Vector3(pp.x, el_plat.position.y + 0.17, pp.z)
			player.velocity.y = 0.0
	var q := player.global_position
	if q.y > 33.0 and Vector2(q.x, q.z).distance_to(Vector2(273.0, -402.0)) < 7.0 and not cut_seen.has("end"):
		lib_done = true
		play_cut("end")

func make_cart(ry: float) -> bool:
	var c := Node3D.new()
	var body := plain(Color(0.45, 0.3, 0.16), 0.6, 0.3)
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	var dark := plain(Color(0.14, 0.11, 0.09), 0.7, 0.4)
	var parts := [
		[Vector3(0, 0.75, 0), Vector3(1.7, 0.6, 3.0), body],
		[Vector3(0, 1.25, -0.3), Vector3(1.5, 0.45, 1.9), brass],
		[Vector3(0, 2.0, -0.3), Vector3(1.9, 0.12, 2.3), dark],
		[Vector3(0, 1.85, 1.15), Vector3(0.5, 0.35, 0.3), brass],
	]
	for pt in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = pt[1]
		mi.mesh = bm
		mi.material_override = pt[2]
		mi.position = pt[0]
		c.add_child(mi)
	for px in [-0.7, 0.7]:
		var pm := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.1, 0.8, 0.1)
		pm.mesh = cm
		pm.material_override = dark
		pm.position = Vector3(px, 1.6, -1.1)
		c.add_child(pm)
	for wx in [-0.95, 0.95]:
		for wz in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.45
			cy.bottom_radius = 0.45
			cy.height = 0.25
			cy.radial_segments = 14
			w.mesh = cy
			w.material_override = dark
			w.rotation.z = PI / 2.0
			w.position = Vector3(wx, 0.45, wz)
			c.add_child(w)
	c.rotation.y = ry
	add_child(c)
	last_glb = c
	return true

func place_vehicle(v: Array) -> void:
	var n: Node3D = v[0]
	var t: float = v[4]
	var lane: float = v[3]
	if int(v[1]) == 0:
		n.position.x = lane
		n.position.z = -190.0 + t
	else:
		n.position.x = t
		n.position.z = -190.0 + lane
	if v.size() > 5:
		(v[5] as Node3D).position = n.position + Vector3(0, 2.0, 0)

func update_street(dt: float) -> void:
	if vehicles.is_empty():
		return
	if player.global_position.z < -138.0 and not st_fixed:
		quest.text = "✸ المهمة: اضبط إشارات المرور الأربع (%d/4)\nالمركبات واقفة عند التقاطع" % _posts_done()
	if st_fixed:
		st_phase += dt
	var g0 := int(st_phase / 7.0) % 2 == 0
	for v in vehicles:
		var ax: int = v[1]
		var can: bool = (g0 if ax == 0 else not g0) and st_fixed
		var t: float = v[4]
		var d: float = v[2]
		var nt := t + d * 2.6 * dt
		if t * d < 0.0 and absf(t) > 6.0 and absf(nt) <= 6.0 and not can:
			nt = t
		if nt * d > 52.0:
			nt = -d * 52.0
		v[4] = nt
		place_vehicle(v)

func _posts_done() -> int:
	var n := 0
	for p in st_posts:
		if p[2]: n += 1
	return n

func street_near() -> int:
	if st_fixed or st_posts.is_empty():
		return -1
	for i in st_posts.size():
		if (not st_posts[i][2]) and player.global_position.distance_to(st_posts[i][0]) < 2.8:
			return i
	return -1

func street_set(i: int) -> void:
	st_posts[i][2] = true
	((st_posts[i][1] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(0.3, 0.9, 0.35)
	((st_posts[i][1] as MeshInstance3D).material_override as StandardMaterial3D).emission = Color(0.3, 0.9, 0.35)
	if _posts_done() >= 4:
		st_fixed = true
		quest.text = "✓ انتظمت حركة المركبات عند التقاطع"

func build_observatory() -> void:
	var c := Vector3(0, 0, -122)
	room(c, 26, 28, 12, {"s": 4.0, "n": 4.0}, "blueplaster", "mosaic")
	beams(c, 26.0, 28.0, 12.0)
	var cop := plain(Color(0.72, 0.42, 0.2), 0.3, 0.85)
	var gold := plain(Color(0.9, 0.72, 0.3), 0.25, 0.9)
	var pm := StandardMaterial3D.new()
	var st := star_tex()
	pm.albedo_texture = st
	pm.emission_enabled = true
	pm.emission_texture = st
	pm.emission_energy_multiplier = 0.35
	pm.uv1_scale = Vector3(3, 2, 1)
	for side in [-1.0, 1.0]:
		for z in [-114.0, -122.0, -130.0]:
			var pn := box(Vector3(side * 12.8, 3.6, z), Vector3(0.2, 4.0, 6.0), pm)
	# مجسم الأسطرلاب الحلقي
	box(Vector3(0, 0.5, -122), Vector3(3.0, 1.0, 3.0), mat("plaster", 0.3), true)
	cyl(Vector3(0, 1.6, -122), 0.25, 1.2, cop)
	var sph := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sph.mesh = sm
	sph.material_override = gold
	sph.position = Vector3(0, 4.0, -122)
	add_child(sph)
	for i in 3:
		var pv := Node3D.new()
		pv.position = Vector3(0, 4.0, -122)
		add_child(pv)
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.outer_radius = 1.4 + i * 0.7
		tm.inner_radius = tm.outer_radius - 0.1
		t.mesh = tm
		t.material_override = cop if i != 1 else gold
		if i == 1: t.rotation.x = PI / 2
		if i == 2: t.rotation.z = PI / 2
		pv.add_child(t)
		pv.rotation.y = astro_off[i] * PI / 2
		astro_rings.append(pv)
	# طاولة الضبط
	box(astro_pos + Vector3(0, 0.55, 0), Vector3(1.4, 1.1, 1.0), mat("wood", 0.4), true)
	box(astro_pos + Vector3(0, 1.15, 0), Vector3(1.0, 0.1, 0.8), cop, false)
	for p in [Vector3(-10, 0, -112), Vector3(10, 0, -112), Vector3(-10, 0, -132), Vector3(10, 0, -132)]:
		tripod(p)
	lantern(Vector3(0, 9.0, -122), 2.0)
	for lp in [Vector3(-8, 6, -114), Vector3(8, 6, -114), Vector3(-8, 6, -130), Vector3(8, 6, -130), Vector3(0, 8, -122)]:
		light(lp, 2.2, 15.0, Color(0.55, 0.65, 1.0))
	astro_slab = box(Vector3(0, 2.2, -136.6), Vector3(4.0, 4.4, 0.8), mat("plaster", 0.2, Color(0.8, 0.75, 0.7)))
	props(c, 26, 28, 44, 44)
	center_set(c, 26, 28, 8)
	niches(c, 26, 28, 12)

func show_chapter_end() -> void:
	if end_layer != null: return
	end_layer = CanvasLayer.new()
	end_layer.layer = 50
	add_child(end_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.07, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_layer.add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.custom_minimum_size = Vector2(760, 0)
	vb.position = Vector2(-380, -170)
	vb.add_theme_constant_override("separation", 22)
	bg.add_child(vb)
	var tx := [["نهاية الفصل الأول: بيت الحكمة", 40, Color(0.9, 0.72, 0.3)], ["﴿ وَقُل رَّبِّ زِدْنِي عِلْمًا ﴾\nسورة طه: ١١٤", 30, Color(0.92, 0.9, 0.82)], ["أنجزت: إعادة الماء، وضبط التردد، وأسطرلاب الفلك", 22, Color(0.7, 0.75, 0.85)]]
	for t in tx:
		var l := Label.new()
		l.text = t[0]
		l.add_theme_font_override("font", Gov.font)
		l.add_theme_font_size_override("font_size", t[1])
		l.add_theme_color_override("font_color", t[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(760, 0)
		vb.add_child(l)
	var b := _opt_btn("متابعة", func(): end_layer.queue_free(); end_layer = null)
	vb.add_child(b)

func astro_press() -> void:
	if astro_done: return
	var pv: Node3D = astro_rings[astro_idx]
	astro_off[astro_idx] = (astro_off[astro_idx] + 1) % 4
	create_tween().tween_property(pv, "rotation:y", pv.rotation.y + PI / 2, 0.6)
	if astro_off[astro_idx] == 0:
		astro_idx += 1
	if astro_idx >= 3:
		astro_done = true
		quest.text = "✓ اصطفت الحلقات الثلاث: تمّ ضبط الأسطرلاب"
		Gov.toast.emit("اصطفت حلقات الأسطرلاب")
		create_tween().tween_property(astro_slab, "position:y", 7.2, 3.0)
		get_tree().create_timer(3.5).timeout.connect(show_chapter_end)
	else:
		quest.text = "✸ المهمة: اصطفّ حلقات الأسطرلاب\nالحلقة %d" % (astro_idx + 1)

func tune_radio() -> void:
	if radio_done: return
	freq += 1.5
	if freq > 108.0: freq = 88.0
	radio_dial.rotation.z = -(freq - 88.0) / 20.0 * TAU * 0.9
	if abs(freq - TARGET_FREQ) <= 0.2:
		radio_done = true
		quest.text = "✓ صفا الإشارة (%.1f): فُتح باب البخار" % freq
		Gov.toast.emit("صفت الإشارة وانفتح الباب")
		create_tween().tween_property(radio_slab, "position:y", 7.2, 3.0)
	else:
		var d: float = abs(freq - TARGET_FREQ)
		quest.text = "✸ المهمة: اضبط التردد حتى تصفو الإشارة\nالتردد %.1f — %s" % [freq, "تشويش خفيف" if d < 6.0 else "تشويش شديد"]

var step_t := 0.0
var sfx_cache := {}
var sfx_live := 0
func sfx(cat: String, pos: Vector3 = Vector3.INF, vol := 0.0, loop := false) -> AudioStreamPlayer:
	if not loop and sfx_live >= 10:
		return null
	var st = null
	if sfx_cache.has(cat) and true:
		st = sfx_cache[cat]
	if st == null:
		var n := 0
		while ResourceLoader.exists("res://sfx/%s_%d.ogg" % [cat, n + 1]):
			n += 1
		var paths: Array = []
		if ResourceLoader.exists("res://sfx/%s.ogg" % cat):
			paths.append("res://sfx/%s.ogg" % cat)
		for i in range(1, n + 1):
			paths.append("res://sfx/%s_%d.ogg" % [cat, i])
		if cat == "adhan":
			paths = ["res://sfx/adhan_1.ogg"]
		var arr: Array = []
		for pth in paths:
			var r = load(pth)
			if r != null:
				arr.append(r)
		sfx_cache[cat] = arr
		st = arr
	if not (st is Array) or (st as Array).is_empty():
		return null
	var stream = (st as Array)[randi() % (st as Array).size()]
	if loop and stream is AudioStreamOggVorbis:
		stream.loop = true
	var pl := AudioStreamPlayer.new()
	pl.stream = stream
	pl.volume_db = vol
	add_child(pl)
	pl.play()
	if not loop:
		sfx_live += 1
		pl.finished.connect(func():
			sfx_live -= 1
			pl.queue_free())
	return pl

func sfx_ambient() -> void:
	sfx("hum", Vector3.INF, -22.0, true)
	sfx("water", Vector3.INF, -26.0, true)

func sfx_steps(dt: float) -> void:
	if player == null: return
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	step_t -= dt
	if v > 1.0 and player.is_on_floor() and step_t <= 0.0:
		step_t = 0.55 if v < 5.0 else 0.38
		sfx("step", Vector3.INF, -14.0)

func interact() -> void:
	if (not gate_open) and player.global_position.distance_to(Vector3(0, 0, -47.4)) < 2.4:
		use_lever()
	elif (not radio_done) and player.global_position.distance_to(radio_pos) < 2.6:
		tune_radio()
	elif (not astro_done) and player.global_position.distance_to(astro_pos) < 2.6:
		astro_press()
	elif lamp_near() >= 0:
		lamp_use(lamp_near())
	elif street_near() >= 0:
		street_set(street_near())
	elif h3_stones.size() == 3 and h3_near() >= 0:
		h3_toggle(h3_near())
	elif fl_wheel.size() == 3 and fl_near() >= 0:
		fl_toggle(fl_near())
	elif mr_node.size() == 4 and mr_near() >= 0:
		mr_toggle(mr_near())
	elif el_plat != null and el_near():
		el_go()
	elif door_near() >= 0:
		toggle_door(door_near())

func use_lever() -> void:
	if gate_open: return
	gate_open = true
	sfx("lever", Vector3.INF, -4.0)
	sfx("gate", Vector3.INF, -4.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(gate, "position:y", 3.0, 1.6)
	tw.tween_property(lever_arm, "rotation:x", 0.7, 0.6)
	west_water.visible = true
	await get_tree().create_timer(2.0).timeout
	var tw2 := create_tween()
	tw2.tween_property(slab, "position:y", 6.9, 3.0)
	quest.text = "✓ أُنجزت المهمة: أُعيد الماء إلى الآلة، وفُتح الطريق"
	Gov.toast.emit("فُتح الباب الحجري إلى مراصد النجوم")

func _ready() -> void:
	var old_up: Node = get_tree().root.get_node_or_null("Updater")
	if old_up != null and old_up.get_script().resource_path != "res://updater2.gd":
		old_up.name = "OldUpdater"
		old_up.queue_free()
		var nu: Node = load("res://updater2.gd").new()
		nu.name = "Updater"
		get_tree().root.add_child.call_deferred(nu)
	get_tree().set_auto_accept_quit(false)
	sfx_ambient()
	# ---- الحجرة الافتتاحية: حجرة الوراقين ----
	room(Vector3(0, 0, 0), 22, 22, 9, {"n": 5.0}, "sandB", "redtile")
	props(Vector3(0, 0, 0), 22, 22, 64, 11)
	center_set(Vector3(0, 0, 0), 22, 22, 5)
	niches(Vector3(0, 0, 0), 22, 22, 9)
	for x in [-6.0, 6.0]:
		for z in [-6.0, 6.0]:
			column(Vector3(x, 0, z), 8.6)
	for x in [-9.5, 9.5]:
		brazier(Vector3(x, 2.4, -3), 0.0)
		brazier(Vector3(x, 2.4, 4), 0.0)
	tripod(Vector3(-8, 0, 8.5))
	tripod(Vector3(8, 0, 8.5))
	lantern(Vector3(0, 6.2, 0), 2.8, true)
	lantern(Vector3(-5, 6.4, -5), 2.4)
	lantern(Vector3(5, 6.4, -5), 2.4)
	lantern(Vector3(0, 6.4, 6), 2.4)
	for i in 4:
		box(Vector3(-9.6 + 0, 1.4 + i * 1.5, 7.5 - 0), Vector3(0.4, 0.12, 6), mat("wood", 0.5), false)
	cog(Vector3(-10.2, 5.0, -6), 1.6, 12, Vector3.RIGHT, 0.4)
	cog(Vector3(-10.2, 5.0, -2.9), 1.0, 8, Vector3.RIGHT, -0.65)
	beams(Vector3(0, 0, 0), 22.0, 22.0, 9.0)
	for z in [-6.0, 6.0]:
		arch(Vector3(0, 0, z), 12.0, 5.2, 0.7, 0.0)
	for x in [-6.0, 6.0]:
		arch(Vector3(x, 0, 0), 12.0, 5.2, 0.7, PI / 2)
	manuscript(Vector3(0, 0, 2))
	# ---- ممر إلى حي الوراقين ----
	room(Vector3(0, 0, -21), 5, 20, 5.5, {"n": 0.0, "s": 5.0}, "plaster", "cobble")
	tripod(Vector3(-1.6, 0, -16))
	tripod(Vector3(1.6, 0, -26))
	lantern(Vector3(0, 4.2, -21), 1.2)
	# ---- قاعة الوراقين: قناة مياه ومطابع خشبية ----
	room(Vector3(0, 0, -50), 30, 36, 10, {"s": 5.0, "n": 5.0}, "coral", "mixed")
	channel(Vector3(0, 0, -50), Vector3(13, 0, -50), 3.0)
	west_water = channel(Vector3(-13, 0, -50), Vector3(0, 0, -50), 3.0)
	west_water.visible = false
	build_puzzle()
	props(Vector3(0, 0, -50), 30, 36, 120, 22)
	center_set(Vector3(0, 0, -50), 30, 36, 6)
	niches(Vector3(0, 0, -50), 30, 36, 10)
	build_workshop()
	build_observatory()
	build_streets()
	build_facades()
	build_upper_city()
	build_fortress()
	build_falaj()
	build_mirrors()
	build_plates()
	build_library()
	build_life()
	build_lamps()
	snap_props.call_deferred()
	open_world_gates()
	build_missions()
	manuscript(Vector3(3, 0, -92))
	manuscript(Vector3(-8, 0, -118))
	setup_radio_audio()
	for x in [-9.0, -3.0, 3.0, 9.0]:
		column(Vector3(x, 0, -44), 9.6)
		column(Vector3(x, 0, -56), 9.6)
		lantern(Vector3(x, 6.4, -50), 2.8, x == -3.0 or x == 3.0)
	for x in [-10.0, 10.0]:
		box(Vector3(x, 0.9, -60), Vector3(4, 1.8, 2), mat("wood", 0.4))
		box(Vector3(x, 2.1, -60), Vector3(0.5, 2.6, 0.5), mat("wood", 0.4))
		box(Vector3(x, 3.3, -60), Vector3(3.4, 0.35, 0.5), mat("wood", 0.4))
	brazier(Vector3(-14.4, 2.6, -46), 0.0)
	brazier(Vector3(14.4, 2.6, -46), 0.0)
	cog(Vector3(0, 3.0, -66.4), 2.0, 14, Vector3.RIGHT, 0.3)
	cog(Vector3(3.2, 3.0, -66.4), 1.2, 9, Vector3.RIGHT, -0.5)
	beams(Vector3(0, 0, -50), 30.0, 36.0, 10.0)
	for x in [-6.0, 0.0, 6.0]:
		for z in [-44.0, -56.0]:
			arch(Vector3(x, 0, z), 6.0, 6.6, 0.5, 0.0)
	manuscript(Vector3(-11, 0, -42))
	# ---- البيئة والإضاءة ----
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.015, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.34, 0.27)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.15
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.13, 0.08)
	env.fog_density = 0.012
	world_env = env
	var gpu := RenderingServer.get_video_adapter_name().to_lower()
	var mobile := gpu.contains("mali") or gpu.contains("adreno") or gpu.contains("powervr")
	quality = 0 if mobile and OS.get_processor_count() < 8 else (1 if mobile else 2)
	apply_quality()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# ---- اللاعب (منظور أول بلا جسد) ----
	player = CharacterBody3D.new()
	player.set_script(Player)
	player.position = Vector3(0, 0.2, 8)
	add_child(player)
	# ---- الواجهة ----
	var cl := CanvasLayer.new()
	add_child(cl)
	hud_label = Label.new()
	hud_label.text_direction = Control.TEXT_DIRECTION_RTL
	hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_label.anchor_left = 0.1
	hud_label.anchor_right = 0.9
	hud_label.anchor_top = 0.72
	hud_label.anchor_bottom = 0.96
	hud_label.add_theme_font_size_override("font_size", 26)
	hud_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	hud_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hud_label.add_theme_constant_override("outline_size", 8)
	hud_label.add_theme_font_override("font", Gov.font)
	cl.add_child(hud_label)
	chip = Label.new()
	chip.add_theme_font_override("font", Gov.font)
	chip.add_theme_font_size_override("font_size", 24)
	chip.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	chip.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	chip.add_theme_constant_override("outline_size", 6)
	chip.position = Vector2(16, 10)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			var nw := Time.get_ticks_msec()
			if nw - chip_tap_t > 1500:
				chip_taps = 0
			chip_tap_t = nw
			chip_taps += 1
			if chip_taps >= 7:
				chip_taps = 0
				Gov.admin = not Gov.admin
				Gov._save()
				quest.text = "★ وضع المشرف: " + ("مفعّل" if Gov.admin else "معطّل"))
	cl.add_child(chip)
	quest = Label.new()
	quest.text = "✸ المهمة: أعد الماء إلى الآلة (ارفع بوابة المجرى بالرافعة)"
	quest.add_theme_font_override("font", Gov.font)
	quest.add_theme_font_size_override("font_size", 25)
	quest.add_theme_color_override("font_color", Color(0.9, 0.95, 0.8))
	quest.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	quest.add_theme_constant_override("outline_size", 6)
	quest.position = Vector2(12, 54)
	panel_style(quest)
	panel_style(chip, Color(0.5, 0.8, 0.75))
	cl.add_child(quest)
	btn = Button.new()
	btn.text = "تفاعل"
	btn.add_theme_font_override("font", Gov.font)
	btn.add_theme_font_size_override("font_size", 28)
	btn.anchor_left = 0.5
	btn.anchor_right = 0.5
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = -83
	btn.offset_right = 83
	btn.offset_top = -120
	btn.offset_bottom = -30
	btn.visible = false
	btn.pressed.connect(interact)
	cl.add_child(btn)
	build_actions(cl)
	var mb := Button.new()
	mb.text = "☰"
	mb.add_theme_font_size_override("font_size", 28)
	mb.anchor_left = 1.0
	mb.anchor_right = 1.0
	mb.offset_left = -80
	mb.offset_right = -14
	mb.offset_top = 10
	mb.offset_bottom = 66
	mb.pressed.connect(func(): open_book(1))
	cl.add_child(mb)
	menu_panel = PanelContainer.new()
	menu_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_panel.visible = false
	menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	menu_panel.offset_left = -240
	menu_panel.offset_right = 240
	menu_panel.offset_top = -210
	menu_panel.offset_bottom = 210
	var vb := VBoxContainer.new()
	menu_panel.add_child(vb)
	var tl := Label.new()
	tl.add_theme_font_override("font", Gov.font)
	tl.add_theme_font_size_override("font_size", 22)
	tl.text_direction = Control.TEXT_DIRECTION_RTL
	tl.name = "T"
	vb.add_child(tl)
	vb.add_child(_opt_btn("خريطة الدروب", show_map))
	vb.add_child(_opt_btn("الخريطة الكبرى", func(): rpg.open_map()))
	vb.add_child(_opt_btn("سجل المهام", func(): rpg.open_journal()))
	vb.add_child(_opt_btn("المستوى والمهارات", func(): rpg.open_skills()))
	vb.add_child(_opt_btn("خروج من اللعبة", ask_quit))
	vb.add_child(_opt_btn("تغيير المدينة", cycle_city))
	vb.add_child(_opt_btn("تغيير الجودة", cycle_quality))
	var cb := Button.new()
	cb.text = "متابعة"
	cb.add_theme_font_override("font", Gov.font)
	cb.add_theme_font_size_override("font_size", 26)
	cb.pressed.connect(toggle_menu)
	vb.add_child(cb)
	cl.add_child(menu_panel)
	var args := OS.get_cmdline_user_args()
	if not ("--shots" in args):
		load_settings()
	if "--shots" in args:
		run_shots()
	else:
		show_title()

var title_layer: CanvasLayer

const DISTRICTS := [
	["حيّ الوراقين ودار النسخ", "أعد الماء إلى الآلة وأيقظ التروس", Vector3(0, 0.2, 8)],
	["سوق الموازين والمعاملات", "اضبط الموازين وافتح الطريق", Vector3(0, 0.2, -60)],
	["رواق الحلقات والمناظرة", "اضبط ترددات الراديو النحاسي", Vector3(-5, 0.2, -90)],
	["المرصد وخزانة الحكمة", "وجّه العدسات واكشف الأقبية", Vector3(0, 0.2, -114)],
	["شوارع المدينة والتقاطعات", "اضبط إشارات المرور الميكانيكية", Vector3(0, 0.2, -142)],
	["المدينة العليا: المسجد والبيوت", "اصعد الدرج الكبير واستكشف الحيّ", Vector3(0, 14.2, -280)],
	["حصن الأصول: قلعة المخطوطات", "وازن الأثقال بالقسط ليُفتح باب الحصن", Vector3(-30, 14.2, -312)],
	["قاعة الأفلاج: هندسة الري", "افتح البوابات المناسبة حتى يمتلئ الحوض", Vector3(30, 14.2, -312)],
	["محطة القوافل: مرايا التوجيه", "وجّه شعاع الفانوس بالمرايا إلى المستقبِل", Vector3(112, 14.2, -338)],
	["جبال الصمت: بوابة العزل", "اخطُ على أحجار الضغط من الأخفّ إلى الأثقل", Vector3(145, 14.2, -390)],
	["مكتبة الحكمة الكبرى", "اصعد بالمصعد إلى المنظومة الفلكية المركزية", Vector3(235, 14.2, -390)],
]
var map_layer: CanvasLayer

func show_map() -> void:
	if map_layer != null and is_instance_valid(map_layer):
		map_layer.queue_free()
	map_layer = CanvasLayer.new()
	map_layer.layer = 60
	add_child(map_layer)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.1, 0.07, 0.04, 0.94)
	map_layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -330
	box.offset_right = 330
	box.offset_top = -220
	box.offset_bottom = 220
	box.add_theme_constant_override("separation", 10)
	bg.add_child(box)
	var t := Label.new()
	t.text = "خريطة الدروب"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", Gov.font)
	t.add_theme_font_size_override("font_size", 32)
	t.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
	box.add_child(t)
	var done := [gate_open, gate_open, radio_done, astro_done, st_fixed, player.global_position.y > 13.0 or h3_open, h3_open, fl_done, mr_done, pl_done, lib_done]
	for i in DISTRICTS.size():
		var b := Button.new()
		b.text = ("%d  %s  —  %s%s" % [i + 1, DISTRICTS[i][0], DISTRICTS[i][1], "  ✔" if done[i] else ""])
		b.custom_minimum_size = Vector2(0, 62)
		b.add_theme_font_override("font", Gov.font)
		b.add_theme_font_size_override("font_size", 19)
		b.add_theme_color_override("font_color", Color(0.98, 0.9, 0.7))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.3, 0.2, 0.1, 0.9)
		sb.border_color = Color(0.82, 0.64, 0.34)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(14)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		var pos: Vector3 = DISTRICTS[i][2]
		var dname: String = str(DISTRICTS[i][0])
		b.pressed.connect(func():
			map_layer.queue_free()
			get_tree().paused = menu_panel.visible or Gov.is_locked()
			travel_to(pos, dname))
		box.add_child(b)
	var c := Button.new()
	c.text = "رجوع"
	c.add_theme_font_override("font", Gov.font)
	c.add_theme_font_size_override("font_size", 20)
	c.pressed.connect(func(): map_layer.queue_free())
	box.add_child(c)

const ACTS := [["س", "السجل"], ["ر", "الريشة"], ["ع", "العدسة"], ["م", "المفتاح"], ["ف", "الأسطرلاب"], ["ق", "القنديل"], ["ط", "الخطاف"], ["ص", "الصافرة"]]

const ICONS := {"س": "i101", "ر": "i67", "ع": "i99", "م": "i131", "ف": "i102", "ق": "i18", "ط": "i98", "ص": "i124"}

var bag_down := false
var bag_hold := 0.0
var bag_sec := ["س", "ر", "ع", "ف", "ق", "ص"]

func bag_hover_key() -> String:
	var mp := get_viewport().get_mouse_position()
	var best := ""
	var bd := 52.0
	for kk in bag_sec + ["م", "ط"]:
		var b: Button = act_btns[kk]
		if not b.visible:
			continue
		var c := b.get_global_rect().get_center()
		var d := c.distance_to(mp)
		if d < bd:
			bd = d
			best = kk
	return best

func set_bag(open: bool) -> void:
	if open == bag_open:
		return
	bag_open = open
	sfx("lever", Vector3.INF, -12.0)
	for kk2 in bag_sec:
		var b2: Button = act_btns[kk2]
		var tw := create_tween()
		if bag_open:
			b2.visible = true
			tw.tween_property(b2, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(b2, "modulate:a", 1.0, 0.2)
		else:
			tw.tween_property(b2, "scale", Vector2(0.3, 0.3), 0.15)
			tw.parallel().tween_property(b2, "modulate:a", 0.0, 0.15)
			tw.tween_callback(func(): b2.visible = false)

func bag_tick(dt: float) -> void:
	if not bag_down:
		return
	bag_hold += dt
	if bag_hold >= 0.3 and not bag_open:
		set_bag(true)
	if bag_open:
		var hk := bag_hover_key()
		for kk in bag_sec + ["م", "ط"]:
			var b: Button = act_btns[kk]
			b.pivot_offset = Vector2(33, 33)
			b.scale = b.scale.lerp(Vector2(1.3, 1.3) if kk == hk else Vector2.ONE, 0.4)

func snap_props() -> void:
	for k in 4:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var moved := 0
	for n in get_tree().get_nodes_in_group("props"):
		var nd := n as Node3D
		var p := nd.global_position
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.05, 0), p + Vector3(0, -2.5, 0))
		var r := space.intersect_ray(q)
		if r.is_empty():
			continue
		var gap := p.y - (r["position"] as Vector3).y
		if gap > 0.06:
			nd.global_position.y -= gap
			moved += 1
	if OS.get_cmdline_user_args().has("--shots"):
		print("SNAPPED ", moved, " of ", get_tree().get_nodes_in_group("props").size())

func panel_style(lbl: Label, accent := Color(0.9, 0.7, 0.36)) -> void:
	var p := StyleBoxFlat.new()
	p.bg_color = Color(0.07, 0.06, 0.05, 0.72)
	p.border_color = accent
	p.border_width_left = 4
	p.border_width_bottom = 1
	p.border_width_top = 1
	p.border_width_right = 1
	p.set_corner_radius_all(12)
	p.content_margin_left = 14
	p.content_margin_right = 14
	p.content_margin_top = 6
	p.content_margin_bottom = 6
	p.shadow_color = Color(0, 0, 0, 0.45)
	p.shadow_size = 5
	lbl.add_theme_stylebox_override("normal", p)

func build_actions(cl: CanvasLayer) -> void:
	for i in ACTS.size():
		var outer := i >= 4
		var j := i - (4 if outer else 0)
		var rad := 175.0 if outer else 105.0
		var a := PI * (0.5 + j / 3.0 * 0.5)
		var cx := -110.0 + cos(a) * rad
		var cy := -110.0 - sin(a) * rad
		var b := Button.new()
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		b.anchor_top = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = cx - 33
		b.offset_right = cx + 33
		b.offset_top = cy - 33
		b.offset_bottom = cy + 33
		var k: String = ACTS[i][0]
		var live: bool = true
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.07, 0.04, 0.78)
		sb.border_color = Color(0.9, 0.7, 0.36, 0.95 if live else 0.45)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(33)
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_size = 6
		var sbp := sb.duplicate() as StyleBoxFlat
		sbp.bg_color = Color(0.3, 0.2, 0.09, 0.92)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("focus", sb)
		b.add_theme_stylebox_override("pressed", sbp)
		var ip: String = "res://fac/%s.png" % ICONS[k]
		if ResourceLoader.exists(ip):
			var tr := TextureRect.new()
			tr.texture = load(ip)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.offset_left = 11
			tr.offset_right = -11
			tr.offset_top = 9
			tr.offset_bottom = -15
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.modulate = Color(1, 1, 1, 1.0 if live else 0.5)
			b.add_child(tr)
		var lb := Label.new()
		lb.text = str(ACTS[i][1])
		lb.add_theme_font_override("font", Gov.font)
		lb.add_theme_font_size_override("font_size", 15)
		lb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
		lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		lb.add_theme_constant_override("shadow_offset_x", 1)
		lb.add_theme_constant_override("shadow_offset_y", 1)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lb.offset_top = -17
		lb.offset_bottom = -1
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lb)
		b.pressed.connect(func(): action_pressed(k))
		cl.add_child(b)
		act_btns[k] = b
	var jb := Button.new()
	jb.anchor_left = 1.0
	jb.anchor_right = 1.0
	jb.anchor_top = 1.0
	jb.anchor_bottom = 1.0
	jb.offset_left = -150
	jb.offset_right = -70
	jb.offset_top = -150
	jb.offset_bottom = -70
	var jsb := StyleBoxFlat.new()
	jsb.bg_color = Color(0.25, 0.17, 0.08, 0.85)
	jsb.border_color = Color(0.95, 0.75, 0.38)
	jsb.set_border_width_all(3)
	jsb.set_corner_radius_all(40)
	for st in ["normal", "hover", "focus", "pressed"]:
		jb.add_theme_stylebox_override(st, jsb)
	jb.text = "قفز"
	jb.add_theme_font_override("font", Gov.font)
	jb.add_theme_font_size_override("font_size", 20)
	jb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	jb.pressed.connect(func():
		if player.is_on_floor() and not player.in_sacred(player.global_position):
			sfx("step", Vector3.INF, -8.0)
		player.jump())
	cl.add_child(jb)
	# حقيبة الأدوات: الأدوات الثانوية مخفية وتنبثق بأنيميشن عند فتحها
	var sec := ["س", "ر", "ع", "ف", "ق", "ص"]
	for kk in sec:
		var bb: Button = act_btns[kk]
		bb.pivot_offset = Vector2(33, 33)
		bb.visible = false
		bb.scale = Vector2(0.3, 0.3)
		bb.modulate.a = 0.0
	var bag := Button.new()
	bag.anchor_left = 1.0
	bag.anchor_right = 1.0
	bag.anchor_top = 1.0
	bag.anchor_bottom = 1.0
	bag.offset_left = -250
	bag.offset_right = -180
	bag.offset_top = -62
	bag.offset_bottom = 8
	bag.pivot_offset = Vector2(35, 35)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.12, 0.2, 0.22, 0.88)
	bsb.border_color = Color(0.9, 0.7, 0.36)
	bsb.set_border_width_all(3)
	bsb.set_corner_radius_all(35)
	bsb.shadow_color = Color(0, 0, 0, 0.5)
	bsb.shadow_size = 6
	for st2 in ["normal", "hover", "focus", "pressed"]:
		bag.add_theme_stylebox_override(st2, bsb)
	bag.text = "الحقيبة"
	bag.add_theme_font_override("font", Gov.font)
	bag.add_theme_font_size_override("font_size", 16)
	bag.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	bag.button_down.connect(func():
		bag_down = true
		bag_hold = 0.0)
	bag.button_up.connect(func():
		bag_down = false
		if bag_hold >= 0.3:
			var pick := bag_hover_key()
			set_bag(false)
			if pick != "":
				action_pressed(pick)
		else:
			set_bag(not bag_open))
	cl.add_child(bag)

var lamp: OmniLight3D
var bag_open := false
var guide_ping := 0.0
var g_beam: MeshInstance3D
var g_arrow: Label
var g_lbl: Label

func guide_done() -> Array:
	return [gate_open, radio_done, astro_done, st_fixed, player.global_position.y > 13.0 or h3_open, h3_open, fl_done, mr_done, pl_done, lib_done]

var fov_zoom := false
var g_target_override := Vector3.INF
var guide_custom := Vector3.INF
var guide_custom_name := ""
var rpg_saved: Variant = {}
var rpg: Node

func guide_current() -> Array:
	if g_target_override != Vector3.INF:
		return [g_target_override, "تابع حلقات المهمة الجانبية", 0]
	if guide_custom != Vector3.INF:
		if guide_custom.distance_to(player.global_position) < 5.0:
			guide_custom = Vector3.INF
		else:
			return [guide_custom, "هدفك: " + guide_custom_name, 0]
	var tg := [
		[Vector3(0, 0, -47.4), "افتح بوابة المجرى: أدِر العجلة قرب الرافعة في قاعة الوراقين"],
		[radio_pos, "اضبط الراديو النحاسي على التردد الصافي"],
		[astro_pos, "اصطفّ حلقات الأسطرلاب في المرصد"],
		[Vector3(0, 0.2, -142), "اضبط إشارات المرور الأربع في الشارع"],
		[Vector3(0, 14.2, -280), "اصعد الدرج الكبير إلى المدينة العليا"],
		[Vector3(-30, 14.2, -312), "وازن الأثقال بالقسط في حصن الأصول"],
		[Vector3(30, 14.2, -312), "افتح بوابات قاعة الأفلاج حتى يمتلئ الحوض"],
		[Vector3(112, 14.2, -338), "وجّه شعاع الفانوس بالمرايا إلى المستقبِل"],
		[Vector3(145, 14.2, -390), "اخطُ على أحجار الضغط من الأخفّ إلى الأثقل"],
		[Vector3(235, 14.2, -390), "اصعد بالمصعد إلى المنظومة الفلكية"],
	]
	var d := guide_done()
	if not gate_open:
		return tg[0] + [0]
	if guide_manual >= 0 and guide_manual < tg.size() and not d[guide_manual]:
		return tg[guide_manual] + [guide_manual]
	var best := -1
	var bd := 1.0e9
	for i in tg.size():
		if d[i]:
			continue
		var di: float = (tg[i][0] as Vector3).distance_to(player.global_position)
		if di < bd:
			bd = di
			best = i
	return (tg[best] + [best]) if best >= 0 else []

var guide_manual := -1
var g_trail: Array = []

func route_for(idx: int, pp: Vector3, tp: Vector3) -> Array:
	var spine: Array = [Vector3(0, 0, -47.4), Vector3(0, 0, -142), Vector3(0, 0, -232), Vector3(0, 14.2, -280), Vector3(0, 14.2, -312)]
	var r: Array = []
	match idx:
		0, 1, 2:
			r = [pp, tp]
		3:
			r = [Vector3(0, 0, -47.4), tp]
		4:
			r = spine.slice(0, 4)
			r.append(tp)
		5:
			r = spine + [tp]
		6:
			r = spine + [Vector3(46, 14.2, -312), tp]
		7:
			r = spine + [Vector3(112, 14.2, -312), tp]
		8:
			r = spine + [Vector3(112, 14.2, -312), Vector3(112, 14.2, -390), tp]
		_:
			r = spine + [Vector3(112, 14.2, -312), Vector3(112, 14.2, -390), Vector3(200, 14.2, -390), tp]
	return r

func update_trail(idx: int, pp: Vector3, tp: Vector3) -> void:
	if g_trail.is_empty():
		var tm := StandardMaterial3D.new()
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.albedo_color = Color(1.0, 0.82, 0.3, 0.85)
		tm.no_depth_test = false
		for k in 16:
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.3
			cm.bottom_radius = 0.3
			cm.height = 0.03
			mi.mesh = cm
			mi.material_override = tm.duplicate()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			g_trail.append(mi)
	var pts: Array = route_for(idx, pp, tp)
	# أقرب نقطة على المسار إلى اللاعب
	var bi := 0
	var bt := 0.0
	var bd := 1.0e9
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ab := b - a
		var tt := clampf((pp - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var dd := (a + ab * tt).distance_to(pp)
		if dd < bd:
			bd = dd
			bi = i
			bt = tt
	var dist_ahead := 3.0 + fmod(Time.get_ticks_msec() / 1000.0 * 2.0, 2.5)
	var seg := bi
	var cur: Vector3 = (pts[bi] as Vector3).lerp(pts[bi + 1], bt)
	var k := 0
	while k < g_trail.size():
		var mi: MeshInstance3D = g_trail[k]
		var rem := dist_ahead
		var p := cur
		var sg := seg
		var ok := true
		while rem > 0.0:
			var nxt: Vector3 = pts[sg + 1]
			var dl := p.distance_to(nxt)
			if dl >= rem:
				p = p.move_toward(nxt, rem)
				rem = 0.0
			else:
				rem -= dl
				p = nxt
				sg += 1
				if sg >= pts.size() - 1:
					ok = false
					break
		mi.visible = ok
		if ok:
			mi.global_position = Vector3(p.x, p.y + 0.06, p.z)
			var al := clampf(1.0 - float(k) / float(g_trail.size()), 0.15, 1.0)
			((mi.material_override) as StandardMaterial3D).albedo_color.a = al * 0.9
		dist_ahead += 2.6
		k += 1

func guide_cycle() -> void:
	var d := guide_done()
	var n := d.size()
	var start := guide_manual if guide_manual >= 0 else -1
	for k in range(1, n + 1):
		var i := (start + k) % n
		if not d[i] and i != 0:
			guide_manual = i
			return
	guide_manual = -1

func update_guide(dt: float) -> void:
	if player == null or quest == null:
		return
	if g_arrow == null:
		var par := quest.get_parent()
		g_arrow = Label.new()
		g_arrow.text = "▲"
		g_arrow.add_theme_font_size_override("font_size", 54)
		g_arrow.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
		g_arrow.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		g_arrow.add_theme_constant_override("outline_size", 8)
		g_arrow.size = Vector2(60, 66)
		g_arrow.pivot_offset = Vector2(30, 33)
		g_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		par.add_child(g_arrow)
		g_lbl = Label.new()
		g_lbl.add_theme_font_override("font", Gov.font)
		g_lbl.add_theme_font_size_override("font_size", 22)
		g_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
		g_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		g_lbl.add_theme_constant_override("outline_size", 6)
		g_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		g_lbl.custom_minimum_size = Vector2(640, 0)
		g_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel_style(g_lbl, Color(1.0, 0.82, 0.35))
		par.add_child(g_lbl)
		g_beam = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.35
		cm.bottom_radius = 0.35
		cm.height = 70.0
		g_beam.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(1.0, 0.8, 0.3, 0.28)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		g_beam.material_override = bm
		g_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g_beam)
	var g := guide_current()
	var vs := get_viewport().get_visible_rect().size
	if g.size() == 0 or Gov.is_locked():
		g_arrow.visible = false
		g_lbl.visible = false
		g_beam.visible = false
		for mm in g_trail:
			(mm as Node3D).visible = false
		return
	var tp: Vector3 = g[0]
	var pp := player.global_position
	var dist := Vector2(tp.x - pp.x, tp.z - pp.z).length()
	var loc := player.global_transform.basis.inverse() * (tp - pp)
	g_arrow.visible = dist > 3.0
	g_arrow.rotation = atan2(loc.x, -loc.z)
	g_arrow.position = Vector2(vs.x - 270.0, 50.0)
	g_lbl.visible = true
	g_lbl.text = "%s  —  %d م" % [str(g[1]), int(dist)]
	g_lbl.position = Vector2(12.0, quest.position.y + quest.size.y + 8.0)
	g_beam.visible = true
	g_beam.global_position = Vector3(tp.x, tp.y + 35.0, tp.z)
	update_trail(int(g[2]), pp, tp)
	guide_ping = maxf(0.0, guide_ping - dt)
	var a := 0.28 + 0.1 * sin(Time.get_ticks_msec() / 300.0) + (0.4 if guide_ping > 0.0 else 0.0)
	(g_beam.material_override as StandardMaterial3D).albedo_color.a = a

func action_pressed(k: String) -> void:
	match k:
		"س": open_book(1)
		"م", "ف": interact()
		"ط":
			if seal_n < 3:
				quest.text = "اجمع 3 أختام ذهبية لتنال الخطاف (%d/3)" % seal_n
			elif player.fire_hook():
				sfx("gear", Vector3.INF, -6.0)
			elif player.sacred_hit:
				quest.text = "للمسجد حرمته: لا يُتسلَّق ولا يُقفز فيه"
			else:
				quest.text = "وجّه الكاميرا إلى جدار أو حافة قريبة ثم أطلق الخطاف"
		"ر":
			guide_cycle()
			var g := guide_current()
			quest.text = ("✸ " + str(g[1])) if g.size() > 0 else "اكتملت الدروب: استكشف بحرية"
		"ع":
			var tw := create_tween()
			fov_zoom = not fov_zoom
			tw.tween_property(player.cam, "fov", 40.0 if fov_zoom else 68.0, 0.25)
			sfx("gear", Vector3.INF, -12.0)
		"ق":
			if lamp == null:
				lamp = OmniLight3D.new()
				lamp.light_color = Color(1.0, 0.82, 0.5)
				lamp.omni_range = 11.0
				lamp.light_energy = 1.6
				lamp.visible = false
				player.cam.add_child(lamp)
				if rpg != null:
					rpg.apply_skills()
			lamp.visible = not lamp.visible
			sfx("lever", Vector3.INF, -8.0)
		"ص":
			guide_ping = 2.5
			var g2 := guide_current()
			if g2.size() > 0:
				quest.text = "النداء: الهدف على بُعد %d م" % int(player.global_position.distance_to(g2[0]))
			sfx("pump", Vector3.INF, -6.0)

func open_book(tab: int) -> void:
	if book_layer != null and is_instance_valid(book_layer):
		return
	book_layer = preload("res://book.gd").new()
	add_child(book_layer)
	book_layer.call("setup", self, tab)
	get_tree().paused = true

func book_closed() -> void:
	book_layer = null
	save_game()
	get_tree().paused = menu_panel.visible or Gov.is_locked()

const SAVE := "user://save.cfg"
var sens := 1.0
var ui_scale := 1.0
var save_t := 0.0

func _no_save() -> bool:
	return OS.get_cmdline_user_args().has("--shots")

func save_game() -> void:
	if _no_save() or player == null:
		return
	var cf := ConfigFile.new()
	cf.set_value("p", "gate", gate_open)
	cf.set_value("p", "radio", radio_done)
	cf.set_value("p", "astro", astro_done)
	cf.set_value("p", "street", st_fixed)
	cf.set_value("p", "bc", bc_got)
	cf.set_value("p", "ms", ms_seen.keys())
	cf.set_value("p", "seals", seal_got)
	cf.set_value("p", "lamps", lamps_lit)
	cf.set_value("p", "chapters", [fl_done, mr_done, pl_done, lib_done, h3_open])
	if rpg != null:
		cf.set_value("p", "rpg", rpg.to_dict())
	cf.set_value("p", "pos", player.global_position)
	cf.set_value("p", "rot", player.rotation.y)
	cf.set_value("s", "sens", sens)
	cf.set_value("s", "ui", ui_scale)
	cf.set_value("s", "quality", quality)
	cf.set_value("s", "city", Gov.city)
	cf.save(SAVE)

func has_save() -> bool:
	return FileAccess.file_exists(SAVE)

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE) != OK:
		return
	set_sens(float(cf.get_value("s", "sens", 1.0)), false)
	set_ui_scale(float(cf.get_value("s", "ui", 1.0)), false)
	quality = int(cf.get_value("s", "quality", quality))
	apply_quality()
	Gov.city = int(cf.get_value("s", "city", Gov.city))

func load_game() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE) != OK:
		return
	rpg_saved = cf.get_value("p", "rpg", {})
	for k in cf.get_value("p", "ms", []):
		ms_seen[int(k)] = true
	for k in cf.get_value("p", "lamps", []):
		var li := int(k)
		if li < lamps.size() and not lamps_lit.has(li):
			lamps_lit.append(li)
			lamp_set_lit(li)
	for k in cf.get_value("p", "seals", []):
		var si := int(k)
		if si < seals.size() and not seal_got.has(si):
			(seals[si] as Node3D).visible = false
			seal_got.append(si)
			seal_n += 1
	if bool(cf.get_value("p", "gate", false)) and not gate_open:
		use_lever()
	if bool(cf.get_value("p", "radio", false)) and not radio_done:
		radio_done = true
		radio_slab.position.y = 7.2
	if bool(cf.get_value("p", "astro", false)) and not astro_done:
		astro_done = true
		astro_slab.position.y = 7.2
	bc_got = bool(cf.get_value("p", "bc", false))
	if bool(cf.get_value("p", "street", false)) and not st_fixed:
		for i in st_posts.size():
			street_set(i)
	player.global_position = cf.get_value("p", "pos", Vector3(0, 0.2, 8))
	player.rotation.y = float(cf.get_value("p", "rot", 0.0))

func set_sens(v: float, store := true) -> void:
	sens = v
	if player != null:
		player.set("sens", v)
	if store:
		save_game()

func set_ui_scale(v: float, store := true) -> void:
	ui_scale = v
	for k in act_btns:
		var b: Button = act_btns[k]
		b.pivot_offset = Vector2(33, 33)
		b.scale = Vector2(v, v)
	if store:
		save_game()

func _title_btn(text: String, cb: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 58 if primary else 50)
	b.add_theme_font_override("font", Gov.font)
	b.add_theme_font_size_override("font_size", 28 if primary else 22)
	b.add_theme_color_override("font_color", Color(0.98, 0.9, 0.7))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.32, 0.22, 0.11, 0.9) if primary else Color(0.2, 0.14, 0.08, 0.78)
	sb.border_color = Color(0.82, 0.64, 0.34)
	sb.set_border_width_all(3 if primary else 2)
	sb.set_corner_radius_all(26)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b

func _t_continue() -> void:
	title_layer.queue_free()
	load_game()

func _t_new() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	title_layer.queue_free()

func _t_start() -> void:
	title_layer.queue_free()

func _t_book() -> void:
	open_book(1)

func _t_set() -> void:
	open_book(4)

func show_title() -> void:
	title_layer = CanvasLayer.new()
	title_layer.layer = 50
	add_child(title_layer)
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	var img := Image.load_from_file("res://ui/title.jpg")
	if ResourceLoader.exists("res://ui/title.jpg"):
		bg.texture = load("res://ui/title.jpg")
	elif img != null:
		bg.texture = ImageTexture.create_from_image(img)
	title_layer.add_child(bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0, 0, 0, 0.18)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -170
	box.offset_right = 170
	box.offset_top = -330
	box.offset_bottom = -20
	box.add_theme_constant_override("separation", 10)
	bg.add_child(box)
	if has_save():
		box.add_child(_title_btn("متابعة الرحلة", _t_continue, true))
		box.add_child(_title_btn("رحلة جديدة", _t_new))
	else:
		box.add_child(_title_btn("ابدأ الرحلة", _t_start, true))
	box.add_child(_title_btn("سجل التحصيل", _t_book))
	box.add_child(_title_btn("الإعدادات والسكينة", _t_set))
	var verse := Label.new()
	verse.text = "﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾"
	verse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	verse.add_theme_font_override("font", Gov.font)
	verse.add_theme_font_size_override("font_size", 22)
	verse.add_theme_color_override("font_color", Color(0.9, 0.78, 0.52))
	box.add_child(verse)

func _process(dt: float) -> void:
	sfx_steps(dt)
	chip_t += dt
	if chip_t > 1.0:
		chip_t = 0.0
		var tt: Dictionary = Gov.today_times()
		var nx := ""
		for k in ["fajr", "dhuhr", "asr", "maghrib", "isha"]:
			if tt.t[k] > tt.L.h:
				nx = "%s %s" % [Gov.PN[k], Gov.fmt(tt.t[k])]
				break
		if nx == "":
			nx = "الفجر " + Gov.fmt(tt.t.fajr)
		chip.text = ("★ " if Gov.admin else "") + "🕌 " + nx + "    ⏱ " + str(Gov.used_min()) + "/" + str(Gov.DAILY_LIMIT_MIN) + " د"
	var t := Time.get_ticks_msec() / 1000.0
	for f in flames:
		var l: OmniLight3D = f[0]
		l.light_energy = f[1] * (0.88 + 0.12 * sin(t * 9.0 + f[2]) * sin(t * 4.3 + f[2]))
	pump_radio()
	update_street(dt)
	update_life(t)
	update_missions(dt)
	update_guide(dt)
	bag_tick(dt)
	if rpg == null and player != null and quest != null and not Engine.is_editor_hint() and lamps.size() > 0:
		make_rpg()
	pl_update()
	lib_update(dt)
	cut_check()
	mosque_audio()
	update_broadcast(dt)
	save_t += dt
	if save_t > 15.0:
		save_t = 0.0
		save_game()
	if act_btns.has("م"):
		(act_btns["م"] as Button).modulate = Color(1.6, 1.3, 0.7) if btn.visible else Color(1, 1, 1, 0.8)
	for g in gears:
		(g[0] as Node3D).rotate_object_local(Vector3.UP, g[1] * dt)
	btn.visible = lamp_near() >= 0 or street_near() >= 0 or ((not gate_open) and player.global_position.distance_to(Vector3(0, 0, -47.4)) < 2.4) or ((not radio_done) and player.global_position.distance_to(radio_pos) < 2.6) or ((not astro_done) and player.global_position.distance_to(astro_pos) < 2.6)
	if gate_open:
		wheel.rotate_z(-1.1 * dt)
	# مخطوطات: النص يظهر عند الاقتراب
	var idx := -1
	for i in MS.size():
		if (MS[i][0] as Vector3).distance_to(player.global_position) < 2.6: idx = i
	var near := idx >= 0
	if near and (not near_ms or idx != cur_ms):
		near_ms = true
		cur_ms = idx
		ms_seen[idx] = true
		show_text(MS[idx][1])
	elif not near and near_ms:
		near_ms = false
		typing = false
		hud_label.text = ""

const MS := [
	[Vector3(0, 0, 2), "بسم الله الرحمن الرحيم. ابدأ عزمك بالتفكر والتدبر؛ فكل بناء عظيم يبدأ بلبنة إتقان، ولا تعجل، فإن في روية الخُطا سلامة الفكر."],
	[Vector3(-11, 0, -42), "كتب الخوارزمي في مقدمة كتابه «الجبر والمقابلة» أنه ألّفه لما يحتاجه الناس في المواريث والوصايا والتجارة ومسح الأراضي وشقّ القنوات. فالعلم النافع هو ما يُخدَم به الناس."],
	[Vector3(0, 0, -81), "قال النبي ﷺ: «مَن سلك طريقًا يلتمس فيه علمًا سهّل الله له به طريقًا إلى الجنة». رواه مسلم."],
	[Vector3(3, 0, -92), "﴿إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا﴾ النساء ١٠٣. بالمواقيت الدقيقة تُضبط العبادة والعمل."],
	[Vector3(-8, 0, -118), "﴿الَّذِينَ يَذْكُرُونَ اللَّهَ قِيَامًا وَقُعُودًا وَعَلَىٰ جُنُوبِهِمْ وَيَتَفَكَّرُونَ فِي خَلْقِ السَّمَاوَاتِ وَالْأَرْضِ﴾ آل عمران ١٩١."],
]
var cur_ms := -1

func apply_quality() -> void:
	var e := world_env
	e.glow_enabled = true
	e.ssao_enabled = quality >= 2 and str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) != "gl_compatibility"
	e.volumetric_fog_enabled = e.ssao_enabled
	if not OS.get_cmdline_user_args().has("--shots"):
		get_viewport().scaling_3d_scale = [1.0, 1.0, 1.0][quality]
	if not OS.get_cmdline_user_args().has("--shots"):
		get_viewport().msaa_3d = Viewport.MSAA_2X if quality == 1 else (Viewport.MSAA_4X if quality == 2 else Viewport.MSAA_DISABLED)

var quit_layer: CanvasLayer

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if quit_layer != null and is_instance_valid(quit_layer):
			close_quit()
		else:
			ask_quit()

func close_quit() -> void:
	if quit_layer != null and is_instance_valid(quit_layer):
		quit_layer.queue_free()
	quit_layer = null
	get_tree().paused = menu_panel.visible or Gov.is_locked()

func ask_quit() -> void:
	if quit_layer != null and is_instance_valid(quit_layer):
		return
	quit_layer = CanvasLayer.new()
	quit_layer.layer = 95
	quit_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(quit_layer)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.03, 0.02, 0.88)
	quit_layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -260
	box.offset_right = 260
	box.offset_top = -110
	box.offset_bottom = 110
	box.add_theme_constant_override("separation", 16)
	bg.add_child(box)
	var t := Label.new()
	t.text = "هل تريد الخروج من اللعبة؟\nيُحفظ تقدمك تلقائيًا"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", Gov.font)
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	box.add_child(t)
	var stay := _opt_btn("البقاء في اللعبة", close_quit)
	stay.custom_minimum_size = Vector2(0, 70)
	box.add_child(stay)
	var out := _opt_btn("خروج", func():
		save_game()
		Gov._save()
		get_tree().quit())
	out.custom_minimum_size = Vector2(0, 70)
	box.add_child(out)
	get_tree().paused = true

func _opt_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", Gov.font)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(cb)
	return b

func cycle_city() -> void:
	Gov.city = (Gov.city + 1) % Gov.CITIES.size()
	Gov._save()
	refresh_menu()

func cycle_quality() -> void:
	quality = (quality + 1) % 3
	apply_quality()
	refresh_menu()

func refresh_menu() -> void:
	if menu_panel.visible:
		menu_panel.visible = false
		toggle_menu()

func toggle_menu() -> void:
	menu_panel.visible = not menu_panel.visible
	get_tree().paused = menu_panel.visible or Gov.is_locked()
	if menu_panel.visible:
		var tt: Dictionary = Gov.today_times()
		var s := "مواقيت الصلاة (" + str(Gov.CITIES[Gov.city][0]) + ")\n"
		for k in ["fajr", "dhuhr", "asr", "maghrib", "isha"]:
			s += Gov.PN[k] + ": " + Gov.fmt(tt.t[k]) + "\n"
		s += "\nالجودة: " + QN[quality]
		s += "\nقفل الصلاة والحد اليومي ثابتان لا يُعطَّلان."
		(menu_panel.find_child("T", true, false) as Label).text = s

func show_text(s: String) -> void:
	typing = true
	hud_label.text = ""
	for ch in s:
		if not typing: return
		hud_label.text += ch
		await get_tree().create_timer(0.03).timeout

func mr_shots() -> void:
	fl_done = true
	mr_gate.position.y = 8.0
	player.global_position = Vector3(60.0, 14.2, -352.0)
	player.rotation.y = -PI / 2.0
	for k in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/mr1.png"))
	for t in [[0, 1], [1, 1], [2, 1], [3, 2]]:
		mr_st[t[0]] = t[1]
	mr_update()
	player.global_position = Vector3(124.0, 14.2, -352.0)
	player.rotation.y = PI * 0.75
	for k in 60:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/mr2.png"))

var movers: Array = []

func build_life() -> void:
	var brass := plain(Color(0.78, 0.55, 0.25), 0.3, 0.85)
	var dark := plain(Color(0.2, 0.15, 0.11), 0.6, 0.5)
	var iron := plain(Color(0.35, 0.33, 0.32), 0.5, 0.8)
	# مكابس على جانبي الشارع
	for side in [-1.0, 1.0]:
		var zz := -150.0
		while zz > -232.0:
			box(Vector3(side * 15.9, 0.5, zz), Vector3(1.0, 1.0, 1.4), dark, false)
			var rod := cyl(Vector3(side * 15.9, 1.6, zz), 0.28, 2.2, brass)
			movers.append([rod, rod.position, Vector3.UP, 0.9, 1.6 + fmod(zz, 3.0) * 0.1, zz * 0.37])
			zz -= 5.5
	# عربات علوية على قضبان تعبر الشارع
	var zz2 := -150.0
	while zz2 > -230.0:
		box(Vector3(0, 7.6, zz2), Vector3(34, 0.25, 0.35), iron, false)
		var tr := Node3D.new()
		tr.position = Vector3(0, 6.9, zz2)
		add_child(tr)
		var tb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.6, 0.9, 1.1)
		tb.mesh = bm
		tb.material_override = brass
		tr.add_child(tb)
		var ch := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.08, 0.7, 0.08)
		ch.mesh = cm
		ch.material_override = dark
		ch.position = Vector3(0, 0.8, 0)
		tr.add_child(ch)
		movers.append([tr, tr.position, Vector3.RIGHT, 14.0, 0.5 + fmod(absf(zz2), 7.0) * 0.05, zz2])
		zz2 -= 13.0
	# بندولات معلّقة
	for zp in [-158.0, -176.0, -206.0, -224.0]:
		for xp in [-9.0, 9.0]:
			box(Vector3(xp, 7.6, zp), Vector3(0.3, 0.3, 0.3), iron, false)
			var pv := Node3D.new()
			pv.position = Vector3(xp, 7.5, zp)
			add_child(pv)
			var arm := MeshInstance3D.new()
			var am := CylinderMesh.new()
			am.top_radius = 0.04
			am.bottom_radius = 0.04
			am.height = 2.6
			arm.mesh = am
			arm.material_override = dark
			arm.position = Vector3(0, -1.3, 0)
			pv.add_child(arm)
			var bob := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.4
			sm.height = 0.8
			bob.mesh = sm
			bob.material_override = brass
			bob.position = Vector3(0, -2.7, 0)
			pv.add_child(bob)
			movers.append([pv, Vector3.ZERO, Vector3.FORWARD, 0.5, 1.9, xp + zp])
	# عجلات تروس على الجدران
	for zc in [-160.0, -184.0, -212.0]:
		cog(Vector3(-16.4, 4.0, zc), 1.7, 14, Vector3.RIGHT, 0.5)
		cog(Vector3(16.4, 4.0, zc + 6.0), 1.3, 11, Vector3.RIGHT, -0.7)
	# المدينة العليا: عربات علوية وبندولات
	for zu in [-268.0, -284.0, -300.0, -316.0]:
		box(Vector3(0, 21.8, zu), Vector3(40, 0.25, 0.35), iron, false)
		var tu := Node3D.new()
		tu.position = Vector3(0, 21.1, zu)
		add_child(tu)
		var tub := MeshInstance3D.new()
		var tum := BoxMesh.new()
		tum.size = Vector3(1.8, 1.0, 1.2)
		tub.mesh = tum
		tub.material_override = brass
		tu.add_child(tub)
		movers.append([tu, tu.position, Vector3.RIGHT, 16.0, 0.45 + fmod(absf(zu), 5.0) * 0.04, zu])

func update_life(t: float) -> void:
	for m in movers:
		var n: Node3D = m[0]
		if m[2] == Vector3.FORWARD:
			n.rotation.x = sin(t * float(m[4]) + float(m[5])) * float(m[3])
		else:
			n.position = (m[1] as Vector3) + (m[2] as Vector3) * (sin(t * float(m[4]) + float(m[5])) * float(m[3]))

func life_shots() -> void:
	gate_open = true
	radio_done = true
	astro_done = true
	st_fixed = false
	player.global_position = Vector3(0.0, 1.3, -60.0)
	player.rotation.y = 0.0
	lamp_use(0)
	lamp_use(1)
	for k in 90:
		await get_tree().process_frame
	player.cam.rotation.x = 0.1
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/life1.png"))

var lamps: Array = []
var lamps_lit: Array = []
const LAMP_POS := [Vector3(-12.5, 0, -165), Vector3(12.5, 0, -176), Vector3(-12.5, 0, -214), Vector3(12.5, 0, -226), Vector3(-12.5, 14.2, -275), Vector3(12.5, 14.2, -300), Vector3(-12, 0, -40), Vector3(12, 0, -62)]
const LAMP_COL := [Color(1.0, 0.75, 0.35), Color(0.5, 0.9, 0.8), Color(1.0, 0.55, 0.35), Color(0.7, 0.8, 1.0)]

func open_world_gates() -> void:
	# عالم مفتوح: كل البوابات بين الأحياء مفتوحة من البداية، والمهام تُنجَز بأي ترتيب
	for n in [fl_wall, mr_gate, mr_wall, mr_gate2, pl_wall, pl_gate]:
		if n != null:
			(n as Node3D).position.y = 8.0

func build_lamps() -> void:
	var iron := plain(Color(0.3, 0.27, 0.25), 0.5, 0.8)
	for i in LAMP_POS.size():
		var p: Vector3 = LAMP_POS[i]
		box(p + Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.6), iron, false)
		cyl(p + Vector3(0, 1.2, 0), 0.1, 1.8, iron)
		var gm := plain(Color(0.25, 0.22, 0.2), 0.3, 0.2)
		var gl := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.32
		sm.height = 0.64
		gl.mesh = sm
		gl.material_override = gm
		gl.position = p + Vector3(0, 2.3, 0)
		add_child(gl)
		var li := OmniLight3D.new()
		li.light_color = LAMP_COL[i % LAMP_COL.size()]
		li.omni_range = 12.0
		li.light_energy = 2.2
		li.visible = false
		li.position = p + Vector3(0, 2.4, 0)
		add_child(li)
		lamps.append([p, gl, li, LAMP_COL[i % LAMP_COL.size()]])

func lamp_set_lit(i: int) -> void:
	var l: Array = lamps[i]
	var m := plain(l[3], 0.3, 0.0, 3.0)
	(l[1] as MeshInstance3D).material_override = m
	(l[2] as OmniLight3D).visible = true

func lamp_near() -> int:
	if player == null:
		return -1
	for i in lamps.size():
		if lamps_lit.has(i):
			continue
		if (lamps[i][0] as Vector3).distance_to(player.global_position) < 2.8:
			return i
	return -1

func lamp_use(i: int) -> void:
	lamps_lit.append(i)
	lamp_set_lit(i)
	sfx("lever", Vector3.INF, -4.0)
	if lamps_lit.size() >= lamps.size():
		quest.text = "✓ أُضيئت مصابيح المدينة كلها (%d/%d): أحسنت" % [lamps_lit.size(), lamps.size()]
	else:
		quest.text = "أُضيء مصباح (%d/%d): ابحث عن بقية المصابيح في الشوارع والمدينة العليا" % [lamps_lit.size(), lamps.size()]
	save_game()

var travel_layer: CanvasLayer

func travel_to(pos: Vector3, name: String) -> void:
	if travel_layer != null and is_instance_valid(travel_layer):
		return
	travel_layer = CanvasLayer.new()
	travel_layer.layer = 99
	travel_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(travel_layer)
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.color = Color(0.04, 0.03, 0.02, 0.0)
	travel_layer.add_child(cr)
	var lb := Label.new()
	lb.text = name
	lb.set_anchors_preset(Control.PRESET_CENTER)
	lb.custom_minimum_size = Vector2(800, 80)
	lb.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 400.0, get_viewport().get_visible_rect().size.y * 0.45)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_theme_font_override("font", Gov.font)
	lb.add_theme_font_size_override("font_size", 44)
	lb.add_theme_color_override("font_color", Color(0.96, 0.82, 0.5))
	lb.modulate.a = 0.0
	travel_layer.add_child(lb)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(cr, "color:a", 1.0, 0.35)
	tw.parallel().tween_property(lb, "modulate:a", 1.0, 0.35)
	tw.tween_callback(func():
		player.global_position = pos
		player.velocity = Vector3.ZERO
		sfx("gear", Vector3.INF, -6.0))
	tw.tween_interval(0.7)
	tw.tween_property(cr, "color:a", 0.0, 0.5)
	tw.parallel().tween_property(lb, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		travel_layer.queue_free()
		travel_layer = null)

func lib_shots() -> void:
	pl_done = true
	pl_gate.position.y = 8.0
	player.global_position = Vector3(262.0, 14.2, -388.0)
	player.rotation.y = -PI / 2.0
	for k in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/lb1.png"))
	player.global_position = Vector3(EL_C.x, 14.3, EL_C.y)
	el_go()
	for k in 420:
		await get_tree().process_frame
	player.rotation.y = 0.0
	player.cam.rotation.x = 0.25
	player.global_position += Vector3(0, 0, 4.0)
	for k in 20:
		await get_tree().process_frame
	print("LIBY ", player.global_position, " plat ", el_plat.position.y)
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/lb2.png"))

func pl_shots() -> void:
	mr_done = true
	mr_gate2.position.y = 8.0
	player.global_position = Vector3(146.0, 14.2, -390.0)
	player.rotation.y = -PI / 2.0
	for k in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/pl1.png"))
	for sz in [1, 2, 3, 4]:
		player.global_position = Vector3(PL_X[PL_SZ.find(sz)], 14.2, -390.0)
		for k in 25:
			await get_tree().process_frame
	player.global_position = Vector3(190.0, 14.2, -380.0)
	player.rotation.y = -PI / 2.0
	for k in 120:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/pl2.png"))

func fl_shots() -> void:
	player.global_position = Vector3(48.0, 14.2, -312.0)
	player.rotation.y = -PI / 2.0
	for k in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/fl1.png"))
	fl_toggle(0)
	fl_toggle(1)
	fl_toggle(2)
	player.global_position = Vector3(112.0, 14.2, -312.0)
	for k in 200:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/fl2.png"))

func run_shots() -> void:
	Gov.jump_hour(15.5)
	Gov.lock_end = 0.0
	if OS.get_cmdline_user_args().has("--uishots"):
		await get_tree().create_timer(1.0).timeout
		if rpg == null:
			make_rpg()
		await get_tree().create_timer(12.0).timeout
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--onlyfl"):
		await life_shots()
		get_tree().quit()
		return
	var spots := [
		[Vector3(0, 0.2, 10), 0.0, -0.05, ""],
		[Vector3(0, 0.2, -37), 0.0, -0.05, ""],
		[Vector3(0.5, 0.2, -44.5), -0.5, -0.15, ""],
	]
	var i := 0
	for s in spots:
		player.global_position = s[0]
		player.rotation.y = s[1]
		(player.get_node("Cam") as Camera3D).rotation.x = s[2]
		if s[3] == "ms":
			near_ms = false
		for k in 18:
			await get_tree().process_frame
		if s[3] == "ms":
			for k in 40:
				await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots"))
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/s%d.png" % i))
		i += 1
	player.global_position = Vector3(-3.5, 0.2, -45.0)
	player.rotation.y = -0.7
	use_lever()
	for k in 200:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/p1.png"))
	player.global_position = Vector3(0, 0.2, -60)
	player.rotation.y = 0.0
	for k in 160:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/p2.png"))
	Gov.jump_hour(15.5)
	Gov.lock_end = 0.0
	player.global_position = Vector3(-5, 0.2, -90)
	player.rotation.y = 0.5
	for k in 100:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/w1.png"))
	for k in 11:
		tune_radio()
	player.global_position = Vector3(0, 0.2, -98)
	player.rotation.y = 0.0
	for k in 220:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/w2.png"))
	player.global_position = Vector3(0, 0.2, -110)
	player.rotation.y = 0.0
	for k in 120:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/a1.png"))
	for k in 6:
		astro_press()
	player.global_position = Vector3(5, 0.2, -118)
	player.rotation.y = 0.9
	for k in 120:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/a2.png"))
	if end_layer != null:
		end_layer.queue_free()
		end_layer = null
	ms_seen[0] = true
	ms_seen[1] = true
	open_book(1)
	for k in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/bk.png"))
	book_layer.call("close")
	open_book(4)
	for k in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/bk2.png"))
	book_layer.call("close")
	player.global_position = Vector3(0, 0.2, -143)
	player.rotation.y = 0.0
	for k in 120:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/st1.png"))
	for q in 4:
		street_set(q)
	player.global_position = Vector3(-11, 0.2, -176)
	player.rotation.y = -1.2
	for k in 160:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/st2.png"))
	player.global_position = Vector3(0, 0.2, -150)
	player.rotation.y = 0.0
	for k in 80:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/st3.png"))
	player.global_position = Vector3(0, 14.2, -282)
	player.rotation.y = 0.0
	for k in 100:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/up1.png"))
	player.global_position = Vector3(0, 0.2, -243)
	player.rotation.y = 0.0
	for k in 60:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/up2.png"))
	player.global_position = Vector3(-14, 14.2, -300)
	player.rotation.y = 1.4
	for k in 60:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/up3.png"))
	toggle_door(0)
	player.global_position = Vector3(-15, 14.2, -284)
	player.rotation.y = 1.5708
	for k in 80:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/hs1.png"))
	player.global_position = Vector3(-23.5, 14.2, -284)
	for k in 60:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/hs2.png"))
	player.global_position = Vector3(-24, 17.9, -285)
	player.rotation.y = 1.5708
	for k in 60:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/hs3.png"))
	player.global_position = Vector3(0, 14.2, -330)
	player.rotation.y = 0.0
	for k in 70:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/ms1.png"))
	player.global_position = Vector3(-14, 0.2, -170)
	player.rotation.y = 1.5708
	for k in 70:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/st4.png"))
	player.global_position = Vector3(-30, 14.2, -312)
	player.rotation.y = 1.5708
	for k in 60:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/fs1.png"))
	h3_toggle(2)
	for k in 260:
		await get_tree().process_frame
	player.global_position = Vector3(-62, 14.2, -312)
	for k in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/fs2.png"))
	show_chapter_end()
	for k in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/e1.png"))
	end_layer.queue_free()
	end_layer = null
	player.global_position = SEAL_AT[0] + Vector3(2.5, -1.0, 0.0)
	player.rotation.y = -PI / 2.0
	for k in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/sl1.png"))
	player.global_position = RUN_A
	for k in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/sl2.png"))
	await fl_shots()
	Gov.jump_to("dhuhr", 2.0)
	for k in 150:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/lock_prayer.png"))
	Gov.lock_end = 0.0
	Gov.jump_hour(23.5)
	for k in 150:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/lock_night.png"))
	Gov.jump_hour(14.0)
	Gov.played[Gov.local().key] = Gov.DAILY_LIMIT_MIN * 60.0 + 5.0
	for k in 150:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/lock_limit.png"))
	print("GOV today:", Gov.today_times().t, " used=", Gov.used_min(), " locked=", Gov.lock_type)
	print("SHOTS_DONE")
	get_tree().quit()

func lamp_ready() -> bool:
	return lamps.size() > 0 and lamp != null

func make_rpg() -> void:
	rpg = load("res://rpg.gd").new()
	rpg.m = self
	add_child(rpg)
