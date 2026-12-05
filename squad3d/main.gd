extends Node3D
# فرقة التفكيك 3D — مركبات مسلحة فقط (لا بشر ولا روبوتات)

var HALF := 250.0
var mapmode := false
var flat := false
var hg := PackedFloat32Array()
var hg_nx := 0
var hg_nz := 0
var hg_x0 := 0.0
var hg_z0 := 0.0
var hg_st := 4.0
var sp := Vector3.ZERO
const CELL := 5.0
const KILLS_GOAL := 15

var font: Font
var cam: Camera3D
var hud: Control
var noise := FastNoiseLite.new()
var vs: Array = []
var pl: Dictionary = {}
var obst: Array = []
var shots: Array = []
var aim_yaw := 0.0
var aim_pit := 0.1
var fp := false
var tt := 0.0
var msg := ""
var msg_t := 0.0
var kills := 0
var flash := 0.0
var kick := 0.0
var msl := 4
var msl_cd := 0.0
var conv: Array = []
var conv_dest := Vector2.ZERO
var conv_beacon: Node3D
var cr := 150
var army := {"car": 1, "heavy": 1, "heli": 1}
var upg := {"dmg": 0, "hp": 0}
var vill: Array = []
var dnums: Array = []
var hitm := 0.0
var shake := 0.0
var wave_t := 20.0
var op := 0
var menu_open := false
var menu_from_main := true
var ui: Control
var sun: DirectionalLight3D
var S := {"vol": 0.8, "sens": 1.0, "shadows": true, "shake": true, "vib": true, "map": 0}
var lvl := 0
var op_t := 0.0
var got := 0
var next_t := 0.0
var lost := false
var wave_len := 25.0
var crates: Array = []
var fort: Array = []
var fort_c := Vector2.ZERO
const OPS := [
	{"t": "crates", "g": 5},
	{"t": "kill", "g": 8},
	{"t": "fort", "g": 4},
]
const MAPIDS := [3, 6, 9]
const STORYKEY := ["3", "6", "2"]
var camp := {}
var cur_mid := 3
var rare_got := 0
var test := false
var snd := {}
var eng: AudioStreamPlayer
var joy := Vector2.ZERO
var joy_id := -1
var joy_c := Vector2.ZERO
var aim_id := -1
var aim_last := Vector2.ZERO
var btn_ids := {}
var key_f := false
var key_m := false
var mouse_aim := false
var snd_cd := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	font = load("res://font.ttf")
	rng.seed = 7
	noise.seed = 11
	noise.frequency = 0.011
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	test = "--test" in OS.get_cmdline_user_args()
	if not test:
		_load_settings()
	_load_cfg()
	var cj := FileAccess.get_file_as_string("res://campaign.json")
	camp = JSON.parse_string(cj) if cj != "" else {}
	_env()
	apply_settings()
	mapmode = not ("--flat" in OS.get_cmdline_user_args())
	if mapmode:
		var ids := MAPIDS
		var mid: int = ids[(op / 3) % 3]
		var ua := OS.get_cmdline_user_args()
		for i in ua.size() - 1:
			if ua[i] == "--map":
				mid = int(ua[i + 1])
		if mid == 9:
			_gen_city()
		else:
			_load_map("res://maps/map%d.glb" % mid)
		_dress(mid == 9)
		cur_mid = mid
	else:
		_terrain()
		_props()
	_sounds()
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.25
	cam.far = 700.0
	add_child(cam)
	cam.make_current()
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = preload("res://hud.gd").new()
	hud.g = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hud)
	# المركبات الصديقة
	_spawn("tank", sp, 0, 0.0, false)
	var ai := 0
	for k in ["car", "heavy", "heli"]:
		for j in int(army[k]):
			var an := ai * 0.9 + 0.5
			_spawn(k, sp + Vector3(cos(an) * (14.0 + ai * 1.5), 0, sin(an) * (14.0 + ai * 1.5) + 6.0), 0, an, true)
			ai += 1
	pl = vs[0]
	_start_op()
	if "--nohud" in OS.get_cmdline_user_args():
		hud.visible = false
	if not test or "--ui" in OS.get_cmdline_user_args():
		var ul := CanvasLayer.new()
		ul.layer = 10
		add_child(ul)
		ui = preload("res://ui.gd").new()
		ui.g = self
		ul.add_child(ui)
	eng = AudioStreamPlayer.new()
	eng.stream = snd["engine"]
	eng.volume_db = -10.0
	add_child(eng)
	eng.play()

# ---------------------------------------------------------------- بيئة
func _env() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.17, 0.36, 0.78)
	sm.sky_horizon_color = Color(0.72, 0.8, 0.9)
	sm.ground_horizon_color = Color(0.8, 0.72, 0.58)
	sm.ground_bottom_color = Color(0.55, 0.48, 0.38)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.66, 0.64, 0.6)
	e.ambient_light_energy = 0.72
	e.tonemap_exposure = 0.82
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.68, 0.66, 0.6)
	e.fog_density = 0.0011
	e.fog_sky_affect = 0.12
	e.fog_light_color = Color(0.78, 0.74, 0.66)
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.08
	e.glow_hdr_threshold = 1.1
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.05
	sm.sky_curve = 0.18
	sm.sun_angle_max = 28.0
	sm.sun_curve = 0.12
	var tod := (op / 3) % 3
	var srot := Vector3(-0.62, 0.7, 0.0)
	var scol := Color(1.0, 0.96, 0.9)
	var sen := 1.0
	if tod == 1:
		srot = Vector3(-0.3, 0.9, 0.0)
		scol = Color(1.0, 0.72, 0.46)
		sen = 1.15
		sm.sky_top_color = Color(0.22, 0.32, 0.62)
		sm.sky_horizon_color = Color(0.96, 0.7, 0.48)
		e.fog_light_color = Color(0.92, 0.66, 0.46)
		e.fog_density = 0.0016
		e.ambient_light_color = Color(0.62, 0.5, 0.45)
	elif tod == 2:
		srot = Vector3(-0.95, 0.5, 0.0)
		scol = Color(0.86, 0.89, 0.94)
		sen = 0.8
		sm.sky_top_color = Color(0.42, 0.5, 0.62)
		sm.sky_horizon_color = Color(0.72, 0.76, 0.8)
		e.fog_light_color = Color(0.62, 0.66, 0.7)
		e.fog_density = 0.0022
		e.ambient_light_color = Color(0.62, 0.64, 0.68)
	var hd = load("res://sky/%s.hdr" % ["noon", "dusk", "over"][tod])
	if hd != null:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = hd
		pm.energy_multiplier = [1.7, 1.0, 1.0][tod]
		sky.sky_material = pm
	we.environment = e
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = srot
	sun.light_energy = sen
	sun.light_color = scol
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 130.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

var pb_cache := {}

func _aabb_of(n: Node, xf := Transform3D.IDENTITY, acc: Array = []) -> AABB:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var a: AABB = t * (n as MeshInstance3D).get_aabb()
		if acc.is_empty():
			acc.append(a)
		else:
			acc[0] = (acc[0] as AABB).merge(a)
	for c in n.get_children():
		_aabb_of(c, t, acc)
	return acc[0] if not acc.is_empty() else AABB()

func _pb(nm: String) -> Array:
	if pb_cache.has(nm):
		return pb_cache[nm]
	var pp := "res://props/%s.glb" % nm
	if not ResourceLoader.exists(pp):
		pp = "res://props/%s.gltf" % nm
	var ps: PackedScene = load(pp)
	var n: Node3D = ps.instantiate()
	var bb := _aabb_of(n)
	n.queue_free()
	var r := [ps, bb]
	pb_cache[nm] = r
	return r

func _put(nm: String, x: float, z: float, yaw: float, target: float, solid: bool, mat: Material = null, vis := 170.0) -> void:
	var e := _pb(nm)
	var bb: AABB = e[1]
	var n: Node3D = (e[0] as PackedScene).instantiate()
	var sc := target / maxf(0.1, maxf(bb.size.y, maxf(bb.size.x, bb.size.z)))
	n.scale = Vector3.ONE * sc
	n.rotation.y = yaw
	n.position = Vector3(x, hgt(x, z) - bb.position.y * sc, z)
	var pal := [Color(0.62, 0.55, 0.42), Color(0.35, 0.4, 0.3), Color(0.45, 0.45, 0.43), Color(0.55, 0.3, 0.2), Color(0.25, 0.27, 0.3), Color(0.7, 0.65, 0.5)]
	var wt: Color = pal[randi() % pal.size()]
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.visibility_range_end = vis
		m.visibility_range_end_margin = 20.0
		if mat != null:
			m.material_override = mat
		else:
			for si in m.mesh.get_surface_count():
				var sm := m.mesh.surface_get_material(si) as StandardMaterial3D
				if sm == null or sm.albedo_texture != null:
					continue
				var c := sm.albedo_color
				if c.g > c.r + 0.12 and c.b > c.r + 0.12:
					var nm2 := sm.duplicate() as StandardMaterial3D
					nm2.albedo_color = Color(0.2, 0.36, 0.15)
					nm2.roughness = 1.0
					m.set_surface_override_material(si, nm2)
				elif minf(c.r, minf(c.g, c.b)) > 0.8:
					var nm3 := sm.duplicate() as StandardMaterial3D
					nm3.albedo_color = wt
					nm3.roughness = 0.8
					m.set_surface_override_material(si, nm3)
	add_child(n)
	if solid:
		var fw := bb.size.x * sc
		var fd := bb.size.z * sc
		if int(round(yaw / (PI / 2.0))) % 2 != 0:
			var t := fw
			fw = fd
			fd = t
		_obst_rect(x + bb.get_center().x * sc, z + bb.get_center().z * sc, maxf(fw, 0.8), maxf(fd, 0.8), bb.size.y * sc)

func _free_spot(rg: RandomNumberGenerator, rad: float, avoid_road := false) -> Vector2:
	for i in 40:
		var x := rg.randf_range(-HALF + 8.0, HALF - 8.0)
		var z := rg.randf_range(-HALF + 8.0, HALF - 8.0)
		if Vector2(x - sp.x, z - sp.z).length() < 26.0:
			continue
		if absf(hgt(x + 3, z) - hgt(x - 3, z)) + absf(hgt(x, z + 3) - hgt(x, z - 3)) > 2.2:
			continue
		var ok := true
		for ob in obst:
			if Vector2(x - ob[0], z - ob[1]).length() < ob[2] + rad + 1.5:
				ok = false
				break
		if ok:
			return Vector2(x, z)
	return Vector2(1e5, 1e5)

func _village(rg: RandomNumberGenerator) -> void:
	var c := _free_spot(rg, 26.0)
	if c.x > 1e4:
		return
	vill.append(c)
	var n := rg.randi_range(5, 8)
	for i in n:
		var a := TAU * i / float(n) + rg.randf_range(-0.2, 0.2)
		var rr := rg.randf_range(11.0, 24.0)
		var bx := c.x + cos(a) * rr
		var bz := c.y + sin(a) * rr
		var w := rg.randf_range(7.0, 12.0)
		var d := rg.randf_range(7.0, 12.0)
		var g0 := minf(minf(hgt(bx - w / 2, bz - d / 2), hgt(bx + w / 2, bz + d / 2)), minf(hgt(bx - w / 2, bz + d / 2), hgt(bx + w / 2, bz - d / 2)))
		_wbuild(bx, bz, w, d, rg.randi_range(1, 3), rg, g0 - 0.6)
		_obst_rect(bx, bz, w, d, 6.0)
	for i in 5:
		var a2 := rg.randf() * TAU
		var rr2 := rg.randf_range(4.0, 10.0)
		_put(["survival-barrel", "survival-box-large", "retro-urban-pallet", "car-truck", "car-van"][rg.randi() % 5], c.x + cos(a2) * rr2, c.y + sin(a2) * rr2, rg.randf() * TAU, 3.0, true)

func _street(rg: RandomNumberGenerator, c: Vector2, n: int) -> void:
	# صفّان من المباني متلاصقة بمسافة متوازنة (4-6 م) على جانبي شارع عرضه 9 م
	var along_x := rg.randf() < 0.5
	var gap := rg.randf_range(4.0, 6.0)
	for side in [-1.0, 1.0]:
		var pos := -float(n) * 5.0
		for i in n:
			var w := rg.randf_range(7.0, 11.0)
			var d := rg.randf_range(7.0, 10.0)
			var off: float = float(side) * (4.5 + d / 2.0)
			var bx: float = c.x + (pos + w / 2.0 if along_x else off)
			var bz: float = c.y + (off if along_x else pos + w / 2.0)
			pos += w + gap
			if absf(bx) > HALF - 6.0 or absf(bz) > HALF - 6.0 or Vector2(bx - sp.x, bz - sp.z).length() < 24.0:
				continue
			var ww := w if along_x else d
			var dd := d if along_x else w
			var g0 := minf(minf(hgt(bx - ww / 2, bz - dd / 2), hgt(bx + ww / 2, bz + dd / 2)), minf(hgt(bx - ww / 2, bz + dd / 2), hgt(bx + ww / 2, bz - dd / 2)))
			var g1 := maxf(maxf(hgt(bx - ww / 2, bz - dd / 2), hgt(bx + ww / 2, bz + dd / 2)), maxf(hgt(bx - ww / 2, bz + dd / 2), hgt(bx + ww / 2, bz - dd / 2)))
			if g1 - g0 > 2.0:
				continue
			var bad := false
			for ob in obst:
				if Vector2(bx - ob[0], bz - ob[1]).length() < ob[2] + minf(ww, dd) * 0.5 + 1.0:
					bad = true
					break
			if bad:
				continue
			_wbuild(bx, bz, ww, dd, rg.randi_range(1, 3), rg, g0 - 0.6)
			_obst_rect(bx, bz, ww, dd, 6.0)

func _fill_gaps(rg: RandomNumberGenerator) -> void:
	# يقصّ المساحات الفارغة الطويلة: كل خلية 44 م بلا أي عائق فيها تُملأ بشارع مبانٍ
	var step := 44.0
	var x := -HALF + 22.0
	while x < HALF - 18.0:
		var z := -HALF + 22.0
		while z < HALF - 18.0:
			var c := Vector2(x + rg.randf_range(-6, 6), z + rg.randf_range(-6, 6))
			var empty := Vector2(c.x - sp.x, c.y - sp.z).length() > 40.0
			if empty:
				for ob in obst:
					if Vector2(c.x - ob[0], c.y - ob[1]).length() < 30.0:
						empty = false
						break
			if empty:
				vill.append(c)
				_street(rg, c, rg.randi_range(2, 3))
			z += step
		x += step

