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
	# قماش مشدود بين نقطتين (a عالية عند الجدار، b أخفض عند عمود)
	var d := b - a
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.04, d.length())
	m.mesh = bm
	m.material_override = tint_mat(cloth, 0.8, col)
	m.position = (a + b) * 0.5
	m.look_at_from_position(m.position, b, Vector3.UP)
	m.rotate_object_local(Vector3.RIGHT, 0.0)
	P.add_child(m)
	it.sway(m, 0.03, 1.3, Vector3(1, 0, 0))

func rug_hang(pos: Vector3, rot: float, w: float, h: float, rug: String) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, 0.05)
	m.mesh = bm
	m.material_override = MatLib.mat(rug, 1.2)
	m.position = pos
	m.rotation.y = rot
	P.add_child(m)

func ivy(pos: Vector3, rot: float, w: float, h: float) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, 0.08)
	m.mesh = bm
	m.material_override = tint_mat("moss_01", 0.9, Color(0.35, 0.6, 0.25))
	m.position = pos
	m.rotation.y = rot
	P.add_child(m)

func mashrabiya(pos: Vector3, w: float, h: float, depth: float) -> void:
	# شرفة خشبية بارزة بشبك (روشان) — pos عند قاعدة مركز الواجهة، تبرز نحو +Z المحلي
	box(Vector3(w, h, depth), pos + Vector3(0, h * 0.5, depth * 0.5), "dark_wood", 0.7)
	for i in range(1, 6):
		box(Vector3(0.04, h * 0.8, 0.04), pos + Vector3(-w * 0.5 + i * w / 6.0, h * 0.5, depth + 0.02), "fine_grained_wood", 0.8, 0.0, false)
	for j in range(1, 5):
		box(Vector3(w * 0.9, 0.04, 0.04), pos + Vector3(0, j * h / 5.0, depth + 0.03), "fine_grained_wood", 0.8, 0.0, false)
	box(Vector3(w + 0.3, 0.12, depth + 0.3), pos + Vector3(0, h + 0.05, depth * 0.5), "dark_wood", 0.7, 0.0, false)

