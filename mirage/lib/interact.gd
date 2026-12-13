extends RefCounted
class_name Interact
# عناصر تفاعلية للخريطة: أبواب بمفصل، أجسام فيزيائية تُدفع، جرار تنكسر، صناديق تُفتح، فوانيس تُشعل، نوافير، غبار، تمايل.
# القائمة inters يستهلكها main: [anim(""), pos, radius, msg, label, Callable]

var inters: Array = []
var host: Node = null
static var scrap := 0
static var perks := {}

func say(t: String) -> void:
	if host != null and host.has_method("_say"):
		host.call("_say", t)

func shake(v: float) -> void:
	if host != null and "shake" in host:
		host.set("shake", maxf(float(host.get("shake")), v))

func _aabb(n: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b: AABB = n.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb() if n.is_inside_tree() else mi.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	return bb

func _entry(pos: Vector3, rad: float, msg: String, label: String, cb: Callable) -> Array:
	var e: Array = ["", pos, rad, msg, label, cb]
	inters.append(e)
	return e

# ---- باب بمفصل: ورقة بتصادم، تُفتح بزاوية وتُلغى مصادمتها وهي مفتوحة ----
func door(parent: Node3D, pos: Vector3, rot: float, w: float, h: float, mat: String) -> void:
	var hinge := Node3D.new()
	hinge.position = pos
	hinge.rotation.y = rot
	parent.add_child(hinge)
	var body := StaticBody3D.new()
	hinge.add_child(body)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, 0.12)
	mi.mesh = bm
	mi.material_override = MatLib.mat(mat, 0.6)
	mi.position = Vector3(w * 0.5, h * 0.5, 0)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, 0.14)
	cs.shape = bs
	cs.position = mi.position
	body.add_child(cs)
	# مقبض نحاسي
	var kn := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	kn.mesh = sm
	kn.material_override = MatLib.mat("rusty_metal_02", 1.0)
	kn.position = Vector3(w * 0.88, h * 0.45, 0.1)
	body.add_child(kn)
	var st := {"open": false}
	var e: Array = []
	var cb := func():
		st["open"] = not st["open"]
		var tw := hinge.create_tween()
		tw.tween_property(hinge, "rotation:y", rot + (deg_to_rad(-105.0) if st["open"] else 0.0), 0.55).set_trans(Tween.TRANS_SINE)
		cs.set_deferred("disabled", st["open"])
		e[4] = "أغلق الباب" if st["open"] else "افتح الباب"
		say("فُتح الباب" if st["open"] else "أُغلق الباب")
	e.append_array(_entry(hinge.global_position + hinge.global_transform.basis * Vector3(w * 0.5, 1.0, 0.0) if hinge.is_inside_tree() else pos + Vector3(0, 1.0, 0), 3.0, "", "افتح الباب", cb))
	inters[inters.size() - 1] = e

# ---- جسم فيزيائي يُدفع (صندوق/برميل/سلة/عربة) من نموذج GLB ----
func body_prop(parent: Node3D, model: String, pos: Vector3, rot: float, sc: float, mass: float, mat_fallback := "wood_planks_dirt") -> RigidBody3D:
	var ps := MatLib.model(model)
	var rb := RigidBody3D.new()
	rb.mass = mass
	rb.linear_damp = 1.6
	rb.angular_damp = 3.0
	rb.can_sleep = true
	rb.position = pos
	rb.rotation.y = rot
	parent.add_child(rb)
	var size := Vector3(0.8, 0.8, 0.8)
	var off := Vector3(0, 0.4, 0)
	if ps != null:
		var n := ps.instantiate() as Node3D
		n.scale = Vector3.ONE * sc
		rb.add_child(n)
		var bb := AABB()
		var first := true
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var b: AABB = Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3.ZERO) * mi.get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		size = bb.size.max(Vector3(0.2, 0.2, 0.2))
		off = bb.get_center()
	else:
		var mi2 := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = size
		mi2.mesh = bx
		mi2.material_override = MatLib.mat(mat_fallback, 0.6)
		mi2.position = off
		rb.add_child(mi2)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size * 0.92
	cs.shape = bs
	cs.position = off
	rb.add_child(cs)
	rb.sleeping = true
	return rb