func _dress(city: bool) -> void:
	var rg := RandomNumberGenerator.new()
	rg.randomize()
	var rocks := ["nature-rock-largea", "nature-rock-largec", "nature-rock-largee", "nature-rock-talla", "nature-rock-tallc", "nature-stone-largea", "nature-stone-largeb", "survival-rock-sand-a", "survival-rock-sand-b", "survival-rock-sand-c"]
	var smalls := ["nature-rock-smalla", "nature-rock-smalld", "nature-plant-bush", "nature-plant-bushlarge", "nature-cactus-short", "nature-cactus-tall"]
	var palms := ["nature-tree-palm", "nature-tree-palmtall", "nature-tree-palmshort", "nature-tree-palmbend"]
	var wrecks := ["car-sedan", "car-suv", "car-truck", "car-van", "car-delivery", "car-taxi", "car-tractor", "car-ambulance", "car-firetruck", "car-garbage-truck"]
	var junk := ["Barrel_01/Barrel_01", "Barrel_02/Barrel_02", "barrel_03/barrel_03", "concrete_road_barrier/concrete_road_barrier", "survival-barrel", "survival-box-large", "retro-urban-pallet", "retro-urban-detail-dumpster-closed", "city-roads-construction-barrier"]
	var burnt := HM(Color(0.2, 0.18, 0.16), 0.0)
	if not city:
		for vi in 3:
			_village(rg)
		_fill_gaps(rg)
		for i in 26:
			var pt := _free_spot(rg, 4.0)
			if pt.x < 1e4:
				var nm: String = rocks[rg.randi() % rocks.size()]
				_put(nm, pt.x, pt.y, rg.randf() * TAU, rg.randf_range(4.0, 9.0), true, BM("rock", Color(0.82, 0.74, 0.64), 0.16))
		for i in 22:
			var pt := _free_spot(rg, 1.5)
			if pt.x < 1e4:
				_put(smalls[rg.randi() % smalls.size()], pt.x, pt.y, rg.randf() * TAU, rg.randf_range(1.8, 4.0), false)
		for i in 7:
			var pt := _free_spot(rg, 3.0)
			if pt.x < 1e4:
				_put(palms[rg.randi() % palms.size()], pt.x, pt.y, rg.randf() * TAU, rg.randf_range(6.0, 10.0), true)
		for i in 7:
			var pt := _free_spot(rg, 3.5)
			if pt.x < 1e4:
				var nm2: String = wrecks[rg.randi() % wrecks.size()]
				_put(nm2, pt.x, pt.y, rg.randf() * TAU, rg.randf_range(4.5, 7.0), true, burnt if rg.randf() < 0.5 else null)
		for i in 5:
			var pt := _free_spot(rg, 6.0)
			if pt.x < 1e4:
				_put("survival-tent", pt.x, pt.y, rg.randf() * TAU, 5.0, true)
				for k in 4:
					var a := rg.randf() * TAU
					var d := rg.randf_range(4.0, 7.0)
					_put(junk[rg.randi() % junk.size()], pt.x + cos(a) * d, pt.y + sin(a) * d, rg.randf() * TAU, rg.randf_range(1.2, 2.0), true)
				_put("survival-fence-fortified", pt.x + 8.0, pt.y, PI / 2.0, 6.0, true)
				_put("retro-urban-detail-barrier-strong-type-a", pt.x - 8.0, pt.y, PI / 2.0, 4.5, true)
	else:
		for k in range(-96, 97, 48):
			for t in range(-100, 101, 25):
				for ax in 2:
					var px := float(k) if ax == 0 else float(t)
					var pz := float(t) if ax == 0 else float(k)
					var side := 6.5 if rg.randf() < 0.5 else -6.5
					var ox := side if ax == 0 else 0.0
					var oz := 0.0 if ax == 0 else side
					if rg.randf() < 0.35:
						_put("city-roads-light-square", px + ox, pz + oz, 0.0, 8.0, false)
					elif rg.randf() < 0.3:
						_put(palms[rg.randi() % palms.size()], px + ox * 1.2, pz + oz * 1.2, rg.randf() * TAU, rg.randf_range(6.0, 9.0), false)
					if rg.randf() < 0.28 and not (absf(px) < 12.0 and absf(pz) < 12.0):
						var nm3: String = wrecks[rg.randi() % wrecks.size()]
						_put(nm3, px + ox * 0.35 + rg.randf_range(-2, 2), pz + oz * 0.35 + rg.randf_range(-2, 2), (0.0 if ax == 1 else PI / 2.0) + rg.randf_range(-0.4, 0.4), rg.randf_range(4.5, 6.5), true, burnt if rg.randf() < 0.4 else null)
		for i in 18:
			var pt := _free_spot(rg, 2.0)
			if pt.x < 1e4:
				_put(junk[rg.randi() % junk.size()], pt.x, pt.y, rg.randf() * TAU, rg.randf_range(1.3, 2.6), true)
		for i in 12:
			var pt := _free_spot(rg, 2.0)
			if pt.x < 1e4:
				_put("retro-urban-detail-barrier-strong-type-b", pt.x, pt.y, rg.randf() * TAU, 4.2, true)

func _obst_rect(cx: float, cz: float, w: float, d: float, h: float) -> void:
	var m := minf(w, d)
	var r := m * 0.52
	var n := int(ceil(maxf(w, d) / maxf(1.0, m * 0.9)))
	for i in n:
		var t := 0.0 if n == 1 else (float(i) / float(n - 1) - 0.5)
		if w >= d:
			obst.append([cx + t * (w - m), cz, r, h])
		else:
			obst.append([cx, cz + t * (d - m), r, h])

func _gen_city() -> void:
	flat = true
	HALF = 118.0
	var rng2 := RandomNumberGenerator.new()
	rng2.randomize()
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(520, 520)
	ground.mesh = pm
	ground.material_override = _terrain_mat("Terrain_Main")
	ground.position.y = -0.02
	add_child(ground)
	var road_m: Material = BM("asphalt", Color(0.72, 0.7, 0.66), 0.16)
	for k in range(-96, 97, 48):
		for ax in 2:
			var bx := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(10, 0.06, 260) if ax == 0 else Vector3(260, 0.06, 10)
			bx.mesh = bm
			bx.material_override = road_m
			bx.position = Vector3(k, 0.0, 0.0) if ax == 0 else Vector3(0.0, 0.0, k)
			bx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bx)
	var lm := MultiMesh.new()
	lm.transform_format = MultiMesh.TRANSFORM_3D
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.2, 0.02, 3.0)
	lm.mesh = lbm
	var lxf: Array = []
	for k in range(-96, 97, 48):
		for ax in 2:
			var pz := -126.0
			while pz < 126.0:
				var near := false
				for k2 in range(-96, 97, 48):
					if absf(pz - k2) < 7.5:
						near = true
				if not near:
					var bs := Basis() if ax == 0 else Basis(Vector3.UP, PI * 0.5)
					var org := Vector3(k, 0.045, pz) if ax == 0 else Vector3(pz, 0.045, k)
					lxf.append(Transform3D(bs, org))
				pz += 7.0
	lm.instance_count = lxf.size()
	for i in lxf.size():
		lm.set_instance_transform(i, lxf[i])
	var lmi := MultiMeshInstance3D.new()
	lmi.multimesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.85, 0.82, 0.7)
	lmat.roughness = 0.9
	lmi.material_override = lmat
	lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lmi)
	# أرصفة على جانبي الطرق
	var walk_m: Material = BM("concrete", Color(0.7, 0.67, 0.62), 0.3)
	for k in range(-96, 97, 48):
		for ax in 2:
			for sd in [-1.0, 1.0]:
				var wk := MeshInstance3D.new()
				var wb := BoxMesh.new()
				wb.size = Vector3(2.4, 0.22, 260) if ax == 0 else Vector3(260, 0.22, 2.4)
				wk.mesh = wb
				wk.material_override = walk_m
				wk.position = Vector3(k + sd * 6.2, 0.11, 0.0) if ax == 0 else Vector3(0.0, 0.11, k + sd * 6.2)
				wk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(wk)
	for bx_i in range(-96, 96, 48):
		for bz_i in range(-96, 96, 48):
			var ccx := bx_i + 24.0
			var ccz := bz_i + 24.0
			if bx_i == -48 and bz_i == -48:
				continue
			if rng2.randf() < 0.5:
				_wbuild(ccx + rng2.randf_range(-2, 2), ccz + rng2.randf_range(-2, 2), rng2.randf_range(24, 31), rng2.randf_range(24, 31), rng2.randi_range(2, 7), rng2)
			else:
				for q in 2:
					_wbuild(ccx + rng2.randf_range(-2, 2), ccz + (q * 2 - 1) * 10.5, rng2.randf_range(26, 32), rng2.randf_range(12, 15), rng2.randi_range(2, 5), rng2)
	sp = Vector3(0, 0, 0)

func _load_map(path: String) -> void:
	var root: Node3D = load(path).instantiate()
	add_child(root)
	var kids: Array = root.get_children()
	var tm: MeshInstance3D = null
	for c in kids:
		if String(c.name).ends_with("Terrain_Main"):
			tm = c
	hg_st = 4.0
	if tm != null:
		var vv: PackedVector3Array = tm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var mn := Vector3(1e9, 1e9, 1e9)
		var mx := Vector3(-1e9, -1e9, -1e9)
		for v in vv:
			mn = mn.min(v)
			mx = mx.max(v)
		hg_x0 = mn.x
		hg_z0 = mn.z
		hg_nx = int(round((mx.x - mn.x) / hg_st)) + 1
		hg_nz = int(round((mx.z - mn.z) / hg_st)) + 1
		hg.resize(hg_nx * hg_nz)
		hg.fill(0.0)
		for v in vv:
			var ix := int(round((v.x - mn.x) / hg_st))
			var iz := int(round((v.z - mn.z) / hg_st))
			hg[iz * hg_nx + ix] = v.y
		HALF = minf(mx.x, mx.z) - 8.0
		flat = false
	else:
		flat = true
		HALF = 118.0
	for c in kids:
		var mi := c as MeshInstance3D
		if mi == null:
			continue
		var nm := String(c.name)
		if nm.ends_with("Terrain_Main") and not flat:
			mi.material_override = _terrain_mat(nm)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif nm in ["Riverbed_Sand", "Dirt_Roads_Main", "Highland_Path"]:
			mi.material_override = _terrain_mat(nm)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bb: AABB = mi.mesh.get_aabb()
		if bb.size.x > 40.0 or bb.size.z > 40.0 or bb.end.y < 0.6 or bb.size.y < 0.3:
			continue
		if nm.begins_with("Terrain") or nm.begins_with("Desert_") or nm.begins_with("Dune") or nm.begins_with("Floodlight") or nm.begins_with("Player_"):
			continue
		var o: Vector3 = mi.position
		var r := clampf(maxf(bb.size.x, bb.size.z) * 0.42, 0.8, 14.0)
		obst.append([o.x + bb.get_center().x, o.z + bb.get_center().z, r, bb.end.y])
	var best := -1e9
	for gx in range(-int(HALF) + 12, int(HALF) - 11, 10):
		for gz in range(-int(HALF) + 12, int(HALF) - 11, 10):
			var dmin := 1e9
			for ob in obst:
				dmin = minf(dmin, Vector2(gx - ob[0], gz - ob[1]).length() - ob[2])
			var sl := absf(hgt(gx + 8, gz) - hgt(gx - 8, gz)) + absf(hgt(gx, gz + 8) - hgt(gx, gz - 8))
			var sc := minf(dmin, 25.0) - sl * 3.0
			if sc > best:
				best = sc
				sp = Vector3(gx, 0, gz)

var grain_tex: NoiseTexture2D

const WSH := """
shader_type spatial;
uniform sampler2D tc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform float sc = 0.2;
uniform vec3 size = vec3(20.0, 12.0, 20.0);
uniform float seed = 0.0;
uniform float cw = 4.0;
uniform float fh = 3.4;
uniform vec3 trim = vec3(0.86, 0.82, 0.72);
uniform vec3 shut = vec3(0.28, 0.4, 0.3);
varying vec3 lp;
varying vec3 ln_;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	lp = VERTEX;
	ln_ = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 b = pow(abs(n), vec3(6.0));
	b /= (b.x + b.y + b.z);
	vec3 c = texture(tc, wp.zy * sc).rgb * b.x + texture(tc, wp.xz * sc).rgb * b.y + texture(tc, wp.xy * sc).rgb * b.z;
	vec3 nx = texture(tn, wp.zy * sc).rgb * 2.0 - 1.0;
	vec3 ny = texture(tn, wp.xz * sc).rgb * 2.0 - 1.0;
	vec3 nz = texture(tn, wp.xy * sc).rgb * 2.0 - 1.0;
	vec3 pr = vec3(0.0, nx.y, nx.x) * b.x + vec3(ny.x, 0.0, ny.y) * b.y + vec3(nz.x, nz.y, 0.0) * b.z;
	vec3 w2 = normalize(n + pr * 0.7);
	float y = lp.y + size.y * 0.5;
	vec3 alb = c * tint;
	float rough = 0.9;
	float spec = 0.2;
	vec3 emis = vec3(0.0);
	if (abs(ln_.y) < 0.5) {
		bool xf = abs(ln_.x) > abs(ln_.z);
		float u = xf ? lp.z : lp.x;
		float span = xf ? size.z : size.x;
		float ncell = max(1.0, floor(span / cw));
		float cwid = span / ncell;
		float uu = (u + span * 0.5) / cwid;
		float vv = y / fh;
		vec2 id = vec2(floor(uu), floor(vv));
		vec2 f = vec2(fract(uu), fract(vv));
		float face = xf ? (ln_.x > 0.0 ? 1.0 : 2.0) : (ln_.z > 0.0 ? 3.0 : 4.0);
		float hh = h21(id + vec2(face * 7.0, face));
		bool ground = id.y < 0.5;
		bool roofline = y > size.y - 1.0;
		vec2 lo = ground ? vec2(0.12, 0.1) : vec2(0.25, 0.27);
		vec2 hi = ground ? vec2(0.88, 0.66) : vec2(0.75, 0.8);
		bool door = ground && face == 3.0 && id.x == floor(ncell * 0.5);
		float slab = smoothstep(0.0, 0.07, f.y) * 0.18 + 0.82;
		if (!ground) alb *= slab;
		if (y < size.y - 1.0 && !roofline) {
			bool inw = f.x > lo.x && f.x < hi.x && f.y > lo.y && f.y < hi.y;
			bool inner = f.x > lo.x + 0.04 && f.x < hi.x - 0.04 && f.y > lo.y + 0.05 && f.y < hi.y - 0.05;
			bool sill = f.x > lo.x - 0.04 && f.x < hi.x + 0.04 && f.y > lo.y - 0.06 && f.y <= lo.y;
			if (door) {
				bool dr = f.x > 0.22 && f.x < 0.78 && f.y < 0.78;
				if (dr) {
					alb = vec3(0.16, 0.1, 0.07) * (0.8 + 0.4 * step(0.5, fract(f.x * 5.0)));
					rough = 0.5;
				}
			} else if (inw) {
				if (!inner) {
					alb = trim * 0.95;
				} else {
					float t = (f.y - lo.y) / (hi.y - lo.y);
					vec3 gl = mix(vec3(0.05, 0.08, 0.11), vec3(0.38, 0.5, 0.6), smoothstep(0.0, 1.0, t) * 0.85);
					gl += vec3(0.1) * step(0.55, fract(f.x * 1.2 + f.y * 0.9));
					float mull = step(0.47, f.x) * step(f.x, 0.53);
					if (hh < 0.17) {
						gl = shut * (0.65 + 0.35 * step(0.5, fract(f.y * 16.0)));
						rough = 0.8;
					} else if (hh > 0.92) {
						gl *= 0.25;
						rough = 0.3;
					} else if (hh > 0.17 && hh < 0.26) {
						gl = vec3(0.95, 0.78, 0.45);
						emis = gl * 0.35;
					} else {
						rough = 0.08;
						spec = 0.9;
					}
					if (mull > 0.5) gl = trim * 0.9;
					alb = gl;
				}
			} else if (sill) {
				alb = trim;
			}
		}
		if (roofline) {
			alb = mix(alb, trim, 0.75);
			if (y < size.y - 0.9) alb *= 0.6;
		}
		alb *= mix(0.7, 1.0, smoothstep(0.0, 2.5, y));
		if (y < 0.6) alb *= 0.65;
		float streak = h21(vec2(floor(u * 3.0), 1.0));
		alb *= 1.0 - 0.1 * streak * smoothstep(size.y, 0.0, y) * step(0.6, streak);
		w2 = ((alb.r > 0.0) && rough > 0.85) ? w2 : n;
	} else if (ln_.y > 0.5) {
		float ed = min(size.x * 0.5 - abs(lp.x), size.z * 0.5 - abs(lp.z));
		alb = vec3(0.34, 0.32, 0.3) * (0.75 + 0.5 * h21(floor(wp.xz * 1.3)));
		if (ed < 0.45) alb = trim * 0.85;
		else if (ed < 0.75) alb *= 0.55;
		if (fract(wp.x * 0.25) < 0.02 || fract(wp.z * 0.25) < 0.02) alb *= 0.8;
		w2 = n;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(w2, 0.0)).xyz);
	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emis;
}
"""

func WM(set_name: String, tint: Color, w: float, h: float, d: float, sd: float, cw: float, trim: Color) -> ShaderMaterial:
	var sh: Shader = shader_cache.get("w", null)
	if sh == null:
		sh = Shader.new()
		sh.code = WSH
		shader_cache["w"] = sh
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tc", load("res://tex/%s_c.jpg" % set_name))
	m.set_shader_parameter("tn", load("res://tex/%s_n.jpg" % set_name))
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("size", Vector3(w, h, d))
	m.set_shader_parameter("seed", sd)
	m.set_shader_parameter("cw", cw)
	m.set_shader_parameter("sc", 0.5)
	m.set_shader_parameter("trim", Vector3(trim.r, trim.g, trim.b))
	return m

var shader_cache := {}

