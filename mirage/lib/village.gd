extends RefCounted
class_name Village
# عالم مفتوح: قرى ومساكن خارج الحي، تربطها طرق ترابية. كل قرية: أرض بتصادم، بيوت بحلقة، بئر، أكشاك، أشجار، سكان آلات، ولافتة باسم القرية.

const SITES := [
	["قرية الواحة", Vector3(70, 0, 335), 11, 21, 28, "oasis"],
	["قرية الحجّارين", Vector3(-115, 0, 410), 9, 33, 26, "quarry"],
	["مخفر الكثبان", Vector3(115, 0, 505), 7, 47, 25, "outpost"],
	["بلدة الأحجار", Vector3(-40, 0, 640), 18, 59, 56, "town"],
]

static func build_all(root: Node3D, host: Node, inter: Array) -> void:
	var prev := Vector3(0, 0, 238)
	for s in SITES:
		var q := Quarter.new()
		q.P = root
		q.host = host
		var c: Vector3 = s[1]
		_road(q, prev, c)
		_village(q, s[0], c, int(s[2]), int(s[3]), int(s[4]), String(s[5]))
		inter.append_array(q.it.inters)
		prev = c

static func _road(q: Quarter, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var n := int(d.length() / 14.0) + 1
	var yaw := atan2(d.x, d.z)
	for i in n:
		var t := (float(i) + 0.5) / float(n)
		var p := a.lerp(b, t)
		q.box(Vector3(5.0, 0.1, d.length() / n + 1.0), Vector3(p.x, 0.03, p.z), "rocky_gravel", 0.3, yaw, false)

static func _village(q: Quarter, nm: String, c: Vector3, nh: int, sd: int, pop: int, place: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var roofs := ["ceramic_roof_01", "roof_tiles", "roof_slates_02"]
	var walls := ["sandstone_cracks", "damaged_plaster", "sandstone_blocks_05", "castle_brick_01"]
	var R := 22.0 if nh < 15 else 30.0
	# أرض القرية بتصادم
	q.box(Vector3(2.0 * R + 26.0, 0.6, 2.0 * R + 26.0), c + Vector3(0, -0.3, 0), "Ground083", 0.12)
	# ساحة مرصوفة وبئر
	q.cyl(7.5, 0.16, c + Vector3(0, 0.07, 0), "cobblestone_floor_01", 0.5)
	q.prop("marble_octagonal_fountain", c + Vector3(0, 0.1, 0), 0.0, 1.5)
	q.it.spray(q.P, c + Vector3(0, 1.3, 0), 1.6)
	# بيوت بحلقة مواجهة للساحة، مع مدخل فارغ نحو الطريق (زاوية 270° تقريبًا)
	for i in nh:
		var a := TAU * float(i) / float(nh) + 0.3
		if absf(wrapf(a - PI * 1.5, -PI, PI)) < 0.38:
			continue
		var r := R + rng.randf_range(-3.0, 4.0)
		var p := c + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var yaw := atan2(-cos(a), -sin(a))
		var w := rng.randf_range(6.0, 10.0)
		var d := rng.randf_range(6.0, 9.0)
		if i % 4 == 1:
			q.tall_house(p, yaw, w, d, 2 + (rng.randi() % 2), walls[i % 4], Color.WHITE)
		else:
			q.house(p, yaw, w, d, rng.randf_range(3.4, 4.2), walls[i % 4], roofs[i % 3], false)
		# بستان/حوش خلف البيت
		var bp := c + Vector3(cos(a) * (r + 9.0), 0.0, sin(a) * (r + 9.0))
		q.it.solid(q.P, 2601 + (rng.randi() % 10), bp, rng.randf() * TAU, rng.randf_range(0.9, 1.3))
		q.hay(c + Vector3(cos(a) * (r - 6.0), 0.0, sin(a) * (r - 6.0)) + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), rng.randf_range(0.8, 1.2))
	# أكشاك وعربات وبراميل على أطراف الساحة
	var cloths := ["Fabric079", "Carpet002", "poly_wool_herringbone"]
	for k in 3:
		var ang := 0.6 + k * 2.0
		q.stall(c + Vector3(cos(ang) * 11.0, 0.0, sin(ang) * 11.0), ang + PI * 0.5, cloths[k % 3])
	q.cart(c + Vector3(-9.0, 0.0, 6.0), 0.9)
	q.barrel(c + Vector3(8.0, 0.0, -7.0))
	q.barrel(c + Vector3(8.8, 0.0, -6.2))
	q.sack(c + Vector3(-8.0, 0.0, -8.0))
	for k in 4:
		var la := k * TAU / 4.0 + 0.8
		q.lamp_post(c + Vector3(cos(la) * 7.2, 0.0, sin(la) * 7.2))
	# نخيل ونباتات بين البيوت
	for k in 6:
		var pa := rng.randf() * TAU
		q.it.solid(q.P, 2501 + (rng.randi() % 4), c + Vector3(cos(pa) * rng.randf_range(30.0, 36.0), 0, sin(pa) * rng.randf_range(30.0, 36.0)), rng.randf() * TAU, rng.randf_range(1.0, 1.4))
	# لافتة باسم القرية عند مدخلها
	var lb := Label3D.new()
	lb.text = nm
	lb.font_size = 96
	lb.pixel_size = 0.012
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = Color(1.0, 0.86, 0.55)
	lb.outline_size = 14
	lb.position = c + Vector3(0, 5.2, -R - 4.0)
	q.P.add_child(lb)
	# سكان آلات يتجولون
	var RES := "res://assets/machines/residents/"
	var files := ["Resident_02", "Resident_05", "Resident_06", "Resident_07", "Resident_09", "Resident_12"]
	var lines := ["مقيم: قريتنا هادئة، لكن الكثبان تتقدّم كل عام.", "مقيم: من جاء من الحي القديم؟ الأخبار هناك مقلقة.", "مقيم: بئرنا لا يجف، فاحمِ الساحة."]
	var dir := DirAccess.open(RES)
	var names: Array = []
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".glb"):
				names.append(f)
	names.sort()
	for k in 3:
		if names.is_empty():
			break
		var f: String = names[(sd + k * 3) % names.size()]
		var ang2 := k * 2.1
		var p0 := c + Vector3(cos(ang2) * 4.0, 0.0, sin(ang2) * 4.0)
		q.it.machine_npc(q.P, RES + f, p0, [c + Vector3(cos(ang2 + 1.2) * 12.0, 0.0, sin(ang2 + 1.2) * 12.0)], rng.randf_range(0.9, 1.5), 0.5, "كلّم المقيم", lines)
	# باقي السكان حشد خفيف (يُنشأ قرب اللاعب فقط)
	Crowd.add(q.P, c, R + 6.0, maxi(pop - 3, 0), sd, -1.0, place)
