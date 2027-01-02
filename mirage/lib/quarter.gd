extends RefCounted
class_name Quarter
# توسعة «السوق الجنوبي»: أرض كبيرة + شارع مرصوف + بيوت متنوعة + أكشاك بأقمشة + سور وأبراج + نافورة + فوانيس.
# كل شيء من خامات/نماذج Poly Haven عبر MatLib. الأرض ليست أرضًا عائمة: بلاطة كبيرة بتصادم.

var P: Node3D
var it := Interact.new()
var host: Node = null
var rng := RandomNumberGenerator.new()
const X_STREET := 5.5

func box(sz: Vector3, pos: Vector3, mat: String, uv := 0.5, rot := 0.0, col := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = MatLib.mat(mat, uv)
	m.position = pos
	m.rotation.y = rot
	P.add_child(m)
	if col:
		m.create_trimesh_collision()
		if sz.y > 2.0 and m.get_child_count() > 0:
			m.get_child(m.get_child_count() - 1).set_meta("climb", true)
	return m

func cyl(r: float, h: float, pos: Vector3, mat: String, uv := 0.4, top_r := -1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top_r < 0.0 else top_r
	c.height = h
	c.radial_segments = 20
	m.mesh = c
	m.material_override = MatLib.mat(mat, uv)
	m.position = pos
	P.add_child(m)
	m.create_trimesh_collision()
	return m

func prop(nm: String, pos: Vector3, rot := 0.0, sc := 1.0) -> Node3D:
	var ps := MatLib.model(nm)
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation.y = rot
	n.scale = Vector3.ONE * sc
	P.add_child(n)
	return n

func tall_house(pos: Vector3, rot: float, w: float, d: float, floors: int, walls: String, _tint: Color) -> void:
	if City.fit(pos, rot, w, floors):
		return
	var h := floors * 3.4
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	P.add_child(n)
	var hb := HouseBuild.new()
	hb.W = w
	hb.D = d
	hb.H = h
	hb.wall_mat = walls
	hb.roof_mat = "sandstone_cracks"
	hb.build(n, false, true)

func house(pos: Vector3, rot: float, w: float, d: float, h: float, walls: String, roof: String, detail := false) -> void:
	if not detail and City.fit(pos, rot, w, maxi(2, roundi(h / 3.4))):
		return
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	P.add_child(n)
	var hb := HouseBuild.new()
	hb.W = w
	hb.D = d
	hb.H = h
	hb.wall_mat = walls
	hb.roof_mat = roof
	hb.detail = detail
	hb.build(n, false, true)
	if detail and w >= 5.0 and d >= 5.0:
		Furnish.fill(n, w, d, ["majlis", "library", "workshop", "dining"][rng.randi() % 4], rng)

func tint_mat(base: String, uv: float, col: Color) -> StandardMaterial3D:
	var m := MatLib.mat(base, uv).duplicate() as StandardMaterial3D
	m.albedo_color = col
	return m

func sph(r: float, pos: Vector3, mat: Material, sc := Vector3.ONE) -> void:
	var m := MeshInstance3D.new()
	var c := SphereMesh.new()
	c.radius = r
	c.height = r * 2.0
	m.mesh = c
	m.material_override = mat
	m.position = pos
	m.scale = sc
	P.add_child(m)

func hay(pos: Vector3, sc := 1.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.82, 0.66, 0.30)
	m.roughness = 1.0
	for i in range(6):
		sph(0.7 * sc, pos + Vector3(rng.randf_range(-0.6, 0.6), 0.25, rng.randf_range(-0.6, 0.6)) * sc, m, Vector3(1.4, 0.55, 1.2))

func barrel(pos: Vector3) -> void:
	cyl(0.45, 1.0, pos + Vector3(0, 0.5, 0), "fine_grained_wood", 0.8)
	cyl(0.47, 0.06, pos + Vector3(0, 0.25, 0), "rusty_metal_grid", 0.8)
	cyl(0.47, 0.06, pos + Vector3(0, 0.75, 0), "rusty_metal_grid", 0.8)

func sack(pos: Vector3) -> void:
	sph(0.4, pos + Vector3(0, 0.3, 0), tint_mat("Fabric079", 1.0, Color(0.8, 0.72, 0.55)), Vector3(1, 0.9, 0.8))

func cart(pos: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	P.add_child(n)
	var old := P
	P = n
	box(Vector3(2.4, 0.15, 1.3), Vector3(0, 0.75, 0), "wood_planks_dirt", 0.7, 0.0, false)
	for sz in [-0.62, 0.62]:
		box(Vector3(2.4, 0.5, 0.08), Vector3(0, 1.05, sz), "wood_planks_dirt", 0.7, 0.0, false)
		var w := cyl(0.55, 0.1, Vector3(0.6, 0.55, sz * 1.15), "dark_wood", 0.6)
		w.rotation.x = deg_to_rad(90.0)
	box(Vector3(1.6, 0.1, 0.1), Vector3(-2.0, 0.6, 0), "dark_wood", 0.6, 0.0, false)
	P = old

func awning(a: Vector3, b: Vector3, width: float, cloth: String, col := Color.WHITE) -> void:
	var d := b - a
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.04, d.length())
	m.mesh = bm
	m.material_override = tint_mat(cloth, 0.5, col)
	m.position = (a + b) * 0.5
	P.add_child(m)
	m.look_at(b, Vector3.UP)

func stall(pos: Vector3, rot: float, cloth: String) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	P.add_child(n)
	var old := P
	P = n
	box(Vector3(2.6, 0.9, 1.4), Vector3(0, 0.45, 0), "dark_wood", 0.6)
	box(Vector3(2.8, 0.08, 1.6), Vector3(0, 0.94, 0), "fine_grained_wood", 0.8)
	for dx in [-1.2, 1.2]:
		for dz in [-0.65, 0.65]:
			var post := cyl(0.04, 2.3, Vector3(dx, 1.15, dz), "dark_wood", 0.5)
			post.create_trimesh_collision()
	var rof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(2.8, 0.55, 1.7)
	rof.mesh = rm
	rof.material_override = tint_mat(cloth, 0.6, Color(1, 0.95, 0.9))
	rof.position = Vector3(0, 2.5, 0)
	P.add_child(rof)
	P = old

func lamp_post(pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	P.add_child(n)
	var p1 := cyl(0.12, 0.4, pos + Vector3(0, 0.2, 0), "rusty_metal_grid", 0.6)
	p1.create_trimesh_collision()
	var p2 := cyl(0.05, 3.2, pos + Vector3(0, 1.8, 0), "rusty_metal_grid", 0.6)
	p2.create_trimesh_collision()
	var lpos := pos + Vector3(0, 3.5, 0)
	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.32, 0.45, 0.32)
	lamp.mesh = lm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.5)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.75, 0.35)
	mat.emission_energy_multiplier = 2.4
	lamp.material_override = mat
	lamp.position = lpos
	P.add_child(lamp)
	var cap := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.42, 0.22, 0.42)
	cap.mesh = pm
	cap.material_override = MatLib.mat("rusty_metal_grid", 0.6)
	cap.position = lpos + Vector3(0, 0.3, 0)
	P.add_child(cap)