# ---- جرّة تنكسر عند التفاعل: شظايا فخارية تتطاير وتختفي ----
func jar(parent: Node3D, model: String, pos: Vector3, rot: float, sc: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = rot
	parent.add_child(holder)
	var ps := MatLib.model(model)
	var n: Node3D = null
	var h := 0.8
	if ps != null:
		n = ps.instantiate() as Node3D
		n.scale = Vector3.ONE * sc
		holder.add_child(n)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.9, h * sc, 0.7)
	cs.shape = bs
	cs.position = Vector3(0, h * sc * 0.5, 0)
	body.add_child(cs)
	holder.add_child(body)
	var done := {"v": false}
	var e: Array = []
	var cb := func():
		if done["v"]:
			return
		done["v"] = true
		if n != null:
			n.visible = false
		cs.set_deferred("disabled", true)
		var mat := MatLib.mat("terracotta_floor_tiles", 0.5)
		for i in range(10):
			var sh := RigidBody3D.new()
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(randf_range(0.08, 0.2), randf_range(0.03, 0.07), randf_range(0.08, 0.2))
			m.mesh = bm
			m.material_override = mat
			sh.add_child(m)
			var c2 := CollisionShape3D.new()
			var b2 := BoxShape3D.new()
			b2.size = bm.size
			c2.shape = b2
			sh.add_child(c2)
			sh.position = holder.global_position + Vector3(randf_range(-0.2, 0.2), 0.5, randf_range(-0.2, 0.2))
			holder.get_parent().add_child(sh)
			sh.linear_velocity = Vector3(randf_range(-2, 2), randf_range(1.5, 3.5), randf_range(-2, 2))
			sh.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
			sh.get_tree().create_timer(5.0).timeout.connect(func(): if is_instance_valid(sh): sh.queue_free())
		scrap += 1
		e[3] = ""
		e[2] = 0.0
		say("تحطّمت الجرّة، وجدت قطعة غيار (المجموع %d)" % scrap)
		shake(0.2)
	e.append_array(_entry(holder.global_position + Vector3(0, 0.6, 0) if holder.is_inside_tree() else pos, 2.6, "", "حطّم الجرّة", cb))
	inters[inters.size() - 1] = e

