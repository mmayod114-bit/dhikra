class_name Towns
## مدينة وقرى وغابات من طقم بلندر (assets/town.glb) بتكرار MultiMesh خفيف.

static func kit() -> Dictionary:
	var d := {}
	if not ResourceLoader.exists("res://assets/town.glb"):
		return d
	var n: Node = (load("res://assets/town.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		d[str(mi.name)] = mi.mesh
		# ورق ينفذ منه الضوء فلا يسودّ من الأسفل
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null and m.cull_mode == BaseMaterial3D.CULL_DISABLED:
				m.backlight_enabled = true
				m.backlight = Color(0.6, 0.7, 0.35)
			elif m != null and not m.emission_enabled:
				m.albedo_color = m.albedo_color * Color(0.92, 0.9, 0.88)
	n.free()
	return d

static func put(batch: Dictionary, k: String, p: Vector2, yaw: float, s := 1.0, lift := 0.0) -> void:
	var cell := "%s|%d|%d" % [k, floori(p.x / 80.0), floori(p.y / 80.0)]
	if not batch.has(cell):
		batch[cell] = []
	batch[cell].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(p.x, BiomeWorld.h_at(p.x, p.y) + lift, p.y)))

static func flush(host: Node3D, k: Dictionary, batch: Dictionary) -> int:
	var total := 0
	for cell: String in batch:
		var name := cell.get_slice("|", 0)
		if not k.has(name):
			continue
		var list: Array = batch[cell]
		# الأشجار والنخيل: النماذج الجاهزة (Hero) بدل مجسمات العدّة
		if name.begins_with("Tree") or name.begins_with("Palm"):
			# Palm1 = النخيل القصير الكثيف (المفضّل)
			var ids := ([752, 753] if name == "Palm1" else [749, 750, 751, 752, 753, 754]) if name.begins_with("Palm") else [755, 756, 757, 758, 759, 760]
			var parts := BiomeWorld._mesh_of(Interact.hero(ids[absi(cell.hash()) % ids.size()]))
			if not parts.is_empty():
				BiomeWorld._mm_parts(host, parts, list, 300.0, true)
				total += list.size()
				continue
		var mesh: Mesh = k[name]
		if (name.begins_with("H_") or name.begins_with("CnHouse") or name == "BigHouse") and City.node != null and not City.kit().is_empty():
			var bb := mesh.get_aabb()
			for t: Transform3D in list:
				var s := t.basis.get_scale()
				City.fit(t.origin, t.basis.get_euler().y, bb.size.x * s.x, clampi(roundi(bb.size.y * s.y / 3.4), 2, 5))
			total += list.size()
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		var mid := Vector3.ZERO
		for t: Transform3D in list:
			mid += t.origin / list.size()
		for i in list.size():
			var t: Transform3D = list[i]
			t.origin -= mid
			mm.set_instance_transform(i, t)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = mid
		var big := name.begins_with("H_") or name in ["BigHouse", "Tower", "Wall", "Gate", "Boat"]
		var tree := name.begins_with("Tree") or name.begins_with("Palm")
		mi.visibility_range_end = 650.0 if big else (300.0 if tree else 120.0)
		if not big and not tree:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # أخف دون فرق ظاهر
		host.add_child(mi)
		total += list.size()
		if big and name != "Gate" and name != "Boat" or name.begins_with("Stall") or name in ["Well", "Cart"]:
			var box := mesh.get_aabb()
			for t: Transform3D in list:
				var body := StaticBody3D.new()
				body.collision_layer = 1
				body.set_meta("climb", true)
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = box.size * t.basis.get_scale()
				cs.shape = sh
				body.transform = Transform3D(t.basis.orthonormalized(), t * box.get_center())
				body.add_child(cs)
				host.add_child(body)
	return total

static func _dry(p: Vector2) -> bool:
	return BiomeWorld.h_at(p.x, p.y) > BiomeWorld.WL + 0.8