func _wbuild(cx: float, cz: float, w: float, d: float, fl: int, r: RandomNumberGenerator, gy := 0.0) -> void:
	var h := fl * 3.4 + 1.0
	var sets := ["sandblock", "redsand", "coral", "plaster"]
	var tints := [Color(0.9, 0.82, 0.66), Color(0.95, 0.88, 0.74), Color(0.82, 0.74, 0.62), Color(0.88, 0.78, 0.68), Color(0.75, 0.7, 0.62)]
	var trims := [Color(0.88, 0.84, 0.74), Color(0.8, 0.76, 0.68), Color(0.9, 0.88, 0.82)]
	var cwid := r.randf_range(3.2, 4.6)
	var m := WM(sets[r.randi() % sets.size()], tints[r.randi() % tints.size()], w, h, d, r.randf() * 100.0, cwid, trims[r.randi() % trims.size()])
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, d)
	mi.mesh = bm
	mi.material_override = m
	mi.position = Vector3(cx, gy + h * 0.5, cz)
	mi.visibility_range_end = 280.0
	add_child(mi)
	# أسطح: خزانات وتكييف وهوائيات
	var roofm := M(Color(0.55, 0.57, 0.58), 0.4, 0.7)
	var tank := M(Color(0.45, 0.35, 0.28), 0.3, 0.8)
	for q in r.randi_range(1, 3):
		var rx := cx + r.randf_range(-w * 0.32, w * 0.32)
		var rz := cz + r.randf_range(-d * 0.32, d * 0.32)
		var pick := r.randi() % 3
		var pm := MeshInstance3D.new()
		if pick == 0:
			var cy := CylinderMesh.new()
			cy.top_radius = 1.1
			cy.bottom_radius = 1.1
			cy.height = 2.2
			cy.radial_segments = 10
			pm.mesh = cy
			pm.material_override = tank
			pm.position = Vector3(rx, gy + h + 1.1, rz)
		elif pick == 1:
			var bx := BoxMesh.new()
			bx.size = Vector3(1.8, 1.0, 1.3)
			pm.mesh = bx
			pm.material_override = roofm
			pm.position = Vector3(rx, gy + h + 0.5, rz)
		else:
			var cy2 := CylinderMesh.new()
			cy2.top_radius = 0.05
			cy2.bottom_radius = 0.08
			cy2.height = 6.0
			cy2.radial_segments = 4
			pm.mesh = cy2
			pm.material_override = roofm
			pm.position = Vector3(rx, gy + h + 3.0, rz)
		pm.visibility_range_end = 150.0
		add_child(pm)
	# مظلة المدخل
	var ncell := maxf(1.0, floorf(w / cwid))
	var cwd := w / ncell
	var u0 := (floorf(ncell * 0.5) + 0.5) * cwd - w * 0.5
	var aw := MeshInstance3D.new()
	var ab := BoxMesh.new()
	ab.size = Vector3(cwd * 0.8, 0.12, 1.5)
	aw.mesh = ab
	var acols := [Color(0.65, 0.18, 0.15), Color(0.15, 0.3, 0.5), Color(0.2, 0.42, 0.25), Color(0.7, 0.55, 0.15)]
	aw.material_override = M(acols[r.randi() % acols.size()], 0.0, 0.9)
	aw.position = Vector3(cx + u0, gy + 2.9, cz + d * 0.5 + 0.7)
	aw.rotation.x = 0.22
	aw.visibility_range_end = 120.0
	add_child(aw)
	_obst_rect(cx, cz, w, d, h)

const BSH := """
shader_type spatial;
uniform sampler2D tc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform float sc = 0.18;
uniform float nstr = 0.8;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 b = pow(abs(n), vec3(6.0));
	b /= (b.x + b.y + b.z);
	vec3 c = texture(tc, wp.zy * sc).rgb * b.x + texture(tc, wp.xz * sc).rgb * b.y + texture(tc, wp.xy * sc).rgb * b.z;
	vec3 nx = texture(tn, wp.zy * sc).rgb * 2.0 - 1.0;
	vec3 ny = texture(tn, wp.xz * sc).rgb * 2.0 - 1.0;
	vec3 nz = texture(tn, wp.xy * sc).rgb * 2.0 - 1.0;
	vec3 pr = vec3(0.0, nx.y, nx.x) * b.x + vec3(ny.x, 0.0, ny.y) * b.y + vec3(nz.x, nz.y, 0.0) * b.z;
	vec3 w2 = normalize(n + pr * nstr);
	NORMAL = normalize((VIEW_MATRIX * vec4(w2, 0.0)).xyz);
	float grime = smoothstep(4.0, 0.0, wp.y) * 0.25;
	ALBEDO = c * tint * (1.0 - grime);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
"""

var bmat_cache := {}

func BM(set_name: String, tint: Color, sc := 0.18) -> ShaderMaterial:
	var key := "%s%s%s" % [set_name, tint.to_html(), sc]
	if bmat_cache.has(key):
		return bmat_cache[key]
	var sh := Shader.new()
	sh.code = BSH
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tc", load("res://tex/%s_c.jpg" % set_name))
	m.set_shader_parameter("tn", load("res://tex/%s_n.jpg" % set_name))
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("sc", sc)
	bmat_cache[key] = m
	return m

const HSH := """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.4, 0.4, 0.3, 1.0);
uniform float dusty = 1.0;
varying vec3 wp;
varying float ly;
varying vec3 ln;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ly = VERTEX.y;
	ln = NORMAL;
}
void fragment() {
	float g = texture(grain, wp.xz * 0.35 + wp.y * 0.2).r;
	float g2 = texture(grain, wp.xz * 2.1 + wp.y * 1.3).r;
	vec3 c = col.rgb * (0.78 + 0.44 * g) * (0.9 + 0.2 * g2);
	float dust = smoothstep(1.7, 0.1, ly) * dusty;
	c = mix(c, vec3(0.5, 0.41, 0.29) * (0.8 + 0.4 * g2), dust * 0.55);
	c *= 0.78 + 0.22 * smoothstep(-0.2, 0.9, ln.y + 0.4);
	ALBEDO = c;
	ROUGHNESS = 0.72 + 0.2 * g2;
	METALLIC = 0.08;
}
"""

func HM(c: Color, dusty := 1.0) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = HSH
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("grain", _grain())
	m.set_shader_parameter("col", c)
	m.set_shader_parameter("dusty", dusty)
	return m

func _grain() -> NoiseTexture2D:
	if grain_tex == null:
		grain_tex = NoiseTexture2D.new()
		var fn := FastNoiseLite.new()
		fn.frequency = 0.02
		fn.fractal_octaves = 5
		grain_tex.noise = fn
		grain_tex.width = 512
		grain_tex.height = 512
		grain_tex.seamless = true
	return grain_tex

const TSH := """
shader_type spatial;
uniform sampler2D sand : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float road = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	float g1 = texture(grain, wp.xz * 0.011).r;
	float g2 = texture(grain, wp.xz * 0.07).r;
	vec2 u1 = wp.xz * 0.22;
	vec2 u2 = wp.xz * 0.037 + vec2(0.37, 0.71);
	vec3 sd = mix(texture(sand, u1).rgb, texture(sand, u2).rgb, 0.5);
	vec3 sdn = mix(texture(sand_n, u1).rgb, texture(sand_n, u2).rgb, 0.5) * 2.0 - 1.0;
	sd *= (0.6 + 0.4 * g1) * vec3(0.72, 0.63, 0.5);
	vec3 b = pow(abs(n), vec3(5.0));
	b /= (b.x + b.y + b.z);
	float rs = 0.11;
	vec3 rx = texture(rock, wp.zy * rs).rgb;
	vec3 ry = texture(rock, wp.xz * rs).rgb;
	vec3 rz = texture(rock, wp.xy * rs).rgb;
	vec3 r = rx * b.x + ry * b.y + rz * b.z;
	vec3 nx = texture(rock_n, wp.zy * rs).rgb * 2.0 - 1.0;
	vec3 ny = texture(rock_n, wp.xz * rs).rgb * 2.0 - 1.0;
	vec3 nz = texture(rock_n, wp.xy * rs).rgb * 2.0 - 1.0;
	vec3 pr = vec3(0.0, nx.y, nx.x) * b.x + vec3(ny.x, 0.0, ny.y) * b.y + vec3(nz.x, nz.y, 0.0) * b.z;
	float slope = 1.0 - n.y;
	float m = smoothstep(0.17, 0.34, slope + (g1 - 0.5) * 0.14 + (g2 - 0.5) * 0.06);
	vec3 base = sd;
	vec3 ps = vec3(sdn.x, 0.0, sdn.y);
	if (road > 0.5) {
		base = texture(dirt, u1).rgb * 0.8;
		base = mix(base, sd * 0.55, 0.25);
	}
	vec3 c = mix(base, r * vec3(1.1, 0.92, 0.78), m);
	// تعتيم الشقوق: ارتفاع منخفض + ميل
	c *= 0.9 + 0.2 * g2;
	vec3 pert = mix(ps * 0.7, pr * 0.9, m);
	vec3 wn2 = normalize(n + pert);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn2, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.85, m);
	SPECULAR = 0.2;
}
"""

func _terrain_mat(nm: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = TSH
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("sand", load("res://maps/pbr_sand.jpg"))
	m.set_shader_parameter("sand_n", load("res://maps/pbr_sand_n.jpg"))
	m.set_shader_parameter("rock", load("res://maps/pbr_rock.jpg"))
	m.set_shader_parameter("rock_n", load("res://maps/pbr_rock_n.jpg"))
	m.set_shader_parameter("dirt", load("res://maps/pbr_dirt.jpg"))
	m.set_shader_parameter("grain", _grain())
	m.set_shader_parameter("road", 1.0 if nm == "Dirt_Roads_Main" or nm == "Highland_Path" else 0.0)
	return m

func hgt(x: float, z: float) -> float:
	if mapmode and flat:
		return 0.0
	if mapmode:
		var fx := clampf((x - hg_x0) / hg_st, 0.0, hg_nx - 1.001)
		var fz := clampf((z - hg_z0) / hg_st, 0.0, hg_nz - 1.001)
		var ix := int(fx)
		var iz := int(fz)
		var tx := fx - ix
		var tz := fz - iz
		var a := hg[iz * hg_nx + ix]
		var b := hg[iz * hg_nx + ix + 1]
		var c := hg[(iz + 1) * hg_nx + ix]
		var d := hg[(iz + 1) * hg_nx + ix + 1]
		return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)
	var d := Vector2(x, z).length()
	var k := smoothstep(25.0, 90.0, d)
	return noise.get_noise_2d(x, z) * 9.0 * k

func _terrain() -> void:
	var n := int(HALF * 2.0 / CELL) + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for j in n:
		for i in n:
			var x := -HALF + i * CELL
			var z := -HALF + j * CELL
			var h := hgt(x, z)
			verts.append(Vector3(x, h, z))
			var nx := hgt(x - 1.0, z) - hgt(x + 1.0, z)
			var nz := hgt(x, z - 1.0) - hgt(x, z + 1.0)
			norms.append(Vector3(nx, 2.0, nz).normalized())
			uvs.append(Vector2(x, z) / 30.0)
			var t := clampf(0.5 + h / 18.0, 0.0, 1.0)
			cols.append(Color(0.72 + 0.25 * t, 0.7 + 0.22 * t, 0.66 + 0.18 * t))
	var idx := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	var nt := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.frequency = 0.035
	fn.fractal_octaves = 4
	nt.noise = fn
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.5, 0.4, 0.27), Color(0.66, 0.55, 0.38)])
	nt.color_ramp = gr
	mat.albedo_texture = load("res://maps/pbr_sand.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load("res://maps/pbr_sand_n.jpg")
	mat.albedo_color = Color(0.82, 0.68, 0.5)
	mat.uv1_scale = Vector3(7, 7, 7)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func M(c: Color, m := 0.3, r := 0.65) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.metallic = m
	s.roughness = r
	return s

func _mm(mesh: Mesh, mat: Material, xf: Array, shadow := true) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = xf.size()
	for i in xf.size():
		m.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _props() -> void:
	var rocks: Array = []
	var trunks: Array = []
	var leaves: Array = []
	var walls: Array = []
	for i in 150:
		var p := Vector2(rng.randf_range(-HALF + 8, HALF - 8), rng.randf_range(-HALF + 8, HALF - 8))
		if p.length() < 30.0:
			continue
		var kind := rng.randi() % 10
		var y := hgt(p.x, p.y)
		if kind < 5:
			var s := rng.randf_range(1.4, 3.6)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.2, s * 0.8, s))
			rocks.append(Transform3D(b, Vector3(p.x, y + s * 0.25, p.y)))
			obst.append([p.x, p.y, s * 1.0, 3.0])
		elif kind < 8:
			var th := rng.randf_range(5.0, 8.0)
			var b2 := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, th, 1))
			trunks.append(Transform3D(b2, Vector3(p.x, y + th * 0.5, p.y)))
			for k in 5:
				var a := k * TAU / 5.0 + rng.randf()
				var lb := Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.7) * Basis().scaled(Vector3(3.2, 0.25, 0.9))
				leaves.append(Transform3D(lb, Vector3(p.x + cos(a) * 1.2, y + th + 0.2, p.y - sin(a) * 1.2)))
			obst.append([p.x, p.y, 0.7, 8.0])
		else:
			var w := rng.randf_range(6.0, 12.0)
			var ang := rng.randf() * TAU
			var wb := Basis(Vector3.UP, ang).scaled(Vector3(w, rng.randf_range(2.5, 4.5), 1.0))
			walls.append(Transform3D(wb, Vector3(p.x, y + 1.5, p.y)))
			var dir := Vector2(cos(ang), -sin(ang))
			var cnt := int(w / 2.0)
			for q in cnt:
				var o := dir * (-w * 0.5 + w * (q + 0.5) / cnt)
				obst.append([p.x + o.x, p.y + o.y, 1.6, 4.0])
	var rm := SphereMesh.new()
	rm.radial_segments = 8
	rm.rings = 5
	_mm(rm, M(Color(0.4, 0.36, 0.3), 0.0, 1.0), rocks)
	var tm := CylinderMesh.new()
	tm.top_radius = 0.28
	tm.bottom_radius = 0.42
	tm.height = 1.0
	tm.radial_segments = 6
	_mm(tm, M(Color(0.38, 0.28, 0.18), 0.0, 1.0), trunks, false)
	var lm := BoxMesh.new()
	_mm(lm, M(Color(0.22, 0.42, 0.2), 0.0, 0.9), leaves, false)
	_mm(BoxMesh.new(), M(Color(0.5, 0.45, 0.37), 0.0, 0.95), walls)