func tall_house(pos: Vector3, rot: float, w: float, d: float, floors: int, walls: String, roof_c: Color) -> void:
	# واجهة نحو +Z المحلي؛ طابق علوي بارز (jetty) + مشربيات + نوافذ مصاريع + سجاد معلق + عشب متسلق + سطح بحاجز
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	P.add_child(n)
	var old := P
	P = n
	var fh := 3.3
	var tw := 0.4
	var dx := rng.randf_range(-w * 0.22, w * 0.22)
	box(Vector3(w, fh, tw), Vector3(0, fh * 0.5, -d * 0.5 + tw * 0.5), walls, 0.4)
	box(Vector3(tw, fh, d), Vector3(-w * 0.5 + tw * 0.5, fh * 0.5, 0), walls, 0.4)
	box(Vector3(tw, fh, d), Vector3(w * 0.5 - tw * 0.5, fh * 0.5, 0), walls, 0.4)
	var lx := dx - 0.75
	var rx := dx + 0.75
	box(Vector3(lx + w * 0.5, fh, tw), Vector3((lx - w * 0.5) * 0.5, fh * 0.5, d * 0.5 - tw * 0.5), walls, 0.4)
	box(Vector3(w * 0.5 - rx, fh, tw), Vector3((rx + w * 0.5) * 0.5, fh * 0.5, d * 0.5 - tw * 0.5), walls, 0.4)
	box(Vector3(1.5, fh - 2.5, tw), Vector3(dx, 2.5 + (fh - 2.5) * 0.5, d * 0.5 - tw * 0.5), walls, 0.4)
	box(Vector3(w - tw * 2.0, 0.3, d - tw), Vector3(0, fh - 0.15, 0), "dark_wood", 0.6)
	box(Vector3(w - tw * 2.0, 0.1, d - tw), Vector3(0, 0.05, 0), "terracotta_floor_tiles", 0.5, 0.0, false)
	box(Vector3(w + 0.9, 0.5, d + 0.2), Vector3(0, 0.25, 0), "sandstone_blocks_05", 0.35, 0.0, false)
	it.door(n, Vector3(lx, 0.0, d * 0.5 - tw * 0.5 + 0.06), 0.0, 1.5, 2.5, "dark_wood")
	# داخل البيت: صندوق قابل للفتح + جرّة تنكسر + ضوء خافت أحيانًا
	if rng.randf() < 0.5:
		it.chest(n, Vector3(-w * 0.28, 0.1, -d * 0.5 + 0.8), 0.0)
	it.jar(n, "terracotta_amphora_cluster", Vector3(w * 0.3, 0.1, -d * 0.5 + 0.7), rng.randf() * 3.0, 1.3)
	if rng.randf() < 0.35:
		var ll := OmniLight3D.new()
		ll.position = Vector3(0, 2.6, 0)
		ll.light_color = Color(1.0, 0.8, 0.5)
		ll.light_energy = 1.3
		ll.omni_range = 6.0
		n.add_child(ll)
	for f in range(1, floors):
		var y0 := f * fh
		var ov := 0.7
		box(Vector3(w + 0.4, fh, d + ov), Vector3(0, y0 + fh * 0.5, ov * 0.5), walls if f % 2 == 0 else "damaged_plaster", 0.4)
		for bx in [-w * 0.35, 0.0, w * 0.35]:
			box(Vector3(0.22, 0.22, ov + 0.5), Vector3(bx, y0 - 0.1, d * 0.5 + 0.1), "dark_wood", 0.7, 0.0, false)  # كوابيل
		box(Vector3(w + 0.5, 0.3, d + ov + 0.1), Vector3(0, y0 + 0.05, ov * 0.5), "dark_wood", 0.7, 0.0, false)
		var fz := d * 0.5 + ov
		if rng.randf() < 0.65:
			mashrabiya(Vector3(rng.randf_range(-w * 0.2, w * 0.2), y0 + 0.7, fz), 2.2, 1.9, 0.55)
		for wx in [-w * 0.32, w * 0.32]:
			it.window(n, Vector3(wx, y0 + 1.75, fz + 0.03), 0.0, 0.95, 1.3)
	for wx2 in [-w * 0.32, w * 0.32]:
		it.window(n, Vector3(wx2, 1.7, d * 0.5 + 0.05), 0.0, 0.9, 1.2)
	var top := fh * floors
	box(Vector3(w + 0.7, 0.35, d + 0.7), Vector3(0, top + 0.17, 0.3 if floors > 1 else 0.0), "sandstone_blocks_05", 0.35, 0.0, false)
	for sx in [-1.0, 1.0]:
		box(Vector3(0.35, 0.9, d + 0.7), Vector3(sx * (w * 0.5 + 0.2), top + 0.8, 0.3 if floors > 1 else 0.0), walls, 0.4)
	box(Vector3(w + 0.7, 0.9, 0.35), Vector3(0, top + 0.8, -d * 0.5 - 0.1), walls, 0.4)
	box(Vector3(w + 0.7, 0.9, 0.35), Vector3(0, top + 0.8, d * 0.5 + (0.9 if floors > 1 else 0.2)), walls, 0.4)
	# تنويع الأسقف: قبة / سقف مائل بالقرميد / غرفة سطح مع عريشة / سطح عادي
	var rs := rng.randi() % 4
	var rc := Vector3(0, top + 0.95, 0.3 if floors > 1 else 0.0)
	if rs == 1:
		var dm := it.hero_place(P, [661, 663, 657][rng.randi() % 3], rc, 0.0, minf(w, d) * 0.85 / 6.4)
		if dm != null:
			MirageLook.retexture(dm)
	elif rs == 2:
		var pm := MeshInstance3D.new()
		var prm := PrismMesh.new()
		prm.size = Vector3(w + 0.6, 2.0 + w * 0.12, d + 0.6)
		pm.mesh = prm
		pm.material_override = MatLib.mat("roof_tiles", 0.4)
		pm.position = rc + Vector3(0, prm.size.y * 0.5, 0)
		P.add_child(pm)
	elif rs == 3:
		box(Vector3(w * 0.4, 2.4, d * 0.4), rc + Vector3(-w * 0.2, 1.2, -d * 0.2), walls, 0.4)
		prop("courtyard_pergola_arbor", rc + Vector3(w * 0.2, 0, d * 0.15), 0.0, 1.2)
	# سجاد معلق + عشب متسلق على الواجهة
	var fz2 := d * 0.5 + (0.75 if floors > 1 else 0.05)
	var rugs := ["Carpet002", "Fabric079", "poly_wool_herringbone"]
	if rng.randf() < 0.7:
		rug_hang(Vector3(rng.randf_range(-w * 0.3, w * 0.3), fh * 0.7 + (fh if floors > 1 else 0.0), fz2 + 0.05), 0.0, 1.0, 1.9, rugs[rng.randi() % 3])
	if rng.randf() < 0.6:
		ivy(Vector3(rng.randf_range(-w * 0.4, w * 0.4), 2.2, d * 0.5 + 0.08), 0.0, rng.randf_range(1.2, 2.4), rng.randf_range(2.0, 4.0))
	# سطح: جرار ونبات
	prop("brass_pot_01", Vector3(rng.randf_range(-w * 0.3, w * 0.3), top + 0.35, 0.0), rng.randf() * 6.0, 1.5)
	# نماذج assestsii على الواجهة: مظلة محل، جرار، سلال، فانوس جداري، نسيج معلق
	var fzg := d * 0.5
	if rng.randf() < 0.8:
		prop(["cantilever_street_shop_awning", "scalloped_edge_cafe_terrace_awning", "wall_mounted_bracket_cloth_awning"][rng.randi() % 3], Vector3(rng.randf_range(-w * 0.3, w * 0.3), 0.0, fzg + 0.55), 0.0, 2.0)
	prop(["terracotta_amphora_cluster", "ceramic_jar_amphora_quartet"][rng.randi() % 2], Vector3(w * 0.38, 0.0, fzg + 0.7), rng.randf() * 3.0, 1.2)
	prop(["woven_straw_basket_stack", "wicker_tall_hamper_basket", "straw_baskets_nested_four_set"][rng.randi() % 3], Vector3(-w * 0.38, 0.0, fzg + 0.6), rng.randf() * 3.0, 1.3)
	prop("wrought_iron_wall_lantern_bracket", Vector3(1.4, 1.8, fzg), 0.0, 1.0)
	if floors > 1 and rng.randf() < 0.6:
		prop("draped_tapestry_wall_banner", Vector3(-w * 0.2, fh + 1.0, d * 0.5 + 0.8), 0.0, 1.8)
	P = old