# ---- صندوق يُفتح: غطاء يدور وتُسلَّم قطع غيار ----
func chest(parent: Node3D, pos: Vector3, rot: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot
	parent.add_child(g)
	var body := StaticBody3D.new()
	g.add_child(body)
	var base := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(1.2, 0.6, 0.7)
	base.mesh = bb
	base.material_override = MatLib.mat("dark_wood", 0.6)
	base.position = Vector3(0, 0.3, 0)
	body.add_child(base)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = bb.size
	cs.shape = bs
	cs.position = base.position
	body.add_child(cs)
	var lid_p := Node3D.new()
	lid_p.position = Vector3(0, 0.6, -0.35)
	g.add_child(lid_p)
	var lid := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(1.24, 0.14, 0.74)
	lid.mesh = lb
	lid.material_override = MatLib.mat("rusty_metal_02", 0.8)
	lid.position = Vector3(0, 0.07, 0.37)
	lid_p.add_child(lid)
	var st := {"o": false}
	var e: Array = []
	var cb := func():
		if st["o"]:
			return
		st["o"] = true
		var tw := lid_p.create_tween()
		tw.tween_property(lid_p, "rotation:x", deg_to_rad(-110.0), 0.5).set_trans(Tween.TRANS_BACK)
		scrap += 3
		e[2] = 0.0
		say("فتحت الصندوق: +3 قطع غيار (المجموع %d)" % scrap)
		shake(0.15)
	e.append_array(_entry(g.global_position + Vector3(0, 0.6, 0) if g.is_inside_tree() else pos, 2.8, "", "افتح الصندوق", cb))
	inters[inters.size() - 1] = e

# ---- فانوس: عمود + مصباح يُشعل/يُطفأ بالتفاعل ----
func lantern(parent: Node3D, model: String, pos: Vector3, sc: float, height: float) -> void:
	var g := Node3D.new()
	g.position = pos
	parent.add_child(g)
	var ps := MatLib.model(model)
	if ps != null:
		var n := ps.instantiate() as Node3D
		n.scale = Vector3.ONE * sc
		g.add_child(n)
	var l := OmniLight3D.new()
	l.position = Vector3(0, height, 0)
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 2.2
	l.omni_range = 9.0
	l.visible = false
	g.add_child(l)
	var glow := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	glow.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.78, 0.45)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.7, 0.3)
	gm.emission_energy_multiplier = 3.0
	glow.material_override = gm
	glow.position = l.position
	glow.visible = false
	g.add_child(glow)
	var e: Array = []
	var cb := func():
		l.visible = not l.visible
		glow.visible = l.visible
		e[4] = "أطفئ الفانوس" if l.visible else "أشعل الفانوس"
		say("أُشعل الفانوس" if l.visible else "أُطفئ الفانوس")
	e.append_array(_entry(g.global_position + Vector3(0, height * 0.6, 0) if g.is_inside_tree() else pos + Vector3(0, height * 0.6, 0), 3.0, "", "أشعل الفانوس", cb))
	inters[inters.size() - 1] = e

# ---- تمايل ريحي ----
func sway(n: Node3D, amp := 0.05, spd := 1.2, axis := Vector3(0, 0, 1)) -> void:
	var s := Sway.new()
	s.target = n
	s.amp = amp
	s.speed = spd
	s.axis = axis
	n.add_child(s)