func wall_run(a: Vector3, b: Vector3, h: float, thick: float, mat: String) -> void:
	var dir := b - a
	var L := dir.length()
	var mid := (a + b) * 0.5 + Vector3(0, h * 0.5, 0)
	var yaw := atan2(dir.x, dir.z)
	box(Vector3(thick, h, L), mid, mat, 0.35, yaw)

func tower(pos: Vector3, r: float, h: float, mat: String) -> void:
	cyl(r, h, pos + Vector3(0, h * 0.5, 0), mat, 0.35)
	var p := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.bottom_radius = r * 1.15
	pm.top_radius = r * 1.15
	pm.height = 0.9
	p.mesh = pm
	p.material_override = MatLib.mat(mat, 0.35)
	p.position = pos + Vector3(0, h + 0.45, 0)
	P.add_child(p)
	p.create_trimesh_collision()

func build(parent: Node3D, z0: float, seed_v := 7) -> void:
	P = parent
	it.host = host
	rng.seed = seed_v
	var L := 150.0
	var Wd := 110.0
	var zc := z0 + L * 0.5
	box(Vector3(Wd, 0.3, L), Vector3(0, -0.15, zc), "rocky_gravel", 0.25)
	box(Vector3(2 * X_STREET, 0.08, L), Vector3(0, 0.02, zc), "medieval_blocks_02", 0.35, 0.0, false)
	box(Vector3(30, 0.1, 30), Vector3(0, 0.03, z0 + L - 18), "concrete_tiles", 0.3, 0.0, false)

	var hw := Wd * 0.5 - 2.0
	var ze := z0 + L - 2.0
	wall_run(Vector3(-hw, 0, z0 + 2), Vector3(-hw, 0, ze), 7.0, 1.4, "sandstone_blocks_05")
	wall_run(Vector3(hw, 0, z0 + 2), Vector3(hw, 0, ze), 7.0, 1.4, "sandstone_blocks_05")
	wall_run(Vector3(-hw, 0, ze), Vector3(-9, 0, ze), 7.0, 1.4, "sandstone_blocks_05")
	wall_run(Vector3(9, 0, ze), Vector3(hw, 0, ze), 7.0, 1.4, "sandstone_blocks_05")
	for c in [Vector3(-hw, 0, z0 + 2), Vector3(hw, 0, z0 + 2), Vector3(-hw, 0, ze), Vector3(hw, 0, ze), Vector3(-9, 0, ze), Vector3(9, 0, ze), Vector3(-hw, 0, zc), Vector3(hw, 0, zc)]:
		tower(c, 2.6, 9.0, "sandstone_blocks_05")

	box(Vector3(18, 3.0, 1.6), Vector3(0, 8.0, ze), "sandstone_blocks_05", 0.35)
	box(Vector3(2.0, 6.5, 1.6), Vector3(-8.0, 3.25, ze), "sandstone_blocks_05", 0.35)
	box(Vector3(2.0, 6.5, 1.6), Vector3(8.0, 3.25, ze), "sandstone_blocks_05", 0.35)

	var walls := ["sandstone_cracks", "damaged_plaster", "sandstone_blocks_05", "castle_brick_01"]
	var z := z0 + 12.0
	var i := 0
	while z < z0 + L - 34.0:
		var w := rng.randf_range(6.0, 15.0)
		var d := rng.randf_range(7.0, 14.0)
		var fl := 1 + (rng.randi() % 4)
		var xl := -(X_STREET + 0.4 + d * 0.5)
		if i == 1:
			house(Vector3(xl - 2.0, 0.0, z), deg_to_rad(90.0), w, d, 3.8, walls[i % 4], "ceramic_roof_01", true)
		else:
			tall_house(Vector3(xl, 0.0, z), deg_to_rad(90.0), w, d, fl, walls[i % 4], Color.WHITE)
		var w2 := rng.randf_range(6.0, 15.0)
		var d2 := rng.randf_range(7.0, 14.0)
		var fl2 := 1 + (rng.randi() % 4)
		tall_house(Vector3(X_STREET + 0.4 + d2 * 0.5, 0.0, z + 5.0), deg_to_rad(-90.0), w2, d2, fl2, walls[(i + 2) % 4], Color.WHITE)
		if i % 2 == 0:
			awning(Vector3(-X_STREET + 0.2, 5.2, z + 1.0), Vector3(-1.5, 3.4, z + 1.0), 3.2, "Fabric079", [Color(0.7, 0.2, 0.2), Color(0.2, 0.35, 0.6), Color(0.85, 0.75, 0.5)][i % 3])
		z += maxf(w, w2) + rng.randf_range(2.0, 4.0)
		i += 1

	var qz := z0 + 14.0
	while qz < z0 + L - 36.0:
		var sd := -1.0 if rng.randf() < 0.5 else 1.0
		match rng.randi() % 7:
			0: it.body_prop(P, "hay_bale_stacked_cluster", Vector3(sd * (X_STREET - 1.4), 0, qz), rng.randf() * 3.0, 1.6, 18.0)
			1: it.body_prop(P, "iron_hoop_cargo_barrel_pair", Vector3(sd * (X_STREET - 1.0), 0, qz), rng.randf() * 3.0, 1.5, 35.0)
			2: it.body_prop(P, ["burlap_grain_sack_trio", "burlap_salt_sacks_lean_stack"][rng.randi() % 2], Vector3(sd * (X_STREET - 1.0), 0, qz), rng.randf() * 3.0, 1.5, 15.0)
			3: it.body_prop(P, "canvas_covered_merchant_cart", Vector3(sd * (X_STREET - 2.2), 0, qz), deg_to_rad(90.0), 2.2, 70.0)
			4: it.body_prop(P, ["woven_straw_basket_stack", "wicker_tall_hamper_basket"][rng.randi() % 2], Vector3(sd * (X_STREET - 1.2), 0, qz), rng.randf() * 3.0, 1.5, 6.0)
			5: it.jar(P, "ceramic_jar_amphora_quartet", Vector3(sd * (X_STREET - 1.2), 0, qz), rng.randf() * 3.0, 1.6)
			6: it.jar(P, ["terracotta_amphora_cluster", "ceramic_jar_amphora_quartet"][rng.randi() % 2], Vector3(sd * (X_STREET - 1.2), 0, qz), rng.randf() * 3.0, 1.4)
		qz += rng.randf_range(5.0, 9.0)

	var cloths := ["Fabric079", "Carpet002", "poly_wool_herringbone", "curly_teddy_checkered"]
	var k := 0
	var sz := z0 + 22.0
	while sz < z0 + L - 40.0:
		stall(Vector3(-2.6 if k % 2 == 0 else 2.6, 0, sz), deg_to_rad(90.0 if k % 2 == 0 else -90.0), cloths[k % 4])
		sz += 11.0
		k += 1

	var lz := z0 + 8.0
	while lz < z0 + L - 30.0:
		lamp_post(Vector3(-X_STREET + 0.4, 0, lz))
		lamp_post(Vector3(X_STREET - 0.4, 0, lz + 8.0))
		lz += 16.0

	var pc := Vector3(0, 0, z0 + L - 18)
	cyl(4.2, 0.9, pc + Vector3(0, 0.45, 0), "medieval_blocks_02", 0.4)
	cyl(3.5, 0.95, pc + Vector3(0, 0.5, 0), "stone_tiles_02", 0.4)
	prop("marble_octagonal_fountain", pc + Vector3(0, 0.9, 0), 0.0, 2.2)
	it.spray(P, pc + Vector3(0, 2.0, 0), 2.6)
	var wmesh := MeshInstance3D.new()
	var wd := CylinderMesh.new()
	wd.top_radius = 3.45
	wd.bottom_radius = 3.45
	wd.height = 0.02
	wd.radial_segments = 48
	wmesh.mesh = wd
	var wsh := load("res://shaders/water.gdshader")
	if wsh != null:
		var wm := ShaderMaterial.new()
		wm.shader = wsh
		wmesh.material_override = wm
	wmesh.position = pc + Vector3(0, 0.99, 0)
	P.add_child(wmesh)
	for a in range(8):
		var ang := a * TAU / 8.0
		prop("brass_pot_01", pc + Vector3(cos(ang) * 6.0, 0.0, sin(ang) * 6.0), ang, 2.0)

	for pz in range(int(z0) + 10, int(z0 + L) - 30, 9):
		prop("weed_plant_02", Vector3(-X_STREET + 1.2, 0.0, pz + 3.0), rng.randf() * 6.0, 1.3)
		prop("weed_plant_02", Vector3(X_STREET - 1.2, 0.0, pz + 7.0), rng.randf() * 6.0, 1.3)

	it.hero_place(P, 699, Vector3(0, 0, z0 + 6.0), 0.0, 1.9)
	it.hero_door(P, 675, 677, Vector3(0, 0, z0 + L - 3.0), PI, 1.0)
	it.hero_place(P, 674, pc + Vector3(0, 0, 0))
	for sd in [-1, 1]:
		it.hero_place(P, 739, pc + Vector3(sd * 9.0, 0, 0), deg_to_rad(90.0 * sd), 1.0)
		it.hero_place(P, 739, Vector3(sd * (X_STREET - 0.9), 0, z0 + 40.0), deg_to_rad(90.0 * -sd), 1.0)
	for hk in range(6):
		var ivz := z0 + 14.0 + hk * 20.0
		var sd2 := -1 if hk % 2 == 0 else 1
		var iv := it.hero_place(P, [665, 666, 670][hk % 3], Vector3(sd2 * (X_STREET + 0.35), 0, ivz), deg_to_rad(90.0 * -sd2), 1.0)
		if iv != null:
			it.sway(iv, 0.02, 1.4, Vector3(0, 0, 1))
	for hk in range(4):
		it.hero_place(P, 718, Vector3(0, 6.4, z0 + 20.0 + hk * 30.0), 0.0, 1.0)
	for pa in range(6):
		var pr := World.palm_node(rng.randf_range(6.0, 8.5))
		var pang := pa * TAU / 6.0 + 0.3
		pr.position = pc + Vector3(cos(pang) * 9.5, 0, sin(pang) * 9.5)
		P.add_child(pr)

	var hh := [775, 776, 777, 778, 779, 780, 781, 782, 783, 784, 785, 786, 787, 788, 789, 790, 791, 792, 793, 794]
	for sd3 in [-1, 1]:
		for q in range(8):
			var hz := z0 + 14.0 + q * 17.0
			var hn: int = hh[rng.randi_range(0, hh.size() - 1)]
			it.hero_place(P, hn, Vector3(sd3 * 40.0, 0, hz), deg_to_rad(-90.0 * sd3), 1.0)
	for wn in [826, 828, 830]:
		it.hero_place(P, wn, pc + Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14)), rng.randf() * TAU, 1.0)

	# استخدام نماذج Hero الحقيقية للأشجار والنخيل في الساحة
	for q5 in range(10):
		var tx := (-1 if q5 % 2 == 0 else 1) * rng.randf_range(24.0, 34.0)
		it.hero_place(P, [750, 751, 752, 754, 756][q5 % 5], Vector3(tx, 0, z0 + 12.0 + q5 * 13.0), rng.randf() * TAU, rng.randf_range(1.0, 1.4))
	for q6 in range(4):
		it.hero_place(P, [749, 753, 755, 758][q6], pc + Vector3(-12.0 + q6 * 8.0, 0, 8.0), rng.randf() * TAU, rng.randf_range(1.0, 1.35))

	for q8 in range(6):
		var sd6 := -1 if q8 % 2 == 0 else 1
		it.solid(P, [4502, 4504, 4502, 4503, 4501, 4503][q8], Vector3(sd6 * 58.0, 0, z0 + 20.0 + q8 * 22.0), rng.randf() * TAU, [2.6, 2.4, 2.8, 2.0, 3.0, 2.2][q8])
	for q9 in range(10):
		var sd7 := -1 if q9 % 2 == 0 else 1
		it.solid(P, [5176, 5177, 5178, 5176, 5177][q9 % 5], Vector3(sd7 * 4.6, 0, z0 + 22.0 + q9 * 9.5), rng.randf() * TAU, rng.randf_range(0.9, 1.3))
	var scr := [
		[5001, "مخطوطة: «حين تتوقف عقارب التروس، يبدأ العدّ التنازلي للظلام.»"],
		[5002, "مخطوطة: «ثلاث نبضات في قلب المولّد تفتح البوابة الكبرى.»"],
		[5003, "مخطوطة: «عند استواء الظلّ مع المئذنة الصامتة تظهر الساعة الصفر.»"]]
	for q10 in range(scr.size()):
		var sp := pc + Vector3(-7.0 + q10 * 7.0, 0.9, -5.0)
		it.hero_place(P, scr[q10][0], sp, 0.0, 1.4)
		it._entry(sp, 2.2, scr[q10][1], "اقرأ المخطوطة", func(): it.say(scr[q10][1]))
	it.hero_place(P, 4702, pc + Vector3(0, 0, -20.0), 0.0, 1.4)