func stall(pos: Vector3, rot: float, cloth: String) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	P.add_child(n)
	var old := P
	P = n
	for sx in [-1.6, 1.6]:
		for sz in [-1.1, 1.1]:
			box(Vector3(0.14, 2.6 if sz < 0 else 2.2, 0.14), Vector3(sx, 1.3 if sz < 0 else 1.1, sz), "dark_wood", 0.8, 0.0, false)
	var cv := box(Vector3(3.9, 0.06, 2.8), Vector3(0, 2.5, 0), cloth, 0.7, 0.0, false)
	cv.rotation.x = deg_to_rad(8.0)
	box(Vector3(3.0, 0.08, 1.0), Vector3(0, 0.92, 0.3), "wood_planks_dirt", 0.6)
	for lx in [-1.4, 1.4]:
		for lz in [-0.1, 0.7]:
			box(Vector3(0.1, 0.9, 0.1), Vector3(lx, 0.45, lz), "dark_wood", 0.8, 0.0, false)
	box(Vector3(2.9, 0.5, 0.04), Vector3(0, 0.62, 0.78), cloth, 0.7, 0.0, false)
	box(Vector3(2.8, 0.06, 0.9), Vector3(0, 0.3, 0.3), "wood_planks_dirt", 0.6, 0.0, false)
	prop("canvas_market_tent_canopy", Vector3(0, 0.0, 0), 0.0, 2.0)
	prop("brass_pot_01", Vector3(-0.8, 0.9, 0.3), 0.0, 1.4)
	prop("brass_pot_01", Vector3(0.6, 0.9, 0.3), 1.0, 1.1)
	prop("wooden_crate_01", Vector3(1.9, 0.0, 1.5), 0.5)
	P = old

