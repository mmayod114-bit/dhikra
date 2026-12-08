extends RefCounted
class_name Quarter
# توسعة «السوق الجنوبي»: أرض كبيرة + شارع مرصوف + بيوت متنوعة + أكشاك بأقمشة + سور وأبراج + نافورة + فوانيس.
# كل شيء من خامات/نماذج Poly Haven عبر MatLib. الأرض ليست أرضًا عائمة: بلاطة كبيرة بتصادم.

var P: Node3D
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

func prop(nm: String, pos: Vector3, rot := 0.0, sc := 1.0) -> void:
	var ps := MatLib.model(nm)
	if ps == null:
		return
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation.y = rot
	n.scale = Vector3.ONE * sc
	P.add_child(n)

func house(pos: Vector3, rot: float, w: float, d: float, h: float, walls: String, roof: String, detail: bool) -> void:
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

func stall(pos: Vector3, rot: float, cloth: String) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	P.add_child(n)
	var old := P
	P = n
	for sx in [-1.6, 1.6]:
		for sz in [-1.1, 1.1]:
			box(Vector3(0.14, 2.6 if sz < 0 else 2.2, 0.14), Vector3(sx, 1.3 if sz < 0 else 1.1, sz), "fine_grained_wood", 0.8, 0.0, false)
	var cv := box(Vector3(3.9, 0.06, 2.8), Vector3(0, 2.5, 0), cloth, 0.7, 0.0, false)
	cv.rotation.x = deg_to_rad(8.0)
	box(Vector3(3.0, 0.9, 1.0), Vector3(0, 0.45, 0.3), "wood_planks_dirt", 0.6)
	prop("brass_pot_01", Vector3(-0.8, 0.9, 0.3), 0.0, 1.4)
	prop("brass_pot_01", Vector3(0.6, 0.9, 0.3), 1.0, 1.1)
	prop("wooden_crate_01", Vector3(1.9, 0.0, 1.5), 0.5)
	P = old

func tower(pos: Vector3, r: float, h: float, mat: String) -> void:
	cyl(r, h, pos + Vector3(0, h * 0.5, 0), mat, 0.35)
	cyl(r + 0.35, 0.5, pos + Vector3(0, h + 0.1, 0), mat, 0.35)
	cyl(r + 0.9, 1.7, pos + Vector3(0, h + 1.1, 0), "roof_tiles", 0.5, 0.0)

func wall_run(a: Vector3, b: Vector3, h: float, t: float, mat: String) -> void:
	var dir := b - a
	var len := dir.length()
	var mid := (a + b) * 0.5
	var ang := atan2(dir.x, dir.z)
	box(Vector3(t, h, len), mid + Vector3(0, h * 0.5, 0), mat, 0.35, ang)
	# شرفات (merlons)
	var n := int(len / 2.2)
	for i in range(n):
		var q := a + dir * ((i + 0.5) / n)
		box(Vector3(t + 0.1, 0.8, 1.0), q + Vector3(0, h + 0.4, 0), mat, 0.35, ang, false)

func lamp_post(pos: Vector3) -> void:
	box(Vector3(0.18, 3.6, 0.18), pos + Vector3(0, 1.8, 0), "dark_wood", 0.6)
	box(Vector3(0.9, 0.12, 0.12), pos + Vector3(0.4, 3.5, 0), "dark_wood", 0.6, 0.0, false)
	prop("vintage_oil_lamp", pos + Vector3(0.8, 3.0, 0), 0.0, 1.3)

