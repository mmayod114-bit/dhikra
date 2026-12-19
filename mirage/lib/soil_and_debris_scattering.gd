class_name SoilAndDebrisScattering
extends RefCounted

# توزيع تنوع التربة والركام والجمادات البيئية (Soil Diversity, Rock Debris & Wood Scraps)
# ينشر:
# 1. قطع الحصى والركام الصخري المكسور (Rock Debris).
# 2. أخشاب عتيقة وأغصان جافة مبعثرة (Wood Scraps & Twigs).
# 3. بقع طينية ورطوبة تفاعلية.

static func scatter_debris(host: Node3D, terrain_h_func: Callable, center: Vector2, radius: float = 200.0, seed_v := 99) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	
	# أصول الركام من Hero Assets
	var rock_debris_ids := [767, 768, 769, 770]
	var wood_debris_ids := [761, 762, 765] # قطع أخشاب ونباتات جافة
	
	for i in range(120):
		var ang := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * radius
		var x := center.x + cos(ang) * dist
		var z := center.y + sin(ang) * dist
		var y: float = terrain_h_func.call(x, z)
		
		var sc := rng.randf_range(0.4, 1.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		var xf := Transform3D(b, Vector3(x, y, z))
		
		# اختيار عشوائي بين الركام الصخري والخشب العتيق
		var item_id: int
		if rng.randf() < 0.7:
			item_id = rock_debris_ids[rng.randi() % rock_debris_ids.size()]
		else:
			item_id = wood_debris_ids[rng.randi() % wood_debris_ids.size()]
			
		var ps := Interact.hero(item_id)
		if ps != null:
			var inst := ps.instantiate() as Node3D
			inst.transform = xf
			host.add_child(inst)
