extends RefCounted
class_name Village
# قرى متناثرة في الوادي المفتوح (خارج الحي): بيوت طينية دائرية/مربعة، ساحة، بئر، نخيل، أكشاك، لافتة، سكان آلات.
# دمج موارد assets5567 ونخيل الأصول بدقة وانتظام داخل الساحات والواحات.

static func build_all(root: Node3D, host: Node, _inter: Array) -> void:
	var q := Quarter.new()
	q.P = root
	q.host = host
	# 4 قرى بمواقع وتشكيلات منتظمة ومنسقة
	_village(q, "قرية الكثبان الشرقية", Vector3(72.0, 0.0, 335.0), 10, 101, 6, "oasis")
	_village(q, "حامية الوادي القديم", Vector3(-112.0, 0.0, 410.0), 8, 202, 5, "ruins")
	_village(q, "واحة النخيل الصامتة", Vector3(118.0, 0.0, 505.0), 12, 303, 7, "palms")
	_village(q, "مستوطنة بئر الزيت", Vector3(-38.0, 0.0, 640.0), 9, 404, 5, "well")

static func _village(q: Quarter, nm: String, c: Vector3, nh: int, sd: int, pop: int, place: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var R := 28.0
	# أرض القرية بتصادم دقيق
	q.box(Vector3(2.0 * R + 26.0, 0.6, 2.0 * R + 26.0), c + Vector3(0, -0.3, 0), "Ground083", 0.12)
	# ساحة مرصوفة وبئر مركزية
	q.cyl(7.5, 0.16, c + Vector3(0, 0.08, 0), "stone_tiles_02", 0.35)
	q.cyl(1.8, 1.0, c + Vector3(0, 0.5, 0), "medieval_blocks_02", 0.4)
	q.cyl(1.4, 1.05, c + Vector3(0, 0.55, 0), "rocky_gravel", 0.4)
	
	# بيوت دائرية ومربعة متناثرة بانتظام حول الساحة
	var walls := ["sandstone_cracks", "damaged_plaster", "sandstone_blocks_05", "castle_brick_01"]
	var roofs := ["roof_tiles", "ceramic_roof_01", "concrete_tiles"]
	for i in nh:
		var a := i * TAU / nh + rng.randf_range(-0.12, 0.12)
		var r := R + rng.randf_range(-2.0, 3.0)
		var p := c + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var yaw := atan2(-cos(a), -sin(a))
		var w := rng.randf_range(6.0, 10.0)
		var d := rng.randf_range(6.0, 9.0)
		if i % 4 == 1:
			q.tall_house(p, yaw, w, d, 2 + (rng.randi() % 2), walls[i % 4], Color.WHITE)
		else:
			q.house(p, yaw, w, d, rng.randf_range(3.4, 4.2), walls[i % 4], roofs[i % 3], false)
		
		# توزيع بستان/حوش خلف البيوت باستخدام الموارد الجديدة بدقة وانتظام
		var bp := c + Vector3(cos(a) * (r + 9.5), 0.0, sin(a) * (r + 9.5))
		q.it.solid(q.P, [749, 750, 752, 754, 756][i % 5], bp, rng.randf() * TAU, rng.randf_range(0.95, 1.25))
		q.hay(c + Vector3(cos(a) * (r - 6.0), 0.0, sin(a) * (r - 6.0)) + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)), rng.randf_range(0.85, 1.15))

	# أكشاك وعربات وبراميل مرتبة على أطراف الساحة بانتظام
	var cloths := ["Fabric079", "Carpet002", "poly_wool_herringbone"]
	for k in 3:
		var ang := 0.6 + k * 2.09
		q.stall(c + Vector3(cos(ang) * 11.0, 0.0, sin(ang) * 11.0), ang + PI * 0.5, cloths[k % 3])
	q.cart(c + Vector3(-9.0, 0.0, 6.0), 0.9)
	q.barrel(c + Vector3(8.0, 0.0, -7.0))
	q.barrel(c + Vector3(8.8, 0.0, -6.2))
	q.sack(c + Vector3(-8.0, 0.0, -8.0))
	
	# فوانيس إنارة منتظمة
	for k in 4:
		var la := k * TAU / 4.0 + 0.8
		q.lamp_post(c + Vector3(cos(la) * 7.2, 0.0, sin(la) * 7.2))

	# صفوف نخيل الواحة المحيطة بالقرية (بترتيب دقيق ومنتظم)
	for k in 8:
		var pa := k * TAU / 8.0 + 0.2
		var palm_pos := c + Vector3(cos(pa) * rng.randf_range(24.0, 30.0), 0, sin(pa) * rng.randf_range(24.0, 30.0))
		q.it.solid(q.P, [749, 751, 753, 755, 758][k % 5], palm_pos, rng.randf() * TAU, rng.randf_range(1.0, 1.3))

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

	# سكان آلات يتجولون بانتظام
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
	Crowd.add(q.P, c, R + 6.0, maxi(pop - 3, 0), sd, -1.0, place)