# ---- رذاذ ماء لنافورة ----
func spray(parent: Node3D, pos: Vector3, h := 2.4) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 90
	p.lifetime = 1.4
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = h * 1.1
	p.initial_velocity_max = h * 1.5
	p.gravity = Vector3(0, -9.8, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.07
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.9, 1.0, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.mesh = sm
	parent.add_child(p)

# ---- غبار جوي دافئ يتحرك مع الريح فوق منطقة ----
func dust(parent: Node3D, center: Vector3, ext: Vector3, amount := 260) -> void:
	var p := CPUParticles3D.new()
	p.position = center
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.direction = Vector3(1, 0.05, 0.2)
	p.spread = 25.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.9
	p.gravity = Vector3.ZERO
	var sm := SphereMesh.new()
	sm.radius = 0.025
	sm.height = 0.05
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.88, 0.62, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.mesh = sm
	parent.add_child(p)

# ---- نماذج hero (assets5566): تحميل بالرقم ----
static var _hero: Dictionary = {}
static func hero(num: int) -> PackedScene:
	if _hero.is_empty():
		for d in DirAccess.get_directories_at("res://assets/lib"):
			if not (d.begins_with("mirage_hero") or d.begins_with("iii_")):
				continue
			for sub in DirAccess.get_directories_at("res://assets/lib/" + d):
				var base := "res://assets/lib/%s/%s" % [d, sub]
				for f in DirAccess.get_files_at(base):
					if f.ends_with(".glb"):
						_hero[int(f.split("_")[0])] = base + "/" + f
		if DirAccess.dir_exists_absolute("res://models/canopy") or DirAccess.get_files_at("res://models/canopy").size() > 0:
			for f3 in DirAccess.get_files_at("res://models/canopy"):
				var ff := f3.replace(".remap", "").replace(".import", "")
				if ff.ends_with(".glb"):
					_hero[int(ff.split("_")[0])] = "res://models/canopy/" + ff
		var ph := ["namaqualand_boulder_03", "namaqualand_boulder_05", "namaqualand_cliff_01", "namaqualand_rocks_01", "painted_wooden_bench", "painted_wooden_table", "painted_wooden_stool", "painted_wooden_cabinet", "planter_pot_clay", "planter_box_01", "othonna_cerarioides", "periwinkle_plant", "nettle_plant", "oil_tin"]
		for d2 in DirAccess.get_directories_at("res://assets/lib"):
			if not d2.begins_with("ph_"):
				continue
			for i2 in range(ph.size()):
				var gp := "res://assets/lib/%s/%s/%s.gltf" % [d2, ph[i2], ph[i2]]
				if FileAccess.file_exists(gp):
					_hero[7001 + i2] = gp
	return load(_hero[num]) if _hero.has(num) else null

# نموذج hero بمصادمة صندوقية (قابلة للتسلّق إن كانت مرتفعة)
func solid(parent: Node3D, num: int, pos: Vector3, rot := 0.0, sc := 1.0) -> Node3D:
	var n := hero_place(parent, num, pos, rot, sc)
	if n == null:
		return null
	var bb := _aabb(n)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(maxf(bb.size.x, 0.3), maxf(bb.size.y, 0.3), maxf(bb.size.z, 0.3))
	cs.shape = bx
	cs.position = bb.get_center()
	body.add_child(cs)
	if bb.size.y > 2.0:
		body.set_meta("climb", true)
	n.add_child(body)
	return n

func hero_place(parent: Node3D, num: int, pos: Vector3, rot := 0.0, sc := 1.0) -> Node3D:
	var ps := hero(num)
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	n.position = pos
	n.rotation.y = rot
	n.scale = Vector3.ONE * sc
	parent.add_child(n)
	return n

# باب قصر بحالتين (مغلق/مفتوح) من نماذج hero، يتبدّل بالتفاعل مع مصادمة للمغلق
func hero_door(parent: Node3D, closed: int, open: int, pos: Vector3, rot: float, sc: float, label_open := "افتح البوابة") -> void:
	var a := hero_place(parent, closed, pos, rot, sc)
	var b := hero_place(parent, open, pos, rot, sc)
	if a == null or b == null:
		return
	b.visible = false
	var bb := _aabb(a)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(bb.size.x, bb.size.y, maxf(bb.size.z, 0.3))
	cs.shape = bx
	cs.position = bb.get_center()
	body.add_child(cs)
	a.add_child(body)
	var st := {"o": false}
	var e: Array = []
	var cb := func():
		st["o"] = not st["o"]
		a.visible = not st["o"]
		b.visible = st["o"]
		cs.set_deferred("disabled", st["o"])
		e[4] = "أغلق البوابة" if st["o"] else label_open
		say("انفتحت البوابة البرونزية" if st["o"] else "أُغلقت البوابة")
	e.append_array(_entry(pos + Vector3(0, 1.2, 0), 4.0, "", label_open, cb))
	inters[inters.size() - 1] = e

# نافذة بمصراعين تُفتح وتُغلق (وخلفها فجوة داكنة)
func window(parent: Node3D, pos: Vector3, rot: float, w: float, h: float) -> void:
	var hinge := Node3D.new()
	hinge.position = pos
	hinge.rotation.y = rot
	parent.add_child(hinge)
	var wood := MatLib.mat("dark_wood", 0.8)
	# فجوة داكنة وزجاج شفاف
	var rec := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(w, h, 0.04)
	rec.mesh = rb
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.03, 0.025, 0.02)
	rec.material_override = dm
	hinge.add_child(rec)
	var gl := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(w * 0.92, h * 0.92, 0.01)
	gl.mesh = gb
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.7, 0.8, 0.28)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.metallic = 0.6
	gm.roughness = 0.05
	gl.material_override = gm
	gl.position = Vector3(0, 0, 0.05)
	hinge.add_child(gl)
	# إطار بارز + قضبان تقسيم + عتبة
	var fr := 0.07
	for part in [
		[Vector3(w + fr * 2, fr, 0.14), Vector3(0, h * 0.5 + fr * 0.5, 0.05)],
		[Vector3(w + fr * 2, fr, 0.14), Vector3(0, -h * 0.5 - fr * 0.5, 0.05)],
		[Vector3(fr, h, 0.14), Vector3(-w * 0.5 - fr * 0.5, 0, 0.05)],
		[Vector3(fr, h, 0.14), Vector3(w * 0.5 + fr * 0.5, 0, 0.05)],
		[Vector3(0.04, h, 0.05), Vector3(0, 0, 0.06)],
		[Vector3(w, 0.04, 0.05), Vector3(0, 0, 0.06)],
		[Vector3(w + 0.3, 0.07, 0.28), Vector3(0, -h * 0.5 - fr - 0.03, 0.1)],
	]:
		var fm := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = part[0]
		fm.mesh = fb
		fm.material_override = wood
		fm.position = part[1]
		hinge.add_child(fm)
	# مصراعان بشرائح خشبية (ليسا لوحًا مصمتًا)
	var leaves: Array = []
	for sd in [-1, 1]:
		var piv := Node3D.new()
		piv.position = Vector3(sd * (w * 0.5 + fr), 0, 0.14)
		hinge.add_child(piv)
		var lw := w * 0.5 + fr * 0.5
		for part2 in [
			[Vector3(lw, 0.07, 0.05), Vector3(-sd * lw * 0.5, h * 0.5 - 0.035, 0)],
			[Vector3(lw, 0.07, 0.05), Vector3(-sd * lw * 0.5, -h * 0.5 + 0.035, 0)],
			[Vector3(0.07, h, 0.05), Vector3(-sd * 0.035, 0, 0)],
			[Vector3(0.07, h, 0.05), Vector3(-sd * (lw - 0.035), 0, 0)],
		]:
			var pm := MeshInstance3D.new()
			var pb := BoxMesh.new()
			pb.size = part2[0]
			pm.mesh = pb
			pm.material_override = wood
			pm.position = part2[1]
			piv.add_child(pm)
		for k in range(1, 6):
			var sl := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(lw - 0.1, 0.05, 0.03)
			sl.mesh = sb
			sl.material_override = wood
			sl.position = Vector3(-sd * lw * 0.5, -h * 0.5 + k * h / 6.0, 0)
			sl.rotation.x = deg_to_rad(28.0)
			piv.add_child(sl)
		leaves.append([piv, sd])
	var st := {"o": false}
	var e: Array = []
	var cb := func():
		st["o"] = not st["o"]
		for l in leaves:
			var tw := hinge.create_tween()
			tw.tween_property(l[0], "rotation:y", (deg_to_rad(105.0) * -l[1]) if st["o"] else 0.0, 0.5)
		e[4] = "أغلق النافذة" if st["o"] else "افتح النافذة"
		say("فتحت النافذة" if st["o"] else "أغلقت النافذة")
	e.append_array(_entry(pos + Vector3(0, 0, 0.5), 2.6, "", "افتح النافذة", cb))
	inters[inters.size() - 1] = e