func tower(pos: Vector3, r: float, h: float, mat: String) -> void:
	cyl(r, h, pos + Vector3(0, h * 0.5, 0), mat, 0.35)
	cyl(r + 0.35, 0.5, pos + Vector3(0, h + 0.1, 0), mat, 0.35)
	# مرصد خشبي: أعمدة + سقف هرمي + حاجز
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(Vector3(0.18, 2.4, 0.18), pos + Vector3(sx * r * 0.7, h + 1.5, sz * r * 0.7), "dark_wood", 0.7, 0.0, false)
	box(Vector3(r * 2.0, 0.7, 0.1), pos + Vector3(0, h + 0.7, r * 0.75), "fine_grained_wood", 0.8, 0.0, false)
	box(Vector3(r * 2.0, 0.7, 0.1), pos + Vector3(0, h + 0.7, -r * 0.75), "fine_grained_wood", 0.8, 0.0, false)
	var rf := cyl(r + 0.9, 1.9, pos + Vector3(0, h + 3.4, 0), "dark_wood", 0.5, 0.0)
	rf.rotation.y = deg_to_rad(45.0)
	(rf.mesh as CylinderMesh).radial_segments = 4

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
	it.lantern(P, "bronze_lantern_column_plaza", pos, 1.9, 3.6)