# شوارع متوازية: بيوت متقابلة وأغراض أمامها، وساحة سوق في الوسط
static func settlement(batch: Dictionary, c: Vector2, cols: int, rows: int, walls: bool, rng: RandomNumberGenerator) -> void:
	var houses := ["H_mud", "H_plaster", "H_brick", "H_stone", "H_tall", "H_shop", "H_shop2", "H_mud", "H_plaster", "H_dome", "H_tall"]
	var props := ["Pots", "Crate", "Barrel", "Bench", "Cart", "Hay", "Jar", "Goods", "Goods", "Pots", "Furniture", "Table", "Chair", "Chest", "Bucket", "Cabinet", "Chair"]
	var half := Vector2(cols * 6.0, rows * 13.0)
	for r in rows:
		var street := c.y - half.y + 13.0 + r * 26.0
		for i in cols:
			var x := c.x - half.x + 6.0 + i * 12.0
			if absf(x - c.x) < 13.0 and absf(street - c.y) < 15.0:
				continue
			for side: float in [-1.0, 1.0]:
				var p := Vector2(x + rng.randf_range(-0.8, 0.8), street + side * 8.5)
				if _dry(p):
					put(batch, houses[rng.randi() % houses.size()], p, 0.0 if side < 0 else PI, rng.randf_range(0.92, 1.08))
				if rng.randf() < 0.6:
					put(batch, "Goods", p + Vector2(rng.randf_range(-2, 2), -side * 4.4), 0.0 if side < 0 else PI)
				for n in 3:
					var q := Vector2(x + rng.randf_range(-5, 5), street + side * rng.randf_range(3.0, 4.6))
					if _dry(q):
						put(batch, props[rng.randi() % props.size()], q, rng.randf() * TAU)
			if i % 2 == 0:
				put(batch, "Lamp", Vector2(x + 6.0, street + 2.6), 0.0)
			if i % 3 == 1:
				put(batch, "Palm%d" % (rng.randi() % 2), Vector2(x + 6.0, street - 4.5), rng.randf() * TAU)
	put(batch, "Well", c, 0.0, 1.2)
	put(batch, "Majlis", c + Vector2(-9.5, 0), 0.0)
	put(batch, "Majlis", c + Vector2(9.5, 0), PI)
	# مخيم وحدائق خارج البلدة
	for i in 3:
		var t := c + Vector2(half.x + 17.0, -14.0 + i * 11.0)
		if _dry(t):
			put(batch, "Tent", t, PI * 0.5 + rng.randf_range(-0.2, 0.2))
	for i in 2:
		var g := c + Vector2(-half.x - 17.0, -8.0 + i * 11.0)
		if _dry(g):
			put(batch, "Garden", g, 0.0)
	for k in 6:
		put(batch, "Stall%d" % (k % 3), c + Vector2(-8.0 + (k % 3) * 8.0, -7.0 if k < 3 else 7.0), 0.0 if k < 3 else PI)
	if walls:
		var h := half + Vector2(8, 8)
		for side: float in [-1.0, 1.0]:
			for i in int(h.x * 2 / 10.0) + 1:
				var x := c.x - h.x + 5.0 + i * 10.0
				var p := Vector2(minf(x, c.x + h.x - 5.0), c.y + side * h.y)
				if _dry(p):
					put(batch, "Wall", p, 0.0)
			for i in int(h.y * 2 / 10.0) + 1:
				var z := minf(c.y - h.y + 5.0 + i * 10.0, c.y + h.y - 5.0)
				var p := Vector2(c.x + side * h.x, z)
				if _dry(p):
					put(batch, "Gate" if absf(z - c.y) < 6.0 else "Wall", p, PI * 0.5)
			for s2: float in [-1.0, 1.0]:
				put(batch, "Tower", c + Vector2(side * h.x, s2 * h.y), 0.0)

# شجيرات صحراوية، قصب على الشواطئ، وقوارب في المياه العميقة
static func scrub(batch: Dictionary, c: Vector2, rng: RandomNumberGenerator) -> void:
	var boats: Array[Vector2] = []
	for i in 14000:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 420.0
		var d := BiomeWorld.h_at(p.x, p.y) - BiomeWorld.WL
		if d > 1.2 and i < 3500:
			put(batch, "Shrub", p, rng.randf() * TAU, rng.randf_range(0.6, 1.5))
		elif d > -0.3 and d < 0.6:
			put(batch, "Reeds", p, rng.randf() * TAU, rng.randf_range(0.7, 1.2))
		elif d < -1.6 and boats.size() < 9 and boats.all(func(b: Vector2) -> bool: return b.distance_to(p) > 45.0):
			boats.append(p)
			put(batch, "Boat", p, rng.randf() * TAU)
			var cell := "Boat|%d|%d" % [floori(p.x / 80.0), floori(p.y / 80.0)]
			var t: Transform3D = batch[cell].back()
			t.origin.y = BiomeWorld.WL
			batch[cell][-1] = t

static func forests(batch: Dictionary, c: Vector2, avoid: Array, rng: RandomNumberGenerator) -> int:
	var count := 0
	for g in 330:
		var centre := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 420.0
		var kind := rng.randi() % 4
		for i in 16:
			var p := centre + Vector2(rng.randf_range(-16, 16), rng.randf_range(-16, 16))
			if not _dry(p) or BiomeWorld.slope_at(p.x, p.y) > 0.4:
				continue
			if avoid.any(func(a: Array) -> bool: return p.distance_to(a[0]) < a[1]):
				continue
			var name := "Palm%d" % (i % 2) if kind == 3 else "Tree%d" % (kind if i % 4 else (kind + 1) % 3)
			put(batch, name, p, rng.randf() * TAU, rng.randf_range(0.7, 1.35))
			count += 1
	# واحات من النخيل القصير الكثيف في أنحاء الخريطة
	for g in 170:
		var centre := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 440.0
		for i in 7:
			var p := centre + Vector2(rng.randf_range(-11, 11), rng.randf_range(-11, 11))
			if not _dry(p) or BiomeWorld.slope_at(p.x, p.y) > 0.35 or avoid.any(func(a: Array) -> bool: return p.distance_to(a[0]) < a[1]):
				continue
			put(batch, "Palm1", p, rng.randf() * TAU, rng.randf_range(0.8, 1.3))
			count += 1
	return count