# ---------------------------------------------------------------- مركبات
func _mi(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	parent.add_child(m)
	return m

func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = sz
	return _mi(parent, b, pos, mat, rot)

func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO, rt := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if rt < 0.0 else rt
	c.height = h
	c.radial_segments = 14
	return _mi(parent, c, pos, mat, rot)

func _armored(root: Node3D, team: int) -> void:
	var inst: Node3D = (load("res://models/armored.glb") as PackedScene).instantiate()
	var wrap := Node3D.new()
	wrap.rotation.y = PI / 2.0
	wrap.scale = Vector3.ONE * 5.6
	root.add_child(wrap)
	wrap.add_child(inst)
	if team == 1:
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for si in m.mesh.get_surface_count():
				var sm := m.mesh.surface_get_material(si)
				if sm is StandardMaterial3D:
					var n2 := sm.duplicate() as StandardMaterial3D
					n2.albedo_color = Color(1.0, 0.62, 0.5)
					m.set_surface_override_material(si, n2)

func _build(type: String, team: int) -> Dictionary:
	var col := Color(0.26, 0.31, 0.27) if team == 0 else Color(0.42, 0.24, 0.2)
	if type == "car":
		col = Color(0.5, 0.43, 0.28) if team == 0 else Color(0.38, 0.27, 0.22)
	if type == "heavy":
		col = Color(0.2, 0.3, 0.22) if team == 0 else Color(0.3, 0.18, 0.16)
	var hull: Material = HM(col)
	var dark: Material = HM(col.darkened(0.4))
	var metal := M(Color(0.16, 0.17, 0.19), 0.85, 0.35)
	var rub := M(Color(0.09, 0.09, 0.1), 0.0, 0.95)
	var glass := M(Color(0.1, 0.16, 0.2), 0.9, 0.15)
	var root := Node3D.new()
	var tur := Node3D.new()
	var gun := Node3D.new()
	var muz := Marker3D.new()
	var d := {"n": root, "tur": tur, "gun": gun, "muz": muz, "team": team, "type": type}
	if type == "heli":
		var hm := M(Color(0.3, 0.33, 0.3) if team == 0 else Color(0.4, 0.26, 0.22), 0.15, 0.6)
		_box(root, Vector3(1.8, 1.5, 4.2), Vector3(0, 0, 0), hm)
		_box(root, Vector3(1.5, 0.9, 1.4), Vector3(0, 0.25, -2.1), glass, Vector3(0.4, 0, 0))
		_box(root, Vector3(0.5, 0.5, 4.8), Vector3(0, 0.3, 4.4), hm)
		_box(root, Vector3(0.12, 1.4, 0.8), Vector3(0, 1.0, 6.6), hm, Vector3(0.3, 0, 0))
		_box(root, Vector3(2.4, 0.12, 0.6), Vector3(0, 0.3, 6.5), dark)
		for sx in [-1, 1]:
			_box(root, Vector3(0.15, 0.15, 3.2), Vector3(sx * 0.9, -1.1, 0), metal)
			_box(root, Vector3(0.6, 0.5, 1.4), Vector3(sx * 1.3, -0.2, -0.3), dark)
			_cyl(root, 0.1, 1.3, Vector3(sx * 1.3, -0.2, -1.4), metal, Vector3(PI / 2, 0, 0))
		var ro := Node3D.new()
		ro.position = Vector3(0, 1.1, 0)
		root.add_child(ro)
		_cyl(ro, 0.15, 0.5, Vector3.ZERO, metal)
		_box(ro, Vector3(11.0, 0.05, 0.4), Vector3.ZERO, metal)
		_box(ro, Vector3(0.4, 0.05, 11.0), Vector3.ZERO, metal)
		d["rot"] = ro
		tur.position = Vector3(0, -0.8, -1.9)
		root.add_child(tur)
		_cyl(tur, 0.28, 0.3, Vector3.ZERO, dark)
		gun.position = Vector3(0, -0.2, 0)
		tur.add_child(gun)
		_cyl(gun, 0.07, 1.6, Vector3(0, 0, -0.8), metal, Vector3(PI / 2, 0, 0))
		muz.position = Vector3(0, 0, -1.7)
		d.merge({"hp": 200.0, "max": 200.0, "spd": 30.0, "turn": 1.5, "rl": 0.9, "dmg": 40.0, "bs": 170.0, "r": 3.0, "len": 6.0, "wid": 3.0, "acc": 14.0, "range": 150.0, "spread": 0.02, "name": "مروحية", "alt": 13.0})
	elif type == "car":
		_armored(root, team)
		tur.position = Vector3(0, 2.45, 0.2)
		root.add_child(tur)
		_cyl(tur, 0.7, 0.35, Vector3(0, 0, 0), hull)
		_box(tur, Vector3(1.0, 0.45, 1.3), Vector3(0, 0.3, 0.1), hull)
		gun.position = Vector3(0, 0.3, -0.7)
		tur.add_child(gun)
		_cyl(gun, 0.09, 2.6, Vector3(-0.2, 0, -1.3), metal, Vector3(PI / 2, 0, 0))
		_cyl(gun, 0.09, 2.6, Vector3(0.2, 0, -1.3), metal, Vector3(PI / 2, 0, 0))
		muz.position = Vector3(0, 0, -2.7)
		d.merge({"hp": 140.0, "max": 140.0, "spd": 20.0, "turn": 1.5, "rl": 0.12, "dmg": 9.0, "bs": 190.0, "r": 2.2, "len": 5.0, "wid": 2.4, "acc": 12.0, "range": 110.0, "spread": 0.03, "name": "مدرعة"})
	else:
		var sc := 1.0 if type == "tank" else 1.22
		var ps = load("res://models/t90.gltf")
		var qn := ""
		if team == 1 and ResourceLoader.exists("res://models/qtank4.fbx"):
			qn = "qtank4" if type == "heavy" else "qtank%d" % (1 + randi() % 3)
		if qn != "":
			_qtank(root, tur, gun, muz, qn)
		elif ps != null:
			_t90(root, tur, gun, muz, hull, dark, d)
		else:
			# بدن مائل الدروع
			_box(root, Vector3(2.6, 0.75, 5.2), Vector3(0, 1.0, 0.2), hull)
			_box(root, Vector3(2.6, 0.12, 2.4), Vector3(0, 1.0, -3.0), hull, Vector3(-0.5, 0, 0))
			_box(root, Vector3(2.5, 0.7, 1.6), Vector3(0, 1.0, -2.45), hull, Vector3(-0.36, 0, 0))
			_box(root, Vector3(2.6, 0.45, 1.1), Vector3(0, 1.1, 3.3), hull, Vector3(0.28, 0, 0))
			_box(root, Vector3(2.0, 0.12, 1.2), Vector3(0, 1.45, 3.1), metal)
			for sx in [-1, 1]:
				_box(root, Vector3(0.8, 0.95, 6.6), Vector3(sx * 1.78, 0.62, 0), rub)
				_box(root, Vector3(0.95, 0.1, 6.7), Vector3(sx * 1.78, 1.18, 0), dark)
				_box(root, Vector3(0.1, 0.5, 6.0), Vector3(sx * 2.24, 0.82, 0), dark)
				_cyl(root, 0.5, 0.9, Vector3(sx * 1.78, 0.52, 3.2), metal, Vector3(0, 0, PI / 2))
				_cyl(root, 0.42, 0.9, Vector3(sx * 1.78, 0.58, -3.2), metal, Vector3(0, 0, PI / 2))
				for i in 6:
					_cyl(root, 0.4, 0.92, Vector3(sx * 1.78, 0.46, -2.4 + i * 1.0), metal, Vector3(0, 0, PI / 2))
				_box(root, Vector3(0.25, 0.2, 0.6), Vector3(sx * 1.0, 1.5, 3.3), metal)
			# برج مضلّع
			tur.position = Vector3(0, 1.4, 0.2)
			root.add_child(tur)
			var tc := CylinderMesh.new()
			tc.top_radius = 1.05
			tc.bottom_radius = 1.4
			tc.height = 0.85
			tc.radial_segments = 8
			var tmi := _mi(tur, tc, Vector3(0, 0.4, 0.2), hull)
			tmi.scale = Vector3(1.0, 1.0, 1.25)
			_box(tur, Vector3(1.9, 0.6, 0.9), Vector3(0, 0.4, -1.55), dark, Vector3(0.12, 0, 0))
			_cyl(tur, 0.38, 0.22, Vector3(0.55, 0.95, 0.5), dark)
			_cyl(tur, 0.3, 0.14, Vector3(0.55, 1.1, 0.5), metal)
			_cyl(tur, 0.03, 2.2, Vector3(-0.85, 1.9, 1.4), metal)
			_box(tur, Vector3(0.7, 0.35, 0.5), Vector3(-0.7, 0.9, 1.1), dark)
			_box(tur, Vector3(0.3, 0.22, 0.4), Vector3(0.0, 0.98, -0.3), metal)
			for sx in [-1, 1]:
				for k in 3:
					_cyl(tur, 0.07, 0.3, Vector3(sx * 1.3, 0.55, -0.9 + k * 0.28), metal, Vector3(0, 0, PI / 2 * 0.9))
			gun.position = Vector3(0, 0.45, -1.9)
			tur.add_child(gun)
			_cyl(gun, 0.14, 4.9, Vector3(0, 0, -2.45), metal, Vector3(PI / 2, 0, 0))
			_cyl(gun, 0.2, 0.9, Vector3(0, 0, -1.2), dark, Vector3(PI / 2, 0, 0))
			_cyl(gun, 0.22, 0.7, Vector3(0, 0, -4.5), metal, Vector3(PI / 2, 0, 0))
			muz.position = Vector3(0, 0, -5.0)
			if type == "heavy":
				_cyl(gun, 0.14, 4.9, Vector3(0.6, 0, -2.45), metal, Vector3(PI / 2, 0, 0))
				gun.position = Vector3(-0.3, 0.45, -1.9)
		root.scale = Vector3(sc, sc, sc)
		d.merge({"hp": 320.0 if type == "tank" else 560.0, "max": 320.0 if type == "tank" else 560.0, "spd": 12.0 if type == "tank" else 9.0, "turn": 0.9, "rl": 1.5 if type == "tank" else 2.0, "dmg": 70.0 if type == "tank" else 110.0, "bs": 150.0, "r": 3.1 * sc, "len": 6.6 * sc, "wid": 3.4 * sc, "acc": 6.0, "range": 140.0, "spread": 0.012, "name": "دبابة" if type == "tank" else "دبابة ثقيلة"})
	muz.name = "muz"
	gun.add_child(muz)
	return d

func _qtank(root: Node3D, tur: Node3D, gun: Node3D, muz: Marker3D, nm: String) -> void:
	var inst: Node3D = (load("res://models/%s.fbx" % nm) as PackedScene).instantiate()
	var tt: Node3D = inst.get_node("Tank_Turret")
	var tg: Node3D = inst.get_node("Tank_Gun")
	var ap := inst.get_node_or_null("AnimationPlayer")
	if ap != null:
		ap.queue_free()
	var bb := _aabb_of(inst)
	var gb := _aabb_of(tg)
	var k := 8.0 / maxf(bb.size.x, bb.size.z)
	var cen := Vector3(bb.position.x + bb.size.x * 0.5, bb.position.y, bb.position.z + bb.size.z * 0.5)
	var piv := tt.position
	var rot := Basis(Vector3.UP, -PI / 2.0)
	var tip := Vector3(gb.position.x, gb.position.y + gb.size.y * 0.5, gb.position.z + gb.size.z * 0.5)
	inst.remove_child(tt)
	inst.remove_child(tg)
	var wrap_h := Node3D.new()
	wrap_h.transform = Transform3D(rot.scaled(Vector3.ONE * k), -(rot * (cen * k)))
	root.add_child(wrap_h)
	wrap_h.add_child(inst)
	tur.position = rot * ((piv - cen) * k)
	root.add_child(tur)
	var wrap_t := Node3D.new()
	wrap_t.transform = Transform3D(rot.scaled(Vector3.ONE * k), -(rot * (piv * k)))
	tur.add_child(wrap_t)
	wrap_t.add_child(tt)
	wrap_t.add_child(tg)
	gun.position = wrap_t.transform * tip
	tur.add_child(gun)
	muz.position = Vector3.ZERO

func _t90(root: Node3D, tur: Node3D, gun: Node3D, muz: Marker3D, hull: Material, dark: Material, d: Dictionary) -> void:
	var k := 0.72
	var inst: Node3D = (load("res://models/t90.gltf") as PackedScene).instantiate()
	var cen := Vector3(0.25, 0.0, -16.3)
	var piv := Vector3(0.25, 2.25, -17.2)
	var rot := Basis(Vector3.UP, PI)
	var xf := Transform3D(rot.scaled(Vector3.ONE * 46.0 * k), -(rot * (cen * k)))
	var wrap_h := Node3D.new()
	wrap_h.transform = xf
	root.add_child(wrap_h)
	tur.position = rot * ((piv - cen) * k)
	root.add_child(tur)
	var wrap_t := Node3D.new()
	wrap_t.transform = Transform3D(rot.scaled(Vector3.ONE * 46.0 * k), -(rot * (piv * k)))
	tur.add_child(wrap_t)
	for c in inst.get_children():
		var mi := c as MeshInstance3D
		if mi == null:
			continue
		inst.remove_child(c)
		c.owner = null
		if c.name == "DrawCall_1244" or c.name == "DrawCall_1301":
			wrap_t.add_child(c)
			mi.material_override = hull
		else:
			wrap_h.add_child(c)
			mi.material_override = hull if c.name == "DrawCall_1245" else dark
	inst.queue_free()
	gun.position = Vector3(0, 0.75, -1.5)
	tur.add_child(gun)
	muz.position = Vector3(0, 0, -(7.3 * k * 1.0))

func _spawn(type: String, pos: Vector3, team: int, yaw: float, ai: bool) -> Dictionary:
	var d := _build(type, team)
	d.merge({"yaw": yaw, "v": 0.0, "cd": 0.0, "mgcd": 0.0, "alive": true, "ai": ai, "pos": Vector2(pos.x, pos.z), "tyaw": 0.0, "pit": 0.0, "wp": Vector2.ZERO, "think": 0.0, "burn": 0.0})
	d["tur_yaw"] = yaw
	add_child(d.n)
	if not d.has("alt"):
		var pt := CPUParticles3D.new()
		pt.amount = 14
		pt.lifetime = 1.8
		pt.local_coords = false
		pt.emitting = false
		pt.position = Vector3(0, 0.3, float(d.len) * 0.48)
		var sm := SphereMesh.new()
		sm.radius = 0.55
		sm.height = 1.1
		sm.radial_segments = 6
		sm.rings = 3
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.68, 0.58, 0.42, 0.32)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = dm
		pt.mesh = sm
		pt.direction = Vector3(0, 1, 0.6)
		pt.spread = 50.0
		pt.initial_velocity_min = 0.8
		pt.initial_velocity_max = 2.2
		pt.gravity = Vector3(0, 0.4, 0)
		pt.scale_amount_min = 0.7
		pt.scale_amount_max = 1.6
		d.n.add_child(pt)
		d["dust"] = pt
	vs.append(d)
	_place(d, 0.0)
	return d

func _spawn_enemy() -> void:
	var alive := 0
	for v in vs:
		if v.team == 1 and v.alive:
			alive += 1
	if alive >= 12:
		return
	var a := rng.randf() * TAU
	var r := rng.randf_range(110.0, 220.0)
	var p := Vector3(cos(a) * r, 0, sin(a) * r)
	if not pl.is_empty():
		p = Vector3(pl.pos.x, 0, pl.pos.y) + Vector3(cos(a), 0, sin(a)) * rng.randf_range(120.0, 190.0)
		p.x = clampf(p.x, -HALF + 12, HALF - 12)
		p.z = clampf(p.z, -HALF + 12, HALF - 12)
	var t: String = ["tank", "car", "tank", "car", "heavy", "heli"][rng.randi() % 6]
	var d := _spawn(t, p, 1, rng.randf() * TAU, true)
	d.wp = Vector2(p.x, p.z)

func _place(d: Dictionary, dt: float) -> void:
	var p: Vector2 = d.pos
	var y: float = d.yaw
	var f := Vector2(-sin(y), -cos(y))
	var rt := Vector2(cos(y), -sin(y))
	var hl: float = d.len * 0.5
	var hw: float = d.wid * 0.5
	var hf := hgt(p.x + f.x * hl, p.y + f.y * hl)
	var hb := hgt(p.x - f.x * hl, p.y - f.y * hl)
	var hr := hgt(p.x + rt.x * hw, p.y + rt.y * hw)
	var hll := hgt(p.x - rt.x * hw, p.y - rt.y * hw)
	var pitch := atan2(hf - hb, d.len)
	var roll := atan2(hr - hll, d.wid)
	var sc: Vector3 = d.n.scale
	if d.has("alt"):
		var ah: float = hgt(p.x, p.y) + float(d.alt) + sin(tt * 1.7 + y) * 0.4
		d.n.basis = (Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, -clampf(d.v / d.spd, -1.0, 1.0) * 0.18))
		d.n.position = Vector3(p.x, ah, p.y)
		d.rot.rotation.y += 40.0 * (1.0 if d.alive else 0.1) * get_process_delta_time()
		d.tur.rotation.y = wrapf(d.tur_yaw - y, -PI, PI)
		d.gun.rotation.x = d.pit
		return
	d.n.basis = (Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)).scaled(sc)
	var ty := (hf + hb + hr + hll) * 0.25
	if d.has("sy"):
		var k := 1.0 - exp(-10.0 * maxf(dt, 0.016))
		d.sy = lerpf(d.sy, ty, k)
		d.sp = lerpf(d.sp, pitch, k)
		d.sr = lerpf(d.sr, roll, k)
	else:
		d["sy"] = ty
		d["sp"] = pitch
		d["sr"] = roll
	d.n.basis = (Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, d.sp) * Basis(Vector3.BACK, d.sr)).scaled(sc)
	d.n.position = Vector3(p.x, d.sy, p.y)
	d.tur.rotation.y = wrapf(d.tur_yaw - y, -PI, PI)
	d.gun.rotation.x = d.pit

func _say(t: String, s := 2.5) -> void:
	msg = t
	msg_t = s