# سجادة معلّقة تُنفض: اهتزاز ثم سكون
func rug_shake(n: Node3D) -> void:
	var st := {"b": false}
	var e: Array = []
	var cb := func():
		if st["b"]:
			return
		st["b"] = true
		var tw := n.create_tween()
		for i in range(6):
			tw.tween_property(n, "rotation:x", 0.25 * (1 if i % 2 == 0 else -1), 0.08)
		tw.tween_property(n, "rotation:x", 0.0, 0.12)
		tw.tween_callback(func(): st["b"] = false)
		scrap += 1
		say("نفضت السجادة، وسقط منها بعض الحطام")
	e.append_array(_entry(n.global_position, 2.4, "", "انفض السجادة", cb))
	inters[inters.size() - 1] = e

# آلة غير لاعبة: عجلات تدور، تجول بين نقاط، وتتفاعل بالحوار
func machine_npc(parent: Node3D, path: String, pos: Vector3, route: Array, spd: float, sc: float, label: String, msgs: Array) -> Node3D:
	var ps = load(path)
	print("NPC ", path.get_file(), " ", ps != null, " ", pos)
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	n.scale = Vector3.ONE * sc
	var holder := Node3D.new()
	holder.position = pos
	holder.add_child(n)
	parent.add_child(holder)
	for a in n.find_children("*", "AnimationPlayer", true, false):
		var an: Animation = (a as AnimationPlayer).get_animation("1_Drive_Wheels_Spin")
		if an != null:
			an.loop_mode = Animation.LOOP_LINEAR
			(a as AnimationPlayer).play("1_Drive_Wheels_Spin", -1, 0.0 if route.is_empty() else 1.0)
	if not route.is_empty():
		var tw := holder.create_tween().set_loops()
		var cur := pos
		for r in route + [pos]:
			var tgt: Vector3 = r
			var d := cur.distance_to(tgt)
			var ang := atan2(tgt.x - cur.x, tgt.z - cur.z)
			tw.tween_property(holder, "rotation:y", ang, 0.6)
			tw.tween_property(holder, "position", tgt, maxf(d / spd, 0.1))
			tw.tween_interval(1.5)
			cur = tgt
	var st := {"i": 0}
	var e: Array = []
	var cb := func():
		say(msgs[st["i"] % msgs.size()])
		st["i"] += 1
		shake(0.0)
	e.append_array(_entry(pos, 4.0, "", label, cb))
	inters[inters.size() - 1] = e
	# تتبّع موضع الآلة المتحركة لنقطة التفاعل
	var upd := Timer.new()
	upd.wait_time = 0.2
	upd.autostart = true
	upd.timeout.connect(func(): e[1] = holder.global_position)
	holder.add_child(upd)
	return holder