# مظلة السوق العملاقة: أقمشة مرتخية بين الجدران مع حبال وفوانيس (بلا مكعبات)
func canopy(z0: float, L: float) -> void:
	var cols := [Color(0.62, 0.12, 0.10), Color(0.80, 0.55, 0.16), Color(0.12, 0.22, 0.42), Color(0.55, 0.40, 0.22)]
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.30, 0.20, 0.12)
	rope.roughness = 0.95
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.7, 0.3)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.55, 0.15)
	glow.emission_energy_multiplier = 3.0
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.75, 0.55, 0.18)
	gold.metallic = 0.8
	gold.roughness = 0.35
	var xw := X_STREET - 0.2
	var zc := z0 + 34.0
	var bay := 0
	if Interact.hero(5691) != null:
		# مظلات المستخدم الاحترافية (مقعّرة قليلًا ومتحركة): تغطي الشارع بتناوب النماذج
		var ids := [5691, 5692, 5694, 5693, 5697, 5695, 5692, 5694]
		var wd := {5691: 10.72, 5692: 9.02, 5693: 12.62, 5694: 9.4, 5695: 10.2, 5696: 14.0, 5697: 11.0}
		var dp := {5691: 13.94, 5692: 12.47, 5693: 15.96, 5694: 12.5, 5695: 13.2, 5696: 16.0, 5697: 14.0}
		var zz := z0 + 40.0
		var k := 0
		while zz < z0 + L - 52.0:
			var id: int = ids[k % ids.size()]
			var sc := minf(1.0, (2.0 * xw - 0.2) / float(wd[id]))
			var n: Node3D = it.hero_place(P, id, Vector3(0.0, 6.9, zz), 0.0, sc)
			if n != null:
				for a in n.find_children("*", "AnimationPlayer", true, false):
					var ap := a as AnimationPlayer
					var al := ap.get_animation_list()
					if al.size() > 0:
						var an0 := ap.get_animation(al[0])
						if an0 != null:
							an0.loop_mode = Animation.LOOP_LINEAR
						ap.play(al[0])
			zz += float(dp[id]) * sc * 0.96
			k += 1
		# تناسق مع المباني: عارضتان جانبيتان تربطان المظلات بالواجهات + حبال عرضية بفوانيس وأعلام ملوّنة
		var zs := z0 + 40.0
		var ze := zz
		for sd in [-1.0, 1.0]:
			box(Vector3(0.28, 0.32, ze - zs), Vector3(sd * (xw - 0.1), 7.0, (zs + ze) * 0.5), "dark_wood", 0.6, 0.0, false)
		var tz := zs + 2.0
		var ci := 0
		while tz < ze - 1.0:
			box(Vector3(2.0 * xw - 0.3, 0.05, 0.05), Vector3(0.0, 6.55, tz), "dark_wood", 0.6, 0.0, false)
			for lx in [-0.55, 0.0, 0.55]:
				var lp := Vector3(lx * xw, 5.95, tz)
				box(Vector3(0.02, 0.6, 0.02), lp + Vector3(0, 0.3, 0), "dark_wood", 0.6, 0.0, false)
				sph(0.17, lp, glow, Vector3(1, 1.35, 1))
			var fm := tint_mat("Fabric079", 1.0, cols[ci % cols.size()])
			for fx in [-0.8, -0.3, 0.3, 0.8]:
				var fl := box(Vector3(0.3, 0.5, 0.02), Vector3(fx * xw, 6.2, tz + 2.0), "Fabric079", 0.5, 0.0, false)
				fl.material_override = fm
			ci += 1
			tz += 4.0
		return
	while zc < z0 + L - 46.0:
		var y0 := 8.4 + 0.5 * sin(bay * 1.7)
		var bw := 7.5
		var col: Color = cols[bay % cols.size()]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 14
		var nz := 6
		for iz in nz:
			for ix in nx:
				for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
					var u: float = float(ix + q[0]) / nx
					var v: float = float(iz + q[1]) / nz
					var x: float = lerp(-xw, xw, u)
					var sag: float = -2.1 * (1.0 - pow(2.0 * u - 1.0, 2.0)) - 0.25 * sin(v * PI)
					var wav: float = 0.12 * sin(u * 16.0 + bay) * sin(v * PI)
					st.set_uv(Vector2(u * 6.0, v * 2.0))
					st.add_vertex(Vector3(x, y0 + sag + wav, zc + (v - 0.5) * bw))
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var cm := StandardMaterial3D.new()
		cm.albedo_color = col
		cm.roughness = 0.92
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED
		cm.emission_enabled = true
		cm.emission = col * 0.08
		mi.material_override = cm
		P.add_child(mi)
		# حبال الشدّ على الحافتين
		for zs in [-0.5, 0.5]:
			var prev := Vector3(-xw, y0, zc + zs * bw)
			for k in range(1, 13):
				var u2: float = float(k) / 12.0
				var cur := Vector3(lerp(-xw, xw, u2), y0 - 2.1 * (1.0 - pow(2.0 * u2 - 1.0, 2.0)) - 0.12, zc + zs * bw)
				var seg := MeshInstance3D.new()
				var cy := CylinderMesh.new()
				cy.top_radius = 0.035
				cy.bottom_radius = 0.035
				cy.height = prev.distance_to(cur)
				cy.radial_segments = 5
				seg.mesh = cy
				seg.material_override = rope
				P.add_child(seg)
				seg.look_at_from_position((prev + cur) * 0.5, cur, Vector3.UP)
				seg.rotate_object_local(Vector3.RIGHT, PI * 0.5)
				prev = cur
		# فوانيس معلّقة بسلاسل ذهبية
		for lx in [-3.2, 0.0, 3.2]:
			var u3: float = (lx / xw + 1.0) * 0.5
			var yt: float = y0 - 2.1 * (1.0 - pow(2.0 * u3 - 1.0, 2.0)) - 0.3
			var ch := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.02
			cc.bottom_radius = 0.02
			cc.height = 1.1
			ch.mesh = cc
			ch.material_override = gold
			ch.position = Vector3(lx, yt - 0.55, zc)
			P.add_child(ch)
			var lm := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.28
			sp.height = 0.62
			lm.mesh = sp
			lm.material_override = glow
			lm.position = Vector3(lx, yt - 1.35, zc)
			P.add_child(lm)
			var cap := MeshInstance3D.new()
			var cp := CylinderMesh.new()
			cp.top_radius = 0.04
			cp.bottom_radius = 0.2
			cp.height = 0.22
			cap.mesh = cp
			cap.material_override = gold
			cap.position = Vector3(lx, yt - 1.02, zc)
			P.add_child(cap)
			if (bay + int(lx)) % 2 == 0:
				var ol := OmniLight3D.new()
				ol.light_color = Color(1.0, 0.66, 0.30)
				ol.light_energy = 1.6
				ol.omni_range = 9.0
				ol.shadow_enabled = false
				ol.position = Vector3(lx, yt - 1.5, zc)
				P.add_child(ol)
		bay += 1
		zc += 9.0 + (7.0 if bay % 4 == 0 else 0.0)