# ---------------------------------------------------------------- أصوات
func _wav(parts: Array, dur: float, loop := false) -> AudioStreamWAV:
	var n := int(22050 * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for pt in parts:
		var s0 := int(float(pt[2]) * 22050.0)
		var s1 := mini(n, int(float(pt[3]) * 22050.0))
		var ln := maxi(1, s1 - s0)
		var ph := 0.0
		var ls := 0.0
		var lp: float = pt[6]
		for i in range(s0, s1):
			var u := float(i - s0) / ln
			ph += TAU * lerpf(float(pt[0]), float(pt[1]), u) / 22050.0
			var r := randf() * 2.0 - 1.0
			if lp > 0.0:
				ls += (r - ls) * lp
				r = ls * 2.5
			var env := pow(1.0 - u, 2.0) * minf(1.0, (i - s0) / 60.0)
			if loop:
				env = 1.0
			buf[i] += (sin(ph) * (1.0 - float(pt[4])) + r * float(pt[4])) * env * float(pt[5])
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		b.encode_s16(i * 2, int(clampf(buf[i] * 0.8, -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = b
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = n
	return w

func _nz(st: Dictionary, k: String, a: float) -> float:
	var cur: float = st.get(k, 0.0)
	cur += ((randf() * 2.0 - 1.0) - cur) * a
	st[k] = cur
	return cur

func _ph(st: Dictionary, k: String, f: float) -> float:
	var p: float = st.get(k, 0.0) + TAU * f / 22050.0
	st[k] = p
	return sin(p)

func _synth(dur: float, f: Callable, loop := false) -> AudioStreamWAV:
	var n := int(22050.0 * dur)
	var b := PackedByteArray()
	b.resize(n * 2)
	var st := {}
	for i in n:
		var t := float(i) / 22050.0
		var v: float = f.call(t, st)
		var rem := float(n - i) / 22050.0
		if rem < 0.02 and not loop:
			v *= rem / 0.02
		b.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = b
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func _sounds() -> void:
	snd["cannon"] = _synth(1.3, func(t: float, st: Dictionary) -> float:
		var crack := (randf() * 2.0 - 1.0) * exp(-t * 70.0) * 0.9
		var thump := _ph(st, "p", 30.0 + 75.0 * exp(-t * 9.0)) * exp(-t * 4.5) * 0.95
		var body := _nz(st, "a", 0.12) * exp(-t * 9.0) * 1.6
		var tail := _nz(st, "b", 0.03) * exp(-t * 2.6) * 0.9
		return (crack + thump + body + tail) * 0.8)
	snd["boom"] = _synth(2.2, func(t: float, st: Dictionary) -> float:
		var sub := _ph(st, "p", 18.0 + 50.0 * exp(-t * 2.5)) * exp(-t * 1.7)
		var rum := _nz(st, "a", 0.035) * exp(-t * 1.3) * 2.4
		var crack := (randf() * 2.0 - 1.0) * exp(-t * 45.0) * 0.8
		if randf() < 0.012 * exp(-t * 1.2) and t > 0.2:
			st["c"] = 1.0
		var cv: float = st.get("c", 0.0)
		st["c"] = cv * 0.93
		var cr := (randf() * 2.0 - 1.0) * cv * 0.45
		return (sub * 0.9 + rum + crack + cr) * 0.75)
	snd["mg"] = _synth(0.1, func(t: float, st: Dictionary) -> float:
		var n1 := (randf() * 2.0 - 1.0) * exp(-t * 60.0) * 0.8
		var n2 := _nz(st, "a", 0.3) * exp(-t * 30.0) * 1.2
		var th := _ph(st, "p", 140.0) * exp(-t * 45.0) * 0.6
		return (n1 + n2 + th) * 0.7)
	snd["hit"] = _synth(0.3, func(t: float, st: Dictionary) -> float:
		var a := _ph(st, "p", 1500.0) * exp(-t * 40.0)
		var b := _ph(st, "q", 2310.0) * exp(-t * 55.0) * 0.6
		var c := (randf() * 2.0 - 1.0) * exp(-t * 90.0)
		return (a + b + c) * 0.55)
	snd["pickup"] = _synth(0.5, func(t: float, st: Dictionary) -> float:
		var a := _ph(st, "p", 988.0) * exp(-t * 9.0) * 0.5
		var u := maxf(0.0, t - 0.08)
		var b := _ph(st, "q", 1319.0) * exp(-u * 9.0) * 0.5 if t > 0.08 else 0.0
		return a + b)
	snd["switch"] = _synth(0.4, func(t: float, st: Dictionary) -> float:
		var c1 := _nz(st, "a", 0.2) * exp(-t * 30.0) * 1.3 + _ph(st, "p", 90.0) * exp(-t * 18.0) * 0.8
		var u := maxf(0.0, t - 0.16)
		var c2 := (_nz(st, "b", 0.25) * exp(-u * 35.0) * 1.1 + _ph(st, "q", 120.0) * exp(-u * 20.0) * 0.7) if t > 0.16 else 0.0
		return (c1 + c2) * 0.6)
	snd["ui"] = _synth(0.07, func(t: float, st: Dictionary) -> float:
		return (_ph(st, "p", 700.0) * 0.5 + (randf() * 2.0 - 1.0) * 0.2) * exp(-t * 70.0) * 0.6)
	var ef := func(t: float, st: Dictionary) -> float:
		var base := sin(TAU * 38.0 * t) * 0.5 + sin(TAU * 76.0 * t + 0.4) * 0.3 + sin(TAU * 114.0 * t) * 0.15
		var am := 0.75 + 0.25 * sin(TAU * 12.0 * t)
		return (base * am + _nz(st, "a", 0.06) * 0.35) * 0.55
	snd["engine"] = _synth(1.0, ef, true)
	for k in ["mg", "cannon", "boom"]:
		var rs = load("res://snd/%s.ogg" % k)
		if rs != null:
			snd[k] = rs
	var es = load("res://snd/engine.ogg")
	if es != null:
		es.loop = true
		snd["engine"] = es

func ui_click() -> void:
	var a := AudioStreamPlayer.new()
	a.stream = snd["ui"]
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)

func _play(k: String, pos: Vector3, db := 0.0) -> void:
	var t := Time.get_ticks_msec()
	if snd_cd.get(k, 0) > t:
		return
	snd_cd[k] = t + (45 if k == "mg" else 20)
	var a := AudioStreamPlayer3D.new()
	a.stream = snd[k]
	a.unit_size = 30.0
	a.max_distance = 420.0
	a.volume_db = db
	a.pitch_scale = randf_range(0.92, 1.08)
	a.position = pos
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)

# ---------------------------------------------------------------- قتال
func _fire(v: Dictionary, mg: bool) -> void:
	var cd_key := "mgcd" if mg else "cd"
	if v[cd_key] > 0.0 or not v.alive:
		return
	var type: String = v.type
	var dmg: float = v.dmg
	var bs: float = v.bs
	var rl: float = v.rl
	var spread: float = v.spread
	if type == "car":
		pass
	elif mg:
		dmg = 8.0
		bs = 200.0
		rl = 0.11
		spread = 0.03
	if mg and type == "car":
		return
	v[cd_key] = rl
	var m: Node3D = v.muz
	var gt := m.global_transform
	var dir: Vector3 = -gt.basis.z
	dir = (dir + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	var big0 := not mg and type != "car"
	var b := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.13 if big0 else 0.035
	cm.bottom_radius = cm.top_radius
	cm.height = 2.6 if big0 else 3.2
	cm.radial_segments = 6
	b.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1, 0.75, 0.3) if big0 else Color(1, 0.95, 0.6)
	bm.emission_enabled = true
	bm.emission = Color(1, 0.5, 0.12) if big0 else Color(1, 0.85, 0.35)
	bm.emission_energy_multiplier = 4.0
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.material_override = bm
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.position = gt.origin
	add_child(b)
	b.look_at(gt.origin + dir, Vector3.UP)
	b.rotate_object_local(Vector3.RIGHT, PI / 2)
	var big := not mg and type != "car"
	shots.append({"n": b, "p": gt.origin, "v": dir * bs, "t": 2.6, "team": v.team, "dmg": dmg, "big": big, "src": v})
	_play("cannon" if big else "mg", gt.origin, 2.0 if big else -4.0)
	if big:
		_boom(gt.origin + dir * 1.0, 0.9, false)
		_muzzle(gt.origin + dir * 1.2, dir)
		_trail(b)
	else:
		_light(gt.origin + dir * 0.8, Color(1, 0.85, 0.5), 1.6, 7.0, 0.05)
		_sparks(gt.origin + dir * 0.9, dir, 3, 5.0, 0.12)
	if v == pl:
		kick = maxf(kick, 1.0 if big else 0.18)
		if S.shake:
			shake = maxf(shake, 0.25 if big else 0.06)

func _missile() -> void:
	if pl.is_empty() or not pl.alive or msl_cd > 0.0:
		return
	if msl <= 0:
		msl_cd = 1.0
		_say("لا صواريخ — اجمع صناديق الإمداد", 1.6)
		return
	msl -= 1
	msl_cd = 2.5
	var gt: Transform3D = pl.muz.global_transform
	var dir: Vector3 = -gt.basis.z
	var tg = null
	var bd := 140.0
	for v in vs:
		if v.alive and v.team != pl.team:
			var d: Vector3 = v.n.global_position - gt.origin
			if d.length() < bd and d.normalized().dot(dir) > 0.8:
				bd = d.length()
				tg = v
	var b := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.16
	cm.height = 2.4
	cm.radial_segments = 6
	b.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.85, 0.85, 0.8)
	bm.emission_enabled = true
	bm.emission = Color(1, 0.55, 0.15)
	bm.emission_energy_multiplier = 2.5
	b.material_override = bm
	b.position = gt.origin
	add_child(b)
	b.look_at(gt.origin + dir, Vector3.UP)
	b.rotate_object_local(Vector3.RIGHT, PI / 2)
	shots.append({"n": b, "p": gt.origin, "v": dir * 85.0, "t": 4.5, "team": pl.team, "dmg": maxf(60.0, float(pl.dmg) * 2.2), "big": true, "msl": true, "tg": tg, "src": pl})
	_play("cannon", gt.origin, 3.0)
	_muzzle(gt.origin + dir * 1.2, dir)
	_trail(b)
	if S.shake:
		shake = maxf(shake, 0.3)
	kick = maxf(kick, 1.2)
	if tg != null:
		_say("قفل على الهدف — صاروخ", 1.2)

func _light(p: Vector3, col: Color, energy: float, rng_: float, life: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_
	l.shadow_enabled = false
	l.position = p
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, life)
	tw.tween_callback(l.queue_free)

func _smoke(p: Vector3, amount: int, size: float, life: float, col: Color, vel: Vector3, spread: float) -> void:
	var f := CPUParticles3D.new()
	f.amount = amount
	f.one_shot = true
	f.explosiveness = 0.85
	f.lifetime = life
	f.direction = vel.normalized() if vel.length() > 0.01 else Vector3.UP
	f.spread = spread
	f.initial_velocity_min = vel.length() * 0.5
	f.initial_velocity_max = vel.length()
	f.gravity = Vector3(0, 0.8, 0)
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 6
	sm.rings = 3
	f.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.albedo_color = Color.WHITE
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f.material_override = fm
	var gr := Gradient.new()
	gr.set_color(0, Color(col.r, col.g, col.b, 0.7))
	gr.set_color(1, Color(col.r, col.g, col.b, 0.0))
	f.color_ramp = gr
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(1, 1.8))
	f.scale_amount_curve = sc
	f.position = p
	add_child(f)
	f.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(f.queue_free)

var marks: Array = []
var mark_i := 0
var mark_mat: StandardMaterial3D

func _track_mark(v: Dictionary) -> void:
	if mark_mat == null:
		mark_mat = StandardMaterial3D.new()
		mark_mat.albedo_color = Color(0.12, 0.09, 0.06, 0.45)
		mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mark_mat.no_depth_test = false
	var half := 1.5 if v.type == "tank" or v.type == "heavy" else 1.1
	var rt := Vector2(cos(v.yaw), -sin(v.yaw))
	for sd in [-1.0, 1.0]:
		var p: Vector2 = v.pos + rt * half * sd
		var mi: MeshInstance3D
		if marks.size() < 220:
			mi = MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.5, 2.25)
			qm.orientation = PlaneMesh.FACE_Y
			mi.mesh = qm
			mi.material_override = mark_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 120.0
			add_child(mi)
			marks.append(mi)
		else:
			mi = marks[mark_i]
			mark_i = (mark_i + 1) % marks.size()
		mi.position = Vector3(p.x, hgt(p.x, p.y) + 0.05, p.y)
		mi.rotation = Vector3(0, v.yaw, 0)

func _trail(n: Node3D) -> void:
	var f := CPUParticles3D.new()
	f.amount = 22
	f.lifetime = 0.9
	f.local_coords = false
	f.direction = Vector3.ZERO
	f.spread = 180.0
	f.initial_velocity_min = 0.0
	f.initial_velocity_max = 0.4
	f.gravity = Vector3(0, 0.3, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	sm.radial_segments = 5
	sm.rings = 2
	f.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f.material_override = fm
	var gr := Gradient.new()
	gr.set_color(0, Color(0.9, 0.88, 0.85, 0.5))
	gr.set_color(1, Color(0.8, 0.78, 0.75, 0.0))
	f.color_ramp = gr
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, 2.2))
	f.scale_amount_curve = sc
	n.add_child(f)

func _sparks(p: Vector3, dir: Vector3, amount: int, vel: float, life: float) -> void:
	var f := CPUParticles3D.new()
	f.amount = amount
	f.one_shot = true
	f.explosiveness = 1.0
	f.lifetime = life
	f.direction = dir
	f.spread = 35.0
	f.initial_velocity_min = vel * 0.4
	f.initial_velocity_max = vel
	f.gravity = Vector3(0, -9.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.04, 0.04, 0.25)
	f.mesh = bm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1, 0.8, 0.3)
	fm.emission_enabled = true
	fm.emission = Color(1, 0.65, 0.2)
	fm.emission_energy_multiplier = 3.0
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f.material_override = fm
	f.position = p
	add_child(f)
	f.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(f.queue_free)

func _debris(p: Vector3, amount: int, vel: float) -> void:
	var f := CPUParticles3D.new()
	f.amount = amount
	f.one_shot = true
	f.explosiveness = 1.0
	f.lifetime = 0.9
	f.direction = Vector3.UP
	f.spread = 55.0
	f.initial_velocity_min = vel * 0.4
	f.initial_velocity_max = vel
	f.gravity = Vector3(0, -14.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.14)
	f.mesh = bm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.5, 0.4, 0.28)
	fm.roughness = 1.0
	f.material_override = fm
	f.position = p
	add_child(f)
	f.emitting = true
	get_tree().create_timer(1.3).timeout.connect(f.queue_free)

func _impact(p: Vector3, metal: bool, big: bool) -> void:
	if metal:
		_sparks(p, Vector3.UP, 12 if big else 7, 9.0, 0.45)
		_light(p, Color(1, 0.7, 0.3), 2.5, 7.0, 0.09)
		return
	_smoke(p, 8 if big else 4, 0.5 if big else 0.3, 1.3, Color(0.72, 0.62, 0.46), Vector3(0, 3.5, 0), 40.0)
	_debris(p, 10 if big else 4, 7.0 if big else 4.0)
	if big and p.y < hgt(p.x, p.z) + 0.6:
		var d := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 2.4
		cy.bottom_radius = 2.4
		cy.height = 0.02
		cy.radial_segments = 14
		d.mesh = cy
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.05, 0.04, 0.03, 0.6)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		d.material_override = dm
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.position = Vector3(p.x, hgt(p.x, p.z) + 0.06, p.z)
		add_child(d)
		var tw := create_tween()
		tw.tween_interval(14.0)
		tw.tween_property(dm, "albedo_color:a", 0.0, 6.0)
		tw.tween_callback(d.queue_free)

func _muzzle(p: Vector3, dir: Vector3) -> void:
	_light(p, Color(1, 0.7, 0.35), 4.0, 16.0, 0.14)
	_smoke(p, 7, 0.35, 1.1, Color(0.75, 0.72, 0.68), dir * 4.0, 25.0)