# بائع ثابت: يبيع سلعًا بقطع الغيار، كل ضغطة تعرض/تشتري السلعة التالية
# goods: [[اسم, سعر, مفتاح_الميزة, رسالة_الشراء], ...]
func vendor(parent: Node3D, path: String, pos: Vector3, rot_y: float, sc: float, label: String, intro: String, goods: Array, vkey := "") -> void:
	var ps = load(path)
	if ps == null:
		return
	var n: Node3D = ps.instantiate()
	n.scale = Vector3.ONE * sc
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	holder.add_child(n)
	parent.add_child(holder)
	for a in n.find_children("*", "AnimationPlayer", true, false):
		(a as AnimationPlayer).play("1_Drive_Wheels_Spin", -1, 0.0)
	var st := {"i": 0, "v": 0}
	var ap := AudioStreamPlayer3D.new()
	ap.unit_size = 8.0
	ap.max_distance = 30.0
	holder.add_child(ap)
	var cb := func():
		if vkey != "":
			st["v"] = (int(st["v"]) % 8) + 1
			var vp := "res://audio/vendors/%s_%d.wav" % [vkey, int(st["v"])]
			if ResourceLoader.exists(vp):
				ap.stream = load(vp)
				ap.play()
		var i: int = st["i"]
		if i >= goods.size():
			say("البائع: لم يبقَ عندي ما أبيعه لك. عد حين أجدّد المخزون.")
			return
		var g: Array = goods[i]
		if scrap < int(g[1]):
			say("البائع: «%s» بـ %d قطع غيار، ومعك %d فقط. ابحث في الجرار والصناديق." % [g[0], g[1], scrap])
			return
		scrap -= int(g[1])
		perks[g[2]] = true
		st["i"] = i + 1
		say("اشتريت «%s» (-%d). %s  (المتبقي %d)" % [g[0], g[1], g[3], scrap])
		shake(0.0)
	_entry(pos, 3.2, intro, label, cb)