func build(parent: Node3D, z0: float, seed_v := 7) -> void:
	P = parent
	rng.seed = seed_v
	var L := 150.0   # طول الحي (z0 → z0+L)
	var Wd := 110.0
	var zc := z0 + L * 0.5
	# أرض كبيرة بتصادم + شارع رئيسي مرصوف + ساحة
	box(Vector3(Wd, 0.3, L), Vector3(0, -0.15, zc), "rocky_gravel", 0.25)
	box(Vector3(2 * X_STREET, 0.08, L), Vector3(0, 0.02, zc), "medieval_blocks_02", 0.35, 0.0, false)
	box(Vector3(30, 0.1, 30), Vector3(0, 0.03, z0 + L - 18), "concrete_tiles", 0.3, 0.0, false)
	# سور وأبراج
	var hw := Wd * 0.5 - 2.0
	var ze := z0 + L - 2.0
	wall_run(Vector3(-hw, 0, z0 + 2), Vector3(-hw, 0, ze), 7.0, 1.4, "sandstone_blocks_05")
	wall_run(Vector3(hw, 0, z0 + 2), Vector3(hw, 0, ze), 7.0, 1.4, "sandstone_blocks_05")
	wall_run(Vector3(-hw, 0, ze), Vector3(-9, 0, ze), 7.0, 1.4, "sandstone_blocks_05")
	wall_run(Vector3(9, 0, ze), Vector3(hw, 0, ze), 7.0, 1.4, "sandstone_blocks_05")
	for c in [Vector3(-hw, 0, z0 + 2), Vector3(hw, 0, z0 + 2), Vector3(-hw, 0, ze), Vector3(hw, 0, ze), Vector3(-9, 0, ze), Vector3(9, 0, ze), Vector3(-hw, 0, zc), Vector3(hw, 0, zc)]:
		tower(c, 2.6, 9.0, "sandstone_blocks_05")
	# قوس البوابة الجنوبية بين البرجين (عتبة علوية)
	box(Vector3(18, 3.0, 1.6), Vector3(0, 8.0, ze), "sandstone_blocks_05", 0.35)
	box(Vector3(2.0, 6.5, 1.6), Vector3(-8.0, 3.25, ze), "sandstone_blocks_05", 0.35)
	box(Vector3(2.0, 6.5, 1.6), Vector3(8.0, 3.25, ze), "sandstone_blocks_05", 0.35)
	# بيوت على الجانبين: واجهاتها نحو الشارع
	var walls := ["sandstone_cracks", "damaged_plaster", "sandstone_blocks_05", "castle_brick_01"]
	var roofs := ["ceramic_roof_01", "roof_tiles", "roof_slates_02", "concrete_tiles"]
	var z := z0 + 12.0
	var i := 0
	while z < z0 + L - 34.0:
		var w := rng.randf_range(8.0, 11.0)
		var d := rng.randf_range(8.0, 11.0)
		var h := rng.randf_range(3.6, 6.8)
		house(Vector3(-(X_STREET + 2.4 + d * 0.5), 0.0, z), deg_to_rad(90.0), w, d, h, walls[i % 4], roofs[(i + 1) % 4], i == 1)
		var w2 := rng.randf_range(8.0, 11.0)
		var d2 := rng.randf_range(8.0, 11.0)
		var h2 := rng.randf_range(3.6, 6.8)
		house(Vector3(X_STREET + 2.4 + d2 * 0.5, 0.0, z + 5.0), deg_to_rad(-90.0), w2, d2, h2, walls[(i + 2) % 4], roofs[(i + 3) % 4], i == 2)
		z += maxf(w, w2) + rng.randf_range(3.0, 6.0)
		i += 1
	# أكشاك السوق في وسط الشارع بالتناوب + أقمشة ملونة
	var cloths := ["Fabric079", "Carpet002", "poly_wool_herringbone", "curly_teddy_checkered"]
	var k := 0
	var sz := z0 + 22.0
	while sz < z0 + L - 40.0:
		stall(Vector3(-2.6 if k % 2 == 0 else 2.6, 0, sz), deg_to_rad(90.0 if k % 2 == 0 else -90.0), cloths[k % 4])
		sz += 11.0
		k += 1
	# فوانيس على جانبي الشارع
	var lz := z0 + 8.0
	while lz < z0 + L - 30.0:
		lamp_post(Vector3(-X_STREET + 0.4, 0, lz))
		lamp_post(Vector3(X_STREET - 0.4, 0, lz + 8.0))
		lz += 16.0
	# ساحة نهائية: بئر/نافورة دائرية + جرار
	var pc := Vector3(0, 0, z0 + L - 18)
	cyl(4.2, 0.9, pc + Vector3(0, 0.45, 0), "medieval_blocks_02", 0.4)
	cyl(3.5, 0.95, pc + Vector3(0, 0.5, 0), "stone_tiles_02", 0.4)
	cyl(0.6, 3.0, pc + Vector3(0, 1.5, 0), "sandstone_blocks_05", 0.4)
	for a in range(8):
		var ang := a * TAU / 8.0
		prop("brass_pot_01", pc + Vector3(cos(ang) * 6.0, 0.0, sin(ang) * 6.0), ang, 2.0)
	# نباتات في جرار على الأرصفة
	for pz in range(int(z0) + 10, int(z0 + L) - 30, 9):
		prop("weed_plant_02", Vector3(-X_STREET + 1.2, 0.0, pz + 3.0), rng.randf() * 6.0, 1.3)
		prop("weed_plant_02", Vector3(X_STREET - 1.2, 0.0, pz + 7.0), rng.randf() * 6.0, 1.3)