func _boom(p: Vector3, s: float, sound := true) -> void:
	if s > 1.0:
		_light(p, Color(1, 0.6, 0.25), 7.0, 30.0 * s, 0.55)
		_smoke(p, 10, 0.9, 3.2, Color(0.12, 0.12, 0.12), Vector3(0, 5, 0), 30.0)
		var ring := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0
		cy.bottom_radius = 1.0
		cy.height = 0.08
		cy.radial_segments = 20
		ring.mesh = cy
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(1, 0.9, 0.7, 0.5)
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = p
		add_child(ring)
		var rt := create_tween().set_parallel(true)
		rt.tween_property(ring, "scale", Vector3(9.0 * s, 1, 9.0 * s), 0.45)
		rt.tween_property(rm, "albedo_color:a", 0.0, 0.45)
		rt.chain().tween_callback(ring.queue_free)

	var n := Node3D.new()
	n.position = p
	add_child(n)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 10
	sm.rings = 6
	core.mesh = sm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(1, 0.6, 0.15)
	mt.emission_enabled = true
	mt.emission = Color(1, 0.5, 0.1)
	mt.emission_energy_multiplier = 3.0
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core.material_override = mt
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(core)
	var pr := CPUParticles3D.new()
	pr.amount = 16
	pr.one_shot = true
	pr.explosiveness = 1.0
	pr.lifetime = 1.1
	pr.direction = Vector3.UP
	pr.spread = 75.0
	pr.initial_velocity_min = 4.0 * s
	pr.initial_velocity_max = 14.0 * s
	pr.gravity = Vector3(0, -12, 0)
	var pm := BoxMesh.new()
	pm.size = Vector3(0.25, 0.25, 0.25) * s
	pr.mesh = pm
	pr.material_override = M(Color(0.15, 0.13, 0.12), 0.0, 1.0)
	n.add_child(pr)
	pr.emitting = true
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(core, "scale", Vector3.ONE * 5.0 * s, 0.35)
	tw.tween_property(mt, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(n.queue_free).set_delay(0.9)
	if sound:
		_play("boom", p, 4.0 if s > 1.0 else 0.0)

func _damage(v: Dictionary, a: float, src) -> void:
	if not v.alive:
		return
	if src != null and src.team == 0 and v.team == 1:
		a *= 1.0 + 0.12 * lvl + 0.08 * upg.dmg
	elif v.team == 0:
		a /= 1.0 + 0.1 * lvl + 0.08 * upg.hp
	v.hp -= a
	if src == pl and v.team == 1:
		hitm = 0.25
		dnums.append({"p": v.n.global_position + Vector3(0, 3.0, 0), "t": 0.0, "a": int(a), "k": v.hp <= 0.0})
	if v == pl:
		flash = 0.35
		if S.shake:
			shake = maxf(shake, 0.4)
		if not test and S.vib:
			Input.vibrate_handheld(40)
	if v.hp <= 0.0:
		v.alive = false
		v.v = 0.0
		if v.team == 1 and src != null and src.team == 0:
			cr += 15
		_boom(v.n.global_position + Vector3(0, 1.5, 0), 2.2)
		var ch := M(Color(0.07, 0.07, 0.07), 0.0, 1.0)
		for c in v.n.find_children("*", "MeshInstance3D", true, false):
			c.material_override = ch
		var f := CPUParticles3D.new()
		f.amount = 14
		f.lifetime = 1.6
		f.direction = Vector3.UP
		f.spread = 18.0
		f.initial_velocity_min = 2.0
		f.initial_velocity_max = 5.0
		f.gravity = Vector3(0, 1.5, 0)
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 6
		sm.rings = 3
		f.mesh = sm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.2, 0.2, 0.2, 0.55)
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		f.material_override = fm
		f.position = Vector3(0, 2.0, 0)
		v.n.add_child(f)
		if v.team == 1 and src != null and src.team == 0:
			kills += 1
			_say("دُمّرت آلية معادية  %d" % kills, 2.0)
			if rng.randf() < 0.3:
				_drop(v.pos, "rep")
		if v == pl:
			_say("دُمّرت مركبتك — اركب مركبة أخرى", 4.0)

func _blast(p: Vector3, rad: float, dmg: float, team: int, src) -> void:
	for v in vs:
		if v.alive and v.team != team:
			var d: float = (v.n.global_position + Vector3(0, 1.2, 0)).distance_to(p)
			if d < rad + v.r:
				_damage(v, dmg * (1.0 - clampf((d - v.r) / rad, 0.0, 0.8)), src)

func _step_shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s.t -= dt
		if s.get("msl", false):
			var tgt = s.get("tg")
			if tgt != null and tgt.alive:
				var want: Vector3 = ((tgt.n.global_position + Vector3(0, 1.2, 0)) - s.p).normalized() * 85.0
				s.v = s.v.lerp(want, clampf(dt * 2.6, 0.0, 1.0))
			s.n.look_at(s.p + s.v, Vector3.UP)
			s.n.rotate_object_local(Vector3.RIGHT, PI / 2)
		else:
			s.v.y -= 6.0 * dt
		var np: Vector3 = s.p + s.v * dt
		var dead: bool = s.t <= 0.0
		var hit := false
		var hmetal := false
		if np.y < hgt(np.x, np.z) + 0.1:
			hit = true
		if not hit:
			for o in obst:
				if absf(np.x - o[0]) < o[2] and absf(np.z - o[1]) < o[2] and np.y < hgt(o[0], o[1]) + o[3]:
					if Vector2(np.x - o[0], np.z - o[1]).length() < o[2]:
						hit = true
						break
		if not hit:
			for v in vs:
				if v.alive and v.team != s.team:
					var c: Vector3 = v.n.global_position
					if Vector2(np.x - c.x, np.z - c.z).length() < v.r and np.y > c.y - 0.2 and np.y < c.y + 3.4:
						hit = true
						hmetal = true
						_play("hit", np, 0.0)
						_damage(v, s.dmg, s.src)
						break
		if hit or dead:
			if s.big:
				_boom(np, 1.0)
				_impact(np, hmetal, true)
				if s.get("msl", false):
					_blast(np, 11.0, s.dmg * 0.9, s.team, s.src)
					_boom(np + Vector3(0, 1, 0), 1.6)
				else:
					_blast(np, 6.0, s.dmg * 0.55, s.team, s.src)
			elif hit:
				_impact(np, hmetal, false)
			s.n.queue_free()
			shots.remove_at(i)
		else:
			s.p = np
			s.n.position = np
			if s.v.length() > 1.0:
				s.n.look_at(np + s.v, Vector3.UP)
				s.n.rotate_object_local(Vector3.RIGHT, PI / 2)

# ---------------------------------------------------------------- تحديث
func _unhandled_input(ev: InputEvent) -> void:
	pass

func _input(ev: InputEvent) -> void:
	var sz := get_viewport().get_visible_rect().size
	if menu_open:
		return
	if ui != null and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		menu_from_main = false
		ui.open_pause()
		return
	if ui != null and ev is InputEventScreenTouch and ev.pressed and ev.position.distance_to(Vector2(sz.x - 48, 48)) < 42.0:
		menu_from_main = false
		btn_ids.clear()
		joy_id = -1
		aim_id = -1
		joy = Vector2.ZERO
		ui.open_pause()
		return
	if ev is InputEventScreenTouch:
		var p: Vector2 = ev.position
		if ev.pressed:
			var b := _btn_at(p, sz)
			if b != "":
				btn_ids[ev.index] = b
				if b == "cam":
					fp = not fp
				elif b == "sw":
					_switch()
			elif p.x < sz.x * 0.4 and joy_id < 0:
				joy_id = ev.index
				joy_c = p
				joy = Vector2.ZERO
			elif aim_id < 0:
				aim_id = ev.index
				aim_last = p
		else:
			if ev.index == joy_id:
				joy_id = -1
				joy = Vector2.ZERO
			if ev.index == aim_id:
				aim_id = -1
			btn_ids.erase(ev.index)
	elif ev is InputEventScreenDrag:
		if ev.index == joy_id:
			var d: Vector2 = ev.position - joy_c
			joy = (d / 90.0).limit_length(1.0)
		elif ev.index == aim_id:
			var dd: Vector2 = ev.position - aim_last
			aim_last = ev.position
			aim_yaw -= dd.x * 0.006 * float(S.sens)
			aim_pit = clampf(aim_pit - dd.y * 0.004 * float(S.sens), -0.2, 0.7)
	elif ev is InputEventMouseButton and not DisplayServer.is_touchscreen_available():
		mouse_aim = ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
	elif ev is InputEventMouseMotion and mouse_aim and not DisplayServer.is_touchscreen_available():
		aim_yaw -= ev.relative.x * 0.004
		aim_pit = clampf(aim_pit - ev.relative.y * 0.003, -0.2, 0.7)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_C:
			fp = not fp
		elif ev.keycode == KEY_E:
			_switch()

func btn_rects(sz: Vector2) -> Dictionary:
	return {"fire": [Vector2(sz.x - 115, sz.y - 125), 80.0], "mg": [Vector2(sz.x - 255, sz.y - 78), 50.0], "cam": [Vector2(sz.x - 62, sz.y - 275), 44.0], "sw": [Vector2(sz.x - 190, sz.y - 215), 48.0], "ms": [Vector2(sz.x - 345, sz.y - 175), 46.0]}

func _btn_at(p: Vector2, sz: Vector2) -> String:
	var r := btn_rects(sz)
	for k in r:
		if p.distance_to(r[k][0]) < r[k][1] + 10.0:
			return k
	return ""

func _switch() -> void:
	var best: Dictionary = {}
	var bd := 18.0
	for v in vs:
		if v.team == 0 and v.alive and v != pl:
			var d: float = v.pos.distance_to(pl.pos)
			if d < bd:
				bd = d
				best = v
	if best.is_empty():
		_say("لا توجد مركبة صديقة قريبة (اقترب أقل من 18 م)", 2.0)
		return
	pl.ai = true
	pl = best
	pl.ai = false
	aim_yaw = pl.tur_yaw
	_play("switch", pl.n.global_position)
	_say("ركبتَ: " + pl.name, 2.0)

var ui_seq := 0
var ui_t := 0.0
func _menu_tick(dt: float) -> void:
	tt += dt
	if "--ui" in OS.get_cmdline_user_args():
		ui_t += dt
		if ui_t > 2.5:
			ui_t = 0.0
			var names := ["main", "brief", "maps", "settings", "army"]
			get_viewport().get_texture().get_image().save_png("/tmp/ui_%s.png" % names[ui_seq])
			ui_seq += 1
			if ui_seq >= names.size():
				get_tree().quit()
				return
			menu_from_main = true
			ui._show(names[ui_seq])
	if ui != null and ui.screen != "pause" and not pl.is_empty():
		var c: Vector3 = pl.n.global_position
		var a := tt * 0.12
		cam.global_position = c + Vector3(cos(a) * 15.0, 5.0, sin(a) * 15.0)
		cam.look_at(c + Vector3(0, 1.6, 0))

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if menu_open:
		_menu_tick(dt)
		return
	tt += dt
	msg_t -= dt
	flash = maxf(0.0, flash - dt)
	kick = maxf(0.0, kick - dt * 5.0)
	hitm = maxf(0.0, hitm - dt)
	for dn in dnums:
		dn.t += dt
	dnums = dnums.filter(func(x): return x.t < 1.2)
	shake = maxf(0.0, shake - dt * 1.5)
	for v in vs:
		v.cd = maxf(0.0, v.cd - dt)
		v.mgcd = maxf(0.0, v.mgcd - dt)
	_control(dt)
	for v in vs:
		if v.alive and v.ai:
			_ai(v, dt)
		_move(v, dt)
	_step_shots(dt)
	wave_t -= dt
	_op_tick(dt)
	if wave_t <= 0.0 and next_t <= 0.0:
		wave_t = wave_len
		_spawn_enemy()
		_spawn_enemy()
	_camera(dt)
	if not pl.is_empty():
		eng.pitch_scale = 0.7 + absf(pl.v) / maxf(1.0, pl.spd) * 0.9 if pl.alive else 0.5
		eng.volume_db = -10.0 if pl.alive else -40.0
	if test:
		_autotest()

func _control(dt: float) -> void:
	if pl.is_empty() or not pl.alive:
		return
	var j := joy
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		j.y = -1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		j.y = 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		j.x = -1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		j.x = 1.0
	pl["thr"] = -j.y
	pl["str"] = -j.x
	var fire: bool = Input.is_key_pressed(KEY_SPACE) or btn_ids.values().has("fire")
	var mg: bool = Input.is_key_pressed(KEY_M) or btn_ids.values().has("mg")
	if pl.type == "car":
		fire = fire or mg
	if fire:
		_fire(pl, false)
	if mg and pl.type != "car":
		_fire(pl, true)
	msl_cd = maxf(0.0, msl_cd - get_process_delta_time())
	if Input.is_key_pressed(KEY_R) or btn_ids.values().has("ms"):
		_missile()

func _move(v: Dictionary, dt: float) -> void:
	if v.alive:
		var thr: float = v.get("thr", 0.0)
		var st: float = v.get("str", 0.0)
		var target: float = thr * v.spd * (1.0 if thr > 0.0 else 0.55)
		v.v = move_toward(v.v, target, v.acc * dt)
		v.yaw += st * v.turn * dt * (0.35 + 0.65 * (1.0 - absf(v.v) / v.spd * 0.5)) * (1.0 if v.v >= -0.1 else -1.0) * (1.0 if absf(thr) > 0.05 or absf(v.v) > 0.5 else 1.6)
		var f := Vector2(-sin(v.yaw), -cos(v.yaw))
		var op: Vector2 = v.pos
		v.pos += f * v.v * dt
		if not v.has("alt"):
			var h0 := hgt(op.x, op.y)
			var h1 := hgt(v.pos.x, v.pos.y)
			var gr := (h1 - h0) / maxf(0.01, absf(v.v) * dt)
			if gr > 0.75 and absf(v.v) > 0.01:
				v.pos = op
				v.v *= 0.3
			elif gr > 0.25:
				v.v *= 1.0 - minf(0.6, (gr - 0.25) * 1.2) * dt * 3.0
		# تصادم
		for o in ([] if v.has("alt") else obst):
			var dx: float = v.pos.x - o[0]
			var dz: float = v.pos.y - o[1]
			var rr: float = o[2] + v.r * 0.6
			if absf(dx) < rr and absf(dz) < rr:
				var dist := Vector2(dx, dz).length()
				if dist < rr and dist > 0.001:
					v.pos += Vector2(dx, dz) / dist * (rr - dist)
					v.v *= 0.6
		for w in vs:
			if w != v and w.alive:
				var dd: Vector2 = v.pos - w.pos
				var rr2: float = (v.r + w.r) * 0.8
				var l := dd.length()
				if l < rr2 and l > 0.001:
					v.pos += dd / l * (rr2 - l) * 0.5
		v.pos.x = clampf(v.pos.x, -HALF + 6, HALF - 6)
		v.pos.y = clampf(v.pos.y, -HALF + 6, HALF - 6)
		# البرج
		var ty: float = v.tur_yaw
		var want: float = aim_yaw if v == pl else v.tyaw
		var df := wrapf(want - ty, -PI, PI)
		v.tur_yaw = ty + clampf(df, -1.8 * dt, 1.8 * dt)
		var wp: float = aim_pit if v == pl else v.get("wpit", 0.05)
		v.pit = move_toward(v.pit, clampf(wp, -0.7 if v.has("alt") else -0.15, 0.6), 1.0 * dt)
		v["aimerr"] = absf(df)
		if v.has("dust"):
			v.dust.emitting = absf(v.v) > 3.0
		if absf(v.v) > 2.0 and v.type != "heli" and v.n.visible:
			var lm: Vector2 = v.get("lmark", Vector2(1e9, 1e9))
			if lm.distance_to(v.pos) > 2.2:
				v["lmark"] = v.pos
				_track_mark(v)
	_place(v, dt)