func build(parent: Node3D, z0: float, seed_v := 7) -> void:
	P = parent
	it.host = host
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
		# قماش مشدود فوق الشارع من الجدار إلى عمود
		if i % 2 == 0:
			awning(Vector3(-X_STREET + 0.2, 5.2, z + 1.0), Vector3(-1.5, 3.4, z + 1.0), 3.2, "Fabric079", [Color(0.7, 0.2, 0.2), Color(0.2, 0.35, 0.6), Color(0.85, 0.75, 0.5)][i % 3])
		z += maxf(w, w2) + rng.randf_range(2.0, 4.0)
		i += 1
	# قش وبراميل وأكياس وعربات على جوانب الشارع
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
	# نباتات في جرار على الأرصفة
	for pz in range(int(z0) + 10, int(z0 + L) - 30, 9):
		prop("weed_plant_02", Vector3(-X_STREET + 1.2, 0.0, pz + 3.0), rng.randf() * 6.0, 1.3)
		prop("weed_plant_02", Vector3(X_STREET - 1.2, 0.0, pz + 7.0), rng.randf() * 6.0, 1.3)
	# ---- عناصر hero (assets5566) ----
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
	# صفوف خلفية من بيوت hero متنوعة + آبار + قباب (assetsiii)
	var hh := [775, 776, 777, 778, 779, 780, 781, 782, 783, 784, 785, 786, 787, 788, 789, 790, 791, 792, 793, 794]
	for sd3 in [-1, 1]:
		for q in range(8):
			var hz := z0 + 14.0 + q * 17.0
			var hn: int = hh[rng.randi_range(0, hh.size() - 1)]
			it.hero_place(P, hn, Vector3(sd3 * 40.0, 0, hz), deg_to_rad(-90.0 * sd3), 1.0)
	for wn in [826, 828, 830]:
		it.hero_place(P, wn, pc + Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14)), rng.randf() * TAU, 1.0)
	# assets500: سوق بأقواس (سوق/قوس/قبو) حول الساحة + أحواض نباتات + عرائش + أشجار ظل
	for q5 in range(10):
		var tx := (-1 if q5 % 2 == 0 else 1) * rng.randf_range(24.0, 34.0)
		it.hero_place(P, 2601 + (q5 * 3) % 10, Vector3(tx, 0, z0 + 12.0 + q5 * 13.0), rng.randf() * TAU, rng.randf_range(2.6, 3.8))
	for q6 in range(4):
		it.hero_place(P, [2501, 2505, 2506, 2509][q6], pc + Vector3(-12.0 + q6 * 8.0, 0, 8.0), rng.randf() * TAU, rng.randf_range(3.6, 4.6))
	# assets500 (دفعة 2): مآذن/قباب في الأفق، فخّار بمصادمة، مخطوطات تفاعلية، نافورة ثانوية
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
	# آلات سكّان المدينة وزعيم جانبي (حزم الآلات)
	var RES := "res://assets/machines/residents/"
	# سكان إضافيون: آلات الحي تتجوّل في الشارع والساحة (حزمة Residents)
	var res_names := ["Resident_02", "Resident_05", "Resident_06", "Resident_07", "Resident_09", "Resident_12"]
	var res_lines := [
		["مقيم: الغبار يتراكم على مستشعراتي منذ الأمس.", "مقيم: السوق أهدأ من المعتاد قبل ساعة الصفر."],
		["مقيم: شحنت طاقتي من فانوس الساحة، فاحذر انقطاعه.", "مقيم: من يرتقي الأسطح يرى ما لا نراه."],
		["مقيم: سمعت أن بابًا قديمًا تحت الساحة بدأ يهتز.", "مقيم: لا تثق بكل فانوس مطفأ."],
		["مقيم: الحارس عند الخزنة لا ينام ولا يتكلم كثيرًا.", "مقيم: ترسي يصدر صريرًا، فهل عندك زيت؟"]]
	var res_files := DirAccess.get_files_at("res://assets/machines/residents")
	for ri in range(res_names.size()):
		var rf := ""
		for fn in res_files:
			if fn.begins_with(res_names[ri]) and fn.ends_with(".glb"):
				rf = fn
				break
		if rf == "":
			continue
		var rsd := -1 if ri % 2 == 0 else 1
		var rz := z0 + 18.0 + ri * 9.5
		it.machine_npc(P, RES + rf, Vector3(rsd * 2.4, 0.0, rz), [Vector3(rsd * 2.4, 0.0, rz + rng.randf_range(14.0, 26.0))], rng.randf_range(0.9, 1.7), 0.5, "كلّم المقيم", res_lines[ri % res_lines.size()])
	it.machine_npc(P, RES + "Resident_01_Recon_Scout.glb", Vector3(-3.0, 0.0, z0 + 25.0), [Vector3(-3.0, 0.0, z0 + 110.0)], 2.2, 0.55, "حيّي الكشّاف", ["كشّاف: ضوئي يرصد ترددات غريبة قرب البرج القديم.", "كشّاف: احذر حفر التفريغ، فتروسك قد تعلق هنا طويلًا."])
	it.machine_npc(P, RES + "Resident_03_Siege_Loader.glb", Vector3(3.0, 0.0, z0 + 60.0), [Vector3(3.0, 0.0, z0 + 20.0)], 1.5, 0.5, "حدّث الحمّال", ["حمّال: حمولتي أثقل من المعتاد، وطاقة الزيت تكاد تنفد.", "حمّال: الطرق مسدودة بالركام، فابحث عن مسار عبر السطوح."])
	it.machine_npc(P, RES + "Resident_04_Field_Mechanic.glb", pc + Vector3(7.0, 0.0, 4.0), [], 1.0, 0.55, "كلّم الميكانيكي", ["ميكانيكي: التآكل يلتهم مفاصل السوق، هل جلبت مسامير صلب؟", "ميكانيكي: زيت التشغيل شحيح، فلا تهدر طاقتك بالركض."])
	it.machine_npc(P, "res://assets/machines/bosses_pro/ProBoss_01_Relic_Vault_Enforcer_V1.glb", Vector3(0.0, 0.0, z0 + L - 14.0), [], 1.0, 0.7, "تفحّص زعيم الخزنة", ["حارس الخزنة: ساعة الصفر تقترب، والأبواب المغلقة لن تبقى كذلك.", "حارس الخزنة: كلمة السر محفورة على جدار الذاكرة المحترقة."])
	canopy(z0, L)
	# سكان المدينة الأساسية: حشد كثيف في الشارع والساحة (يُنشأ قرب اللاعب فقط)
	Crowd.add(P, Vector3(0, 0, z0 + L * 0.5), 4.2, 70, 101, L * 0.5 - 12.0)
	Crowd.add(P, Vector3(0, 0, z0 + L - 18.0), 11.0, 55, 102)
	# باعة السوق: يبيعون بقطع الغيار (الميزات تُسجَّل في Interact.perks)
	var VR := "res://assets/machines/residents/"
	it.vendor(P, VR + "Resident_04_Field_Mechanic.glb", Vector3(-4.2, 0.0, z0 + 33.0), deg_to_rad(90.0), 0.55, "تاجر القطع", "تاجر: قطع غيار نادرة، بأسعار عادلة.", [["زيت طاقة معتّق", 2, "oil", "تدفقت الطاقة في مفاصلك."], ["مصباح فوّاح", 4, "lamp", "أضاء دربك في الأزقة المظلمة."], ["حبل تسلّق", 6, "rope", "صار السطح في متناولك."]], "parts")
	it.vendor(P, VR + "Resident_01_Recon_Scout.glb", Vector3(4.2, 0.0, z0 + 66.0), deg_to_rad(-90.0), 0.55, "بائع الخرائط", "بائع الخرائط: أرسم لك الحي بلا خطأ.", [["خريطة الحي", 3, "map", "ظهرت معالم الحي في ذاكرتك."], ["بوصلة الكنز", 5, "compass", "تشير نحو أقرب صندوق."]], "maps")
	it.vendor(P, VR + "Resident_03_Siege_Loader.glb", Vector3(-4.2, 0.0, z0 + 99.0), deg_to_rad(90.0), 0.5, "تاجر الدروع", "تاجر الدروع: صفائح مصقولة تصمد أمام الصدأ.", [["صفيحة درع", 5, "armor", "تصلّب هيكلك."], ["مفتاح الخزنة", 8, "vaultkey", "قد يفتح باب الحارس."]], "armor")
	# غبار جوي على امتداد الشارع
	it.dust(P, Vector3(0, 3.5, z0 + L * 0.5), Vector3(9, 3.5, L * 0.5), 300)