func _ai(v: Dictionary, dt: float) -> void:
	if v.get("convoy", false):
		v.thr = 0.0
		v.str = 0.0
		v.tyaw = v.yaw
		if not v.done:
			if v.pos.distance_to(conv_dest) < 14.0:
				v.done = true
				_say("وصلت مركبة من الرتل!", 2.0)
			else:
				_steer(v, conv_dest, 0.7)
				var sm := 0.0
				var cn := 0
				for w in vs:
					if w.get("convoy", false) and w.alive and not w.done:
						sm += w.pos.distance_to(conv_dest)
						cn += 1
				if cn > 1 and v.pos.distance_to(conv_dest) < sm / cn - 8.0:
					v.thr *= 0.3
		return
	var tgt: Dictionary = {}
	var bd := 1e9
	for w in vs:
		if w.alive and w.team != v.team:
			var d: float = w.pos.distance_to(v.pos)
			if d < bd:
				bd = d
				tgt = w
	v.thr = 0.0
	v.str = 0.0
	if tgt.is_empty() or bd > 170.0:
		if v.team == 0 and not pl.is_empty() and pl.alive:
			var fd: float = v.pos.distance_to(pl.pos)
			if fd > 28.0:
				_steer(v, pl.pos + Vector2(v.pos.x - pl.pos.x, v.pos.y - pl.pos.y).normalized() * 20.0, 0.8 if fd < 80.0 else 1.0)
			v.tyaw = v.yaw
			return
		if v.get("guard", false):
			return
		# دورية
		if v.pos.distance_to(v.wp) < 8.0 or v.think <= 0.0:
			v.wp = Vector2(clampf(v.pos.x + randf_range(-70, 70), -HALF + 20, HALF - 20), clampf(v.pos.y + randf_range(-70, 70), -HALF + 20, HALF - 20))
			v.think = 8.0
		v.think -= dt
		_steer(v, v.wp, 0.55)
		v.tyaw = v.yaw
		return
	var to: Vector2 = tgt.pos - v.pos
	var want_yaw := atan2(-to.x, -to.y)
	v.tyaw = want_yaw
	var dist := bd
	var hz := Vector2(to.x, to.y).length()
	var dy: float = (tgt.n.global_position.y + 1.2) - (v.n.global_position.y + 2.0)
	v.wpit = clampf(atan2(dy, hz) + hz * 0.0012, -0.1, 0.5)
	if not v.get("guard", false):
		if dist > v.range * 0.6:
			_steer(v, tgt.pos, 1.0)
		elif dist < 30.0:
			v.thr = -0.6
	if dist < v.range and v.get("aimerr", 1.0) < 0.06:
		if v.type == "car":
			_fire(v, false)
		else:
			_fire(v, false)

func _steer(v: Dictionary, p: Vector2, sp: float) -> void:
	var to: Vector2 = p - v.pos
	var want := atan2(-to.x, -to.y)
	var df := wrapf(want - v.yaw, -PI, PI)
	v.str = clampf(df * 2.0, -1.0, 1.0)
	v.thr = sp * (1.0 if absf(df) < 0.9 else 0.2)

func _camera(dt: float) -> void:
	if pl.is_empty():
		return
	var g: Vector3 = pl.n.global_position
	var dir := Vector3(-sin(aim_yaw) * cos(aim_pit), sin(aim_pit), -cos(aim_yaw) * cos(aim_pit))
	var target: Vector3
	if fp:
		var mt: Transform3D = pl.gun.global_transform
		target = mt.origin + Vector3(0, 0.55, 0) + (-mt.basis.z) * 0.4
		cam.fov = 58.0
		cam.global_position = target
		cam.look_at(target + dir, Vector3.UP)
	else:
		cam.fov = 70.0
		var dist := 15.0 if pl.type != "car" else 11.0
		var look := g + Vector3(0, 2.6, 0)
		var want := look - dir * dist + Vector3(0, 1.6, 0)
		var gh := hgt(want.x, want.z) + 1.5
		if want.y < gh:
			want.y = gh
		cam.global_position = cam.global_position.lerp(want, minf(1.0, dt * 10.0)) if tt > 0.3 else want
		cam.look_at(look + dir * 40.0, Vector3.UP)
	if kick > 0.0:
		cam.global_position += dir * (-kick * 0.7) + Vector3(0, kick * 0.25, 0)
	if shake > 0.0:
		cam.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.25

# ---------------------------------------------------------------- واجهة
func _t(c: Control, text: String, pos: Vector2, size: int, col: Color, w := -1.0) -> void:
	c.draw_string(font, pos + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color(0, 0, 0, 0.8))
	c.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, size, col)

func draw_hud(c: Control) -> void:
	var sz := c.size
	var gold := Color(1, 0.88, 0.45)
	if flash > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 0.1, 0.05, flash * 0.5))
	if hitm > 0.0:
		var hc := Color(1, 0.3, 0.2, hitm * 4.0)
		for dd in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			c.draw_line(sz / 2.0 + dd * 8.0, sz / 2.0 + dd * 18.0, hc, 3.0)
	for dn in dnums:
		if cam != null and not cam.is_position_behind(dn.p):
			var sp := cam.unproject_position(dn.p + Vector3(0, dn.t * 2.0, 0))
			var al := clampf(1.2 - dn.t, 0.0, 1.0)
			_t(c, str(dn.a), sp, 30 if dn.k else 22, Color(1, 0.35, 0.2, al) if dn.k else Color(1, 0.95, 0.5, al), 80)
	if fp:
		c.draw_circle(sz / 2.0, 3.0, Color(1, 1, 1, 0.9))
		c.draw_line(sz / 2.0 + Vector2(-30, 0), sz / 2.0 + Vector2(-8, 0), Color(1, 1, 1, 0.8), 2.0)
		c.draw_line(sz / 2.0 + Vector2(8, 0), sz / 2.0 + Vector2(30, 0), Color(1, 1, 1, 0.8), 2.0)
		c.draw_line(sz / 2.0 + Vector2(0, 8), sz / 2.0 + Vector2(0, 26), Color(1, 1, 1, 0.8), 2.0)
	else:
		c.draw_arc(sz / 2.0, 14.0, 0, TAU, 24, Color(1, 1, 1, 0.8), 2.0)
		c.draw_circle(sz / 2.0, 2.0, Color(1, 0.3, 0.2))
	# شريط الصحة
	if not pl.is_empty():
		var hp := clampf(pl.hp / pl.max, 0.0, 1.0)
		c.draw_rect(Rect2(20, sz.y - 40, 260, 22), Color(0, 0, 0, 0.55))
		c.draw_rect(Rect2(22, sz.y - 38, 256 * hp, 18), Color(0.3, 0.85, 0.35) if hp > 0.35 else Color(0.9, 0.25, 0.2))
		_t(c, pl.name, Vector2(20, sz.y - 50), 22, gold, 260)
		var cdp: float = 1.0 - clampf(pl.cd / maxf(0.01, pl.rl), 0.0, 1.0)
		c.draw_rect(Rect2(20, sz.y - 64, 260 * cdp, 6), Color(1, 0.8, 0.3, 0.8))
	# رادار
	var rc := Vector2(88, 100)
	c.draw_circle(rc, 72.0, Color(0, 0, 0, 0.45))
	c.draw_arc(rc, 72.0, 0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
	if not pl.is_empty():
		var fw := Vector2(-sin(aim_yaw), -cos(aim_yaw))
		var rt := Vector2(cos(aim_yaw), -sin(aim_yaw))
		for v in vs:
			if not v.alive or v == pl:
				continue
			var rel: Vector2 = v.pos - pl.pos
			var sp := Vector2(rel.dot(rt), -rel.dot(fw)) * (72.0 / 170.0)
			if sp.length() < 70.0:
				c.draw_circle(rc + sp, 4.0, Color(1, 0.25, 0.2) if v.team == 1 else Color(0.3, 0.8, 1.0))
		c.draw_circle(rc, 4.0, Color.WHITE)
	var pg := _prog()
	var o := _cop()
	var tx := "%d / %d" % [pg.x, pg.y]
	var cw := 460.0
	var cx0 := sz.x / 2.0 - cw / 2.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.04, 0.05, 0.07, 0.72)
	psb.border_color = Color(1, 0.88, 0.45, 0.7)
	psb.border_width_left = 4
	psb.set_corner_radius_all(10)
	c.draw_style_box(psb, Rect2(cx0, 8, cw, 92))
	_t(c, o.n, Vector2(cx0 + 10, 30), 17, Color(1, 1, 1, 0.75), cw - 20)
	_t(c, {"kill": "تدمير: ", "crates": "إمدادات: ", "fort": "حراس الحصن: ", "convoy": "إيصال الرتل: "}[o.t] + tx, Vector2(cx0 + 10, 58), 24, gold, cw - 20)
	var frac := clampf(float(pg.x) / maxf(1.0, float(pg.y)), 0.0, 1.0)
	c.draw_rect(Rect2(cx0 + 20, 66, cw - 40, 7), Color(1, 1, 1, 0.15))
	c.draw_rect(Rect2(cx0 + 20, 66, (cw - 40) * frac, 7), gold)
	var sdone := rare_got >= 1
	c.draw_rect(Rect2(cx0 + cw - 34, 79, 14, 14), Color(0.8, 0.55, 1.0, 0.9) if sdone else Color(0.8, 0.55, 1.0, 0.25))
	_t(c, "جانبي: صندوق الغنائم النادر" + (" ✔" if sdone else ""), Vector2(cx0 + 10, 92), 16, Color(0.8, 0.55, 1.0), cw - 50)
	if op_t < 4.0:
		var a := clampf(minf(op_t, 4.0 - op_t) * 2.0, 0.0, 1.0)
		var by := sz.y * 0.55
		c.draw_rect(Rect2(0, by - 44, sz.x, 88), Color(0, 0, 0, 0.55 * a))
		c.draw_rect(Rect2(0, by - 44, sz.x, 3), Color(1, 0.88, 0.45, a))
		c.draw_rect(Rect2(0, by + 41, sz.x, 3), Color(1, 0.88, 0.45, a))
		_t(c, "العملية %d" % (op + 1), Vector2(0, by - 4), 40, Color(1, 0.88, 0.45, a), sz.x)
		_t(c, String(o.n), Vector2(0, by + 30), 20, Color(1, 1, 1, a), sz.x)
	_t(c, "مستوى الترقية %d" % lvl, Vector2(sz.x - 330, 26), 20, Color(0.6, 1, 0.6), 240)
	if ui != null:
		c.draw_circle(Vector2(sz.x - 48, 48), 30.0, Color(0, 0, 0, 0.5))
		c.draw_arc(Vector2(sz.x - 48, 48), 30.0, 0, TAU, 28, Color(1, 0.88, 0.45, 0.8), 2.0)
		c.draw_rect(Rect2(sz.x - 57, 36, 6, 24), Color(1, 1, 1, 0.9))
		c.draw_rect(Rect2(sz.x - 45, 36, 6, 24), Color(1, 1, 1, 0.9))
	if not pl.is_empty():
		for q in _objs():
			var rel2: Vector2 = q[0] - pl.pos
			var fw2 := Vector2(-sin(aim_yaw), -cos(aim_yaw))
			var rt2 := Vector2(cos(aim_yaw), -sin(aim_yaw))
			var sp2 := Vector2(rel2.dot(rt2), -rel2.dot(fw2)) * (72.0 / 170.0)
			if sp2.length() > 66.0:
				sp2 = sp2.normalized() * 66.0
			c.draw_circle(rc + sp2, 5.0, q[1])
			c.draw_arc(rc + sp2, 7.0, 0, TAU, 12, Color.WHITE, 1.5)
	for f in fort:
		if f.get("boss", false) and f.alive:
			var bw := 360.0
			var bx0 := sz.x / 2.0 - bw / 2.0
			c.draw_rect(Rect2(bx0 - 3, 158, bw + 6, 20), Color(0, 0, 0, 0.6))
			c.draw_rect(Rect2(bx0, 161, bw * clampf(f.hp / f.max, 0.0, 1.0), 14), Color(0.85, 0.15, 0.12))
			_t(c, "الحارس الأكبر", Vector2(bx0, 152), 18, Color(1, 0.8, 0.6), bw)
	if next_t > 0.0:
		c.draw_rect(Rect2(0, sz.y / 2.0 - 60, sz.x, 110), Color(0, 0, 0, 0.6))
		if not lost:
			_t(c, "الزمن %d ث   •   المستوى %d   •   الرصيد %d" % [int(op_t), lvl + 1, cr], Vector2(0, sz.y / 2.0 + 36), 20, Color(1, 1, 1, 0.8), sz.x)
		_t(c, "انتهت المحاولة — إعادة" if lost else "تمت المهمة ✔ — ترقية المركبات", Vector2(sz.x / 2.0 - 350, sz.y / 2.0 - 10), 40, Color(1, 0.4, 0.3) if lost else Color(0.5, 1, 0.5), 700)
	if msg_t > 0.0:
		_t(c, msg, Vector2(sz.x / 2.0 - 400, 128), 24, Color.WHITE, 800)
	# أدوات التحكم
	var jc := joy_c if joy_id >= 0 else Vector2(130, sz.y - 150)
	var jk := joy * 80.0 if joy_id >= 0 else Vector2.ZERO
	c.draw_circle(jc, 84.0, Color(0, 0, 0, 0.28))
	c.draw_arc(jc, 84.0, 0, TAU, 48, Color(1, 0.9, 0.55, 0.55), 3.0)
	c.draw_arc(jc, 52.0, 0, TAU, 40, Color(1, 1, 1, 0.14), 2.0)
	for q in 4:
		var dv := Vector2.from_angle(q * PI / 2.0 - PI / 2.0)
		c.draw_colored_polygon(PackedVector2Array([jc + dv * 70.0, jc + dv * 58.0 + dv.orthogonal() * 7.0, jc + dv * 58.0 - dv.orthogonal() * 7.0]), Color(1, 1, 1, 0.3))
	c.draw_circle(jc + jk, 38.0, Color(0, 0, 0, 0.35))
	c.draw_circle(jc + jk, 34.0, Color(0.95, 0.8, 0.4, 0.75 if joy_id >= 0 else 0.45))
	c.draw_arc(jc + jk, 34.0, 0, TAU, 32, Color(1, 1, 1, 0.8), 2.0)
	var br := btn_rects(sz)
	var rl := 1.0
	if not pl.is_empty():
		rl = 1.0 - clampf(pl.cd / maxf(0.01, pl.rl), 0.0, 1.0)
	for k in br:
		var on: bool = btn_ids.values().has(k)
		var p: Vector2 = br[k][0]
		var r: float = br[k][1]
		var base := Color(0.8, 0.22, 0.12) if k == "fire" else Color(0.18, 0.32, 0.5)
		c.draw_circle(p + Vector2(0, 4), r + 3.0, Color(0, 0, 0, 0.35))
		c.draw_circle(p, r, Color(base.r, base.g, base.b, 0.8 if on else 0.55))
		c.draw_circle(p, r * 0.78, Color(base.lightened(0.25).r, base.lightened(0.25).g, base.lightened(0.25).b, 0.35 if on else 0.18))
		c.draw_arc(p, r, 0, TAU, 40, Color(1, 0.92, 0.6, 0.9 if on else 0.6), 3.0 if on else 2.0)
		var ic := Color(1, 1, 1, 0.95)
		match k:
			"fire":
				c.draw_arc(p, r * 0.42, 0, TAU, 24, ic, 3.0)
				for q in 4:
					var dv := Vector2.from_angle(q * PI / 2.0)
					c.draw_line(p + dv * r * 0.28, p + dv * r * 0.66, ic, 3.0)
				c.draw_circle(p, 4.0, ic)
				if rl < 1.0:
					c.draw_arc(p, r - 6.0, -PI / 2.0, -PI / 2.0 + TAU * rl, 40, Color(1, 0.85, 0.3), 5.0)
			"mg":
				for q in 3:
					var bx := p.x - 16.0 + q * 16.0
					c.draw_rect(Rect2(bx - 4, p.y - 14, 8, 22), ic)
					c.draw_circle(Vector2(bx, p.y - 14), 4.0, ic)
			"ms":
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -20), p + Vector2(7, -8), p + Vector2(7, 12), p + Vector2(-7, 12), p + Vector2(-7, -8)]), ic if msl > 0 else Color(1, 1, 1, 0.35))
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(7, 4), p + Vector2(15, 14), p + Vector2(7, 12)]), ic)
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 4), p + Vector2(-15, 14), p + Vector2(-7, 12)]), ic)
				if msl_cd > 0.0:
					c.draw_arc(p, r - 6.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - msl_cd / 2.5), 40, Color(1, 0.85, 0.3), 5.0)
			"cam":
				c.draw_rect(Rect2(p.x - 17, p.y - 10, 34, 22), ic, false, 3.0)
				c.draw_circle(p + Vector2(0, 1), 6.0, ic)
				c.draw_rect(Rect2(p.x - 8, p.y - 15, 14, 5), ic)
			"sw":
				c.draw_arc(p, 15.0, -2.6, 0.4, 14, ic, 3.0)
				c.draw_arc(p, 15.0, 0.54, 3.54, 14, ic, 3.0)
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(18, -6), p + Vector2(9, -3), p + Vector2(17, 4)]), ic)
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 6), p + Vector2(-9, 3), p + Vector2(-17, -4)]), ic)
		var labels := {"fire": "نار", "mg": "رشاش", "cam": "منظور", "sw": "ركوب", "ms": "صاروخ ×%d" % msl}
		c.draw_string(font, p + Vector2(-50, r + 18.0), labels[k], HORIZONTAL_ALIGNMENT_CENTER, 100, 16, Color(1, 1, 1, 0.85))

# ---------------------------------------------------------------- اختبار آلي
func _autotest() -> void:
	if pl.is_empty():
		return
	if "--drive" in OS.get_cmdline_user_args():
		joy = Vector2(0, -1)
		if tt > 6.0 and tt < 6.1 and not has_meta("s1"):
			set_meta("s1", true)
			get_viewport().get_texture().get_image().save_png("/tmp/q3_tps.png")
		return
	if "--village" in OS.get_cmdline_user_args() and not vill.is_empty():
		var vp: Vector2 = vill[0] + Vector2(0, 40)
		pl.pos = vp
		pl.n.position = Vector3(vp.x, hgt(vp.x, vp.y), vp.y)
		aim_yaw = 0.0
		aim_pit = 0.08
		joy = Vector2.ZERO
		if tt > 5.0 and tt < 5.1 and not has_meta("s1"):
			set_meta("s1", true)
			get_viewport().get_texture().get_image().save_png("/tmp/q3_tps.png")
		return
	if "--enemy" in OS.get_cmdline_user_args():
		for w in vs:
			if w.alive and w.team == 1 and not w.has("alt"):
				var ep: Vector2 = w.pos + Vector2(0, 16)
				pl.pos = ep
				pl.n.position = Vector3(ep.x, hgt(ep.x, ep.y), ep.y)
				aim_yaw = 0.0
				aim_pit = 0.12
				joy = Vector2.ZERO
				w.v = 0.0
				if "--msl" in OS.get_cmdline_user_args():
					if tt > 3.0 and not has_meta("m1"):
						set_meta("m1", true)
						_missile()
					if tt > 3.4 and tt < 3.5 and not has_meta("s1"):
						set_meta("s1", true)
						get_viewport().get_texture().get_image().save_png("/tmp/q3_tps.png")
					if tt > 6.0 and not has_meta("m2"):
						set_meta("m2", true)
						print("MSL left=", msl, " enemy hp=", w.hp, "/", w.max, " alive=", w.alive)
					return
				if tt > 5.0 and tt < 5.1 and not has_meta("s1"):
					set_meta("s1", true)
					get_viewport().get_texture().get_image().save_png("/tmp/q3_tps.png")
				return
	if "--crate" in OS.get_cmdline_user_args() and not crates.is_empty():
		var cp: Vector2 = crates[0].p + Vector2(0, 9)
		pl.pos = cp
		pl.n.position = Vector3(cp.x, hgt(cp.x, cp.y), cp.y)
		aim_yaw = 0.0
		aim_pit = 0.1
		joy = Vector2.ZERO
		if tt > 5.0 and tt < 5.1 and not has_meta("s1"):
			set_meta("s1", true)
			get_viewport().get_texture().get_image().save_png("/tmp/q3_tps.png")
		return
	var tgt: Dictionary = {}
	var bd := 1e9
	for w in vs:
		if w.alive and w.team == 1:
			var d: float = w.pos.distance_to(pl.pos)
			if d < bd:
				bd = d
				tgt = w
	if not tgt.is_empty():
		var to: Vector2 = tgt.pos - pl.pos
		aim_yaw = atan2(-to.x, -to.y)
		aim_pit = clampf(atan2(tgt.n.global_position.y + 1.0 - (pl.n.global_position.y + 2.0), to.length()) + to.length() * 0.0012, -0.1, 0.5)
		if bd < 120.0 and pl.get("aimerr", 1.0) < 0.08:
			_fire(pl, false)
		joy = Vector2(0.0, -0.6 if bd > 50.0 else 0.0)
	if Engine.get_frames_drawn() % 90 == 0:
		print("PERF fps=%d proc=%.1f draws=%d prims=%d kills=%d vs=%d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), kills, vs.size()])
	if tt > 5.0 and tt < 5.1 and not has_meta("s1"):
		set_meta("s1", true)
		get_viewport().get_texture().get_image().save_png("/tmp/q3_tps.png")
	if tt > 6.0 and not fp:
		fp = true
	if tt > 8.0 and not has_meta("s2"):
		set_meta("s2", true)
		get_viewport().get_texture().get_image().save_png("/tmp/q3_fps.png")
	if tt > 9.0:
		get_tree().quit()

# ---------------------------------------------------------------- العمليات
func _load_cfg() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://sq3.cfg") == OK and not test:
		op = int(cf.get_value("g", "op", 0))
		lvl = int(cf.get_value("g", "lvl", 0))
		cr = int(cf.get_value("g", "cr", 150))
		for k in army:
			army[k] = int(cf.get_value("a", k, army[k]))
		for k in upg:
			upg[k] = int(cf.get_value("u", k, 0))
	var a := OS.get_cmdline_user_args()
	var i := a.find("--op")
	if i >= 0 and i + 1 < a.size():
		op = int(a[i + 1])

func save_cfg() -> void:
	if test:
		return
	var cf := ConfigFile.new()
	cf.set_value("g", "op", op)
	cf.set_value("g", "lvl", lvl)
	cf.set_value("g", "cr", cr)
	for k in army:
		cf.set_value("a", k, army[k])
	for k in upg:
		cf.set_value("u", k, upg[k])
	for k in S:
		cf.set_value("s", k, S[k])
	cf.save("user://sq3.cfg")

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://sq3.cfg") == OK:
		for k in S:
			S[k] = cf.get_value("s", k, S[k])

func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(S.vol), 0.001)))
	if sun != null:
		sun.shadow_enabled = bool(S.shadows)

func _rand_pos(rmin: float, rmax: float) -> Vector2:
	var p := Vector2.ZERO
	for t in 30:
		var a := rng.randf() * TAU
		var r := rng.randf_range(rmin, rmax)
		p = Vector2(sp.x + cos(a) * r, sp.z + sin(a) * r)
		p.x = clampf(p.x, -HALF + 25, HALF - 25)
		p.y = clampf(p.y, -HALF + 25, HALF - 25)
		var ok := true
		for ob in obst:
			if Vector2(ob[0], ob[1]).distance_to(p) < ob[2] + 5.0:
				ok = false
				break
		if ok:
			return p
	return p

func _cop() -> Dictionary:
	var d: Dictionary = OPS[op % 3].duplicate()
	var mi := maxi(MAPIDS.find(cur_mid), 0)
	var c: Dictionary = camp.get(STORYKEY[mi], {})
	var ops: Array = c.get("ops", [])
	var o: Dictionary = ops[op % 3] if ops.size() > op % 3 else {}
	d["n"] = "العملية %d: %s" % [op % 3 + 1, o.get("title", "")]
	d["map"] = c.get("name", "")
	d["story"] = c.get("story", "")
	d["desc"] = o.get("desc", "")
	d["main"] = o.get("main", "")
	d["side"] = o.get("side", [])
	if d.t == "kill" and (op / 3) % 3 == 1:
		d["t"] = "convoy"
		d["g"] = 2
	elif d.t == "kill":
		d["g"] = d.g + 2 * (op / 9)
	return d

func _compound(c: Vector2) -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var wall_m: Material = BM("sandblock", Color(0.8, 0.72, 0.58), 0.35)
	var R := 30.0
	var gate := 10.0
	var seg := (2.0 * R - gate) * 0.5
	var off := gate * 0.5 + seg * 0.5
	for side in 4:
		for k in [-1.0, 1.0]:
			var horiz := side < 2
			var sx: float = c.x + (k * off if horiz else (R if side == 2 else -R))
			var sz: float = c.y + ((R if side == 0 else -R) if horiz else k * off)
			var gy := hgt(sx, sz)
			var w := seg if horiz else 1.6
			var dd := 1.6 if horiz else seg
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, 6.0, dd)
			mi.mesh = bm
			mi.material_override = wall_m
			mi.position = Vector3(sx, gy + 1.5, sz)
			mi.visibility_range_end = 320.0
			add_child(mi)
			_obst_rect(sx, sz, w, dd, 4.5)
	for cx_ in [-1.0, 1.0]:
		for cz_ in [-1.0, 1.0]:
			var tx: float = c.x + cx_ * R
			var tz: float = c.y + cz_ * R
			var g0 := minf(minf(hgt(tx - 3, tz - 3), hgt(tx + 3, tz + 3)), minf(hgt(tx - 3, tz + 3), hgt(tx + 3, tz - 3)))
			_wbuild(tx, tz, 6.0, 6.0, 3, r, g0 - 1.0)
	var deco := ["res-ammo-station", "res-armor-repair-bay", "res-heavy-ammo-dispenser", "res-specialty-ammo-box", "res-epic-supply-crate"]
	for i in 5:
		var da := TAU * i / 5.0 + 0.4
		_put(deco[i], c.x + cos(da) * 14.0, c.y + sin(da) * 14.0, da + PI, 3.2, true)
	var bars := ["concrete_road_barrier/concrete_road_barrier", "Barrel_01/Barrel_01", "Barrel_02/Barrel_02", "barrel_03/barrel_03", "retro-urban-detail-barrier-strong-type-a", "retro-urban-detail-barrier-strong-type-b", "survival-fence-fortified", "survival-box-large", "survival-barrel"]
	for i in 14:
		var a := r.randf() * TAU
		var rr := r.randf_range(8.0, 22.0)
		_put(bars[r.randi() % bars.size()], c.x + cos(a) * rr, c.y + sin(a) * rr, r.randf() * TAU, r.randf_range(1.8, 3.2), true)

func _start_op() -> void:
	for c in crates:
		c.n.queue_free()
	crates.clear()
	fort.clear()
	conv.clear()
	if conv_beacon != null:
		conv_beacon.queue_free()
		conv_beacon = null
	kills = 0
	got = 0
	rare_got = 0
	op_t = 0.0
	next_t = 0.0
	lost = false
	var o := _cop()
	var n_en := 0
	if o.t == "crates":
		wave_len = 40.0
		wave_t = 55.0
		for i in 5:
			_drop(_rand_pos(25, 120), "sup")
	elif o.t == "convoy":
		wave_len = 24.0
		wave_t = 18.0
		n_en = 2
		var cs := _rand_pos(30, 70)
		conv_dest = _rand_pos(170, 230)
		for i in 3:
			var cp := cs + Vector2(i * 9.0, (i % 2) * 5.0)
			var cv := _spawn("car", Vector3(cp.x, 0, cp.y), 0, atan2(-(conv_dest.x - cp.x), -(conv_dest.y - cp.y)), true)
			cv["convoy"] = true
			cv["done"] = false
			cv.hp *= 1.6
			cv.max *= 1.6
			conv.append(cv)
		var bc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 6.0
		cyl.bottom_radius = 6.0
		cyl.height = 90.0
		bc.mesh = cyl
		var bmt := StandardMaterial3D.new()
		bmt.albedo_color = Color(0.3, 1, 0.45, 0.25)
		bmt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bc.material_override = bmt
		bc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bc.position = Vector3(conv_dest.x, hgt(conv_dest.x, conv_dest.y) + 45.0, conv_dest.y)
		add_child(bc)
		conv_beacon = bc
	elif o.t == "kill":
		wave_len = 22.0
		wave_t = 14.0
		n_en = 3
	else:
		wave_len = 40.0
		wave_t = 30.0
		n_en = 1
		fort_c = _rand_pos(150, 210)
		for i in 4:
			var a := i * TAU / 4.0 + 0.4
			var q := fort_c + Vector2(cos(a), sin(a)) * 20.0
			var d := _spawn("heavy" if i % 2 == 0 else "tank", Vector3(q.x, 0, q.y), 1, a + PI, true)
			d["guard"] = true
			if i == 3:
				d["boss"] = true
				d.hp *= 3.0
				d.max *= 3.0
				d.n.scale = Vector3.ONE * 1.35
			fort.append(d)
		_compound(fort_c)
	_drop(_rand_pos(120, 220), "rare")
	for i in n_en:
		_spawn_enemy()
	if ui != null:
		ui._show("brief")

func _drop(p: Vector2, k: String) -> void:
	var n := Node3D.new()
	var m := Node3D.new()
	var e := _pb({"sup": "ammo_box/ammo_box", "rare": "res-rare-supply-crate"}.get(k, "res-field-repair-kit"))
	var mdl: Node3D = (e[0] as PackedScene).instantiate()
	var bb: AABB = e[1]
	var msc := 3.0 / maxf(0.1, maxf(bb.size.y, maxf(bb.size.x, bb.size.z)))
	mdl.scale = Vector3.ONE * msc
	mdl.position = -(bb.position + bb.size * 0.5) * msc
	m.add_child(mdl)
	var col: Color = {"sup": Color(0.95, 0.8, 0.2), "rare": Color(0.75, 0.4, 1.0)}.get(k, Color(0.3, 0.95, 0.4))
	m.position.y = 1.6
	n.add_child(m)
	var ol := OmniLight3D.new()
	ol.light_color = col
	ol.light_energy = 1.6
	ol.omni_range = 7.0
	ol.position.y = 2.0
	n.add_child(ol)
	var b := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.25
	cm.bottom_radius = 0.25
	cm.height = 30.0
	b.mesh = cm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(col.r, col.g, col.b, 0.35)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material_override = bmat
	b.position.y = 15.0
	n.add_child(b)
	add_child(n)
	n.position = Vector3(p.x, hgt(p.x, p.y), p.y)
	crates.append({"n": n, "p": p, "k": k, "m": m})

func _prog() -> Vector2:
	var o := _cop()
	match o.t:
		"kill":
			return Vector2(kills, o.g)
		"crates":
			return Vector2(got, o.g)
		"convoy":
			var dl := 0
			for c in conv:
				if c.done and c.alive:
					dl += 1
			return Vector2(dl, o.g)
		"fort":
			var dead := 0
			for f in fort:
				if not f.alive:
					dead += 1
			return Vector2(dead, fort.size())
	return Vector2(op_t, o.g)

func _objs() -> Array:
	var r: Array = []
	for c in crates:
		r.append([c.p, {"sup": Color(1, 0.85, 0.2), "rare": Color(0.75, 0.4, 1.0)}.get(c.k, Color(0.3, 1, 0.4))])
	for f in fort:
		if f.alive:
			r.append([f.pos, Color(1, 0.55, 0.1)])
	if not conv.is_empty():
		r.append([conv_dest, Color(0.3, 1, 0.45)])
		for c in conv:
			if c.alive and not c.done:
				r.append([c.pos, Color(0.4, 0.8, 1)])
	return r

func _op_tick(dt: float) -> void:
	if next_t > 0.0:
		next_t -= dt
		if next_t <= 0.0:
			if lost:
				get_tree().reload_current_scene()
			else:
				op += 1
				lvl += 1
				cr += 120 + 40 * (op % 3)
				save_cfg()
				if op % 3 == 0:
					Engine.set_meta("skip_menu", true)
					get_tree().reload_current_scene()
				else:
					_start_op()
		return
	for i in range(crates.size() - 1, -1, -1):
		var c: Dictionary = crates[i]
		c.m.rotation.y += dt * 1.5
		c.m.position.y = 1.2 + sin(tt * 2.0 + i) * 0.25
		for v in vs:
			if v.alive and v.team == 0 and v.pos.distance_to(c.p) < 8.0:
				msl = mini(8, msl + (4 if c.k == "rare" else 2))
				if c.k == "sup":
					got += 1
					_say("استلمت إمدادات %d / %d" % [got, int(_cop().g)], 2.0)
				elif c.k == "rare":
					rare_got += 1
					lvl += 1
					_say("صندوق الغنائم النادر! ترقية +1", 3.0)
				else:
					v.hp = minf(v.max, v.hp + v.max * 0.35)
					_say("تم إصلاح المركبة", 2.0)
				_play("pickup", c.n.global_position, 2.0)
				c.n.queue_free()
				crates.remove_at(i)
				break
	var o := _cop()
	var pg := _prog()
	if test and not conv.is_empty() and int(tt * 2.0) % 10 == 0:
		print("CONV ", int(tt), " ", conv.map(func(c): return [int(c.pos.distance_to(conv_dest)), c.alive, c.done]))
	if pg.x >= pg.y and not (o.t == "fort" and fort.is_empty()):
		next_t = 4.0
		return
	var any := false
	for v in vs:
		if v.team == 0 and v.alive:
			any = true
	if o.t == "convoy":
		var cl := 0
		for c in conv:
			if c.alive or c.done:
				cl += 1
		if cl < int(o.g):
			any = false
	if not any:
		lost = true
		next_t = 4.0
