class_name Highlands
extends RefCounted
## المرتفعات الخضراء: جرف وقمة، جبال، بحيرة وقرية ساحلية وجسر وجدول وغيوم.

const AT := Vector2(420, 60) # من مركز العالم
const R := 230.0
const STREAM := [Vector2(-190, -20), Vector2(-160, 5), Vector2(-135, -5), Vector2(-112, 30), Vector2(-85, 28), Vector2(-60, 45)]
static var _n := FastNoiseLite.new()

static func mask(x: float, z: float, c: Vector2) -> float:
	return smoothstep(R * 1.3, R * 0.95, Vector2(x, z).distance_to(c + AT))

static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

static func stream_d(p: Vector2) -> float:
	var d := 1e9
	for i in range(STREAM.size() - 1):
		d = minf(d, _seg(p, STREAM[i], STREAM[i + 1]))
	return d

static func shape(x: float, z: float, h: float, c: Vector2) -> float:
	var m := mask(x, z, c)
	if m <= 0.0:
		return h
	_n.frequency = 0.018
	_n.fractal_octaves = 4
	var p := Vector2(x, z) - c - AT
	var nz := _n.get_noise_2d(x, z)
	var y := 2.5 + nz * 3.5
	# جرف طويل: سطح أخضر، حافة حادّة نحو البحيرة وسفح متدرّج خلفها
	var a := Vector2(-150, -105)
	var b := Vector2(95, -100)
	var q := Geometry2D.get_closest_point_to_segment(p, a, b)
	var d := p.distance_to(q) + nz * 7.0
	var f := smoothstep(34.0, 22.0, d) if p.y > q.y else smoothstep(115.0, 6.0, d)
	var rise := 20.0 + 9.0 * clampf((p.x + 150.0) / 245.0, 0.0, 1.0)
	y += f * (rise + nz * 3.0)
	y += 17.0 * smoothstep(27.0, 13.0, p.distance_to(Vector2(88, -108)) + nz * 5.0) # القمة
	for pk in [[-90.0, 185.0, 66.0, 105.0], [55.0, 200.0, 52.0, 90.0], [175.0, 75.0, 60.0, 95.0], [-200.0, 90.0, 34.0, 80.0]]:
		var k := maxf(0.0, 1.0 - p.distance_to(Vector2(pk[0], pk[1])) / float(pk[3]))
		y += pow(k, 1.35) * (float(pk[2]) + _n.get_noise_2d(x * 2.5, z * 2.5) * 14.0 * k)
	# البحيرة
	var e := ((p - Vector2(5, 40)) / Vector2(100, 62)).length() + nz * 0.12
	y = lerpf(BiomeWorld.WL - 5.0, y, smoothstep(0.82, 1.18, e))
	y -= 1.4 * smoothstep(9.0, 3.0, stream_d(p)) * smoothstep(1.0, 1.25, e)
	return lerpf(h, y, m)

static func _mat(col: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

static func _multi(host: Node3D, mesh: Mesh, mat: Material, xfs: Array, shadow := true, far := 900.0) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in range(xfs.size()):
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.visibility_range_end = far
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)

static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

static func build(host: Node3D, c: Vector2) -> int:
	var g := c + AT
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var walls := [[], []]
	var roofs := []
	var wins := []
	var taken: Array = []
	# قرية ساحلية: بيوت حمراء وبيضاء بأسقف داكنة على الضفة
	for t in range(900):
		if taken.size() >= 34:
			break
		var p := g + Vector2(rng.randf_range(-105, -25), rng.randf_range(-25, 105))
		var h := BiomeWorld.h_at(p.x, p.y)
		if h < BiomeWorld.WL + 0.7 or h > BiomeWorld.WL + 9.0 or BiomeWorld.slope_at(p.x, p.y) > 0.22 or stream_d(p - g) < 8.0:
			continue
		if taken.any(func(o): return o.distance_to(p) < 9.5):
			continue
		taken.append(p)
		var sz := Vector3(rng.randf_range(4.5, 7.5), rng.randf_range(2.8, 4.2), rng.randf_range(3.8, 5.0))
		var bs := Basis(Vector3.UP, rng.randf_range(-0.25, 0.25))
		var base := Vector3(p.x, h - 0.3, p.y)
		walls[0 if rng.randf() < 0.65 else 1].append(Transform3D(bs.scaled_local(sz), base + Vector3(0, sz.y * 0.5, 0)))
		roofs.append(Transform3D(bs.scaled_local(Vector3(sz.x + 0.5, sz.y * 0.55, sz.z + 0.5)), base + Vector3(0, sz.y + sz.y * 0.275, 0)))
		for wx in [-0.28, 0.28]:
			for side in [-1.0, 1.0]:
				wins.append(Transform3D(bs, base + bs * Vector3(wx * sz.x, sz.y * 0.55, side * (sz.z * 0.5 + 0.02))))
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.add_child(cs)
		sb.transform = Transform3D(bs, base + Vector3(0, sz.y * 0.5, 0))
		host.add_child(sb)
	_multi(host, _box(Vector3.ONE), _mat(Color(0.55, 0.07, 0.05)), walls[0])
	_multi(host, _box(Vector3.ONE), _mat(Color(0.87, 0.86, 0.82)), walls[1])
	var pr := PrismMesh.new()
	pr.size = Vector3.ONE
	_multi(host, pr, _mat(Color(0.09, 0.09, 0.1), 0.7), roofs)
	_multi(host, _box(Vector3(0.9, 1.0, 0.05)), _mat(Color(0.12, 0.17, 0.22), 0.15), wins, false, 220.0)
	# جسر على البحيرة
	var deck := []
	var rails := []
	var piers := []
	var bx := g.x + 55.0
	var y := BiomeWorld.WL + 3.2
	for i in range(30):
		var z := g.y - 24.0 + i * 4.3
		deck.append(Transform3D(Basis(), Vector3(bx, y, z)))
		for s in [-2.3, 2.3]:
			rails.append(Transform3D(Basis(), Vector3(bx + s, y + 0.7, z)))
		if i % 3 == 0:
			piers.append(Transform3D(Basis(), Vector3(bx, y - 4.0, z)))
	_multi(host, _box(Vector3(5.0, 0.45, 4.35)), _mat(Color(0.36, 0.35, 0.33)), deck)
	_multi(host, _box(Vector3(0.18, 1.0, 4.3)), _mat(Color(0.5, 0.48, 0.44)), rails)
	_multi(host, _box(Vector3(3.6, 8.0, 1.3)), _mat(Color(0.42, 0.4, 0.37)), piers)
	var db := StaticBody3D.new()
	var dc := CollisionShape3D.new()
	var ds := BoxShape3D.new()
	ds.size = Vector3(5.0, 0.45, 130.0)
	dc.shape = ds
	db.add_child(dc)
	db.position = Vector3(bx, y, g.y - 24.0 + 29 * 4.3 * 0.5)
	host.add_child(db)
	# صخور الضفاف والجدول
	var rock := SphereMesh.new()
	rock.radius = 1.0
	rock.height = 1.4
	rock.radial_segments = 7
	rock.rings = 4
	var rocks := []
	for t in range(1400):
		var p := g + Vector2(rng.randf_range(-195, 115), rng.randf_range(-35, 115))
		var h := BiomeWorld.h_at(p.x, p.y)
		var near := stream_d(p - g)
		if (h > BiomeWorld.WL - 0.6 and h < BiomeWorld.WL + 0.5) or (near > 2.0 and near < 6.0 and rng.randf() < 0.5):
			var s := rng.randf_range(0.3, 1.3)
			rocks.append(Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.8, s)), Vector3(p.x, h, p.y)))
	_multi(host, rock, _mat(Color(0.3, 0.29, 0.27)), rocks, false, 400.0)
	# ماء الجدول
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for i in range(STREAM.size() - 1):
		for k in range(10):
			var w: Vector2 = g + (STREAM[i] as Vector2).lerp(STREAM[i + 1], k / 10.0)
			pts.append(w)
	for i in range(pts.size() - 1):
		var dir: Vector2 = (pts[i + 1] - pts[i]).normalized()
		var n := Vector2(-dir.y, dir.x) * 2.6
		var q: Array = []
		for v in [pts[i] - n, pts[i] + n, pts[i + 1] - n, pts[i + 1] + n]:
			var mid: Vector2 = pts[i] if q.size() < 2 else pts[i + 1]
			q.append(Vector3(v.x, maxf(BiomeWorld.h_at(mid.x, mid.y) + 0.45, BiomeWorld.WL), v.y))
		for k in [0, 1, 2, 1, 3, 2]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q[k])
	var wm := _mat(Color(0.05, 0.22, 0.22, 0.85), 0.05)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var smi := MeshInstance3D.new()
	smi.mesh = st.commit()
	smi.material_override = wm
	host.add_child(smi)
	# عشب وسرخس وأزهار Poly Haven الجاهزة
	for spec in [["grass_medium_01", 900], ["grass_bermuda_01", 700], ["fern_02", 260], ["flower_gazania", 220], ["celandine_01", 220]]:
		var parts := BiomeWorld._ph(spec[0])
		if parts.is_empty():
			continue
		var xfs := []
		for t in range(int(spec[1] * BiomeWorld.DENS)):
			var p := g + Vector2(rng.randf_range(-200, -30), rng.randf_range(-55, 110))
			var h := BiomeWorld.h_at(p.x, p.y)
			if h < BiomeWorld.WL + 0.6 or stream_d(p - g) < 3.0:
				continue
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 2.0)), Vector3(p.x, h - 0.03, p.y)))
		BiomeWorld._mm_parts(host, parts, xfs, 110.0, false)
	# أشجار: غابات على السفوح وصفوف حور بجانب الجدول وقوارب
	var kit: Dictionary = Towns.kit()
	var batch := {}
	var trees := 0
	for t in range(4200):
		if trees >= 700:
			break
		var p := g + Vector2(rng.randf_range(-230, 230), rng.randf_range(-210, 220))
		var h := BiomeWorld.h_at(p.x, p.y)
		var rel := p - g
		var near := stream_d(rel)
		if h < BiomeWorld.WL + 0.8 or h > 30.0 or BiomeWorld.slope_at(p.x, p.y) > 0.4 or near < 5.0:
			continue
		if taken.any(func(o): return o.distance_to(p) < 7.0) or absf(p.x - bx) < 6.0:
			continue
		_n.frequency = 0.03
		if _n.get_noise_2d(p.x, p.y) < 0.08 and not (near < 24.0 and rng.randf() < 0.45):
			continue
		Towns.put(batch, "Tree%d" % (rng.randi() % 3), p, rng.randf() * TAU, rng.randf_range(0.8, 1.5), -0.1)
		trees += 1
	for bp in [Vector2(-10, 25), Vector2(20, 60), Vector2(-35, 55), Vector2(75, 30)]:
		Towns.put(batch, "Boat", g + bp, rng.randf() * TAU, 1.3, BiomeWorld.WL + 0.05 - BiomeWorld.h_at(g.x + bp.x, g.y + bp.y))
	Towns.flush(host, kit, batch)
	_clouds(host, g, rng)
	return taken.size()

static func _clouds(host: Node3D, g: Vector2, rng: RandomNumberGenerator) -> void:
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.55))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tx
	m.albedo_color = Color(0.93, 0.94, 0.97)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_fog = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var xfs := []
	for k in range(14):
		var at: Vector2 = g + [Vector2(-90, 190), Vector2(60, 205), Vector2(180, 80), Vector2(0, -190)][k % 4] + Vector2(rng.randf_range(-70, 70), rng.randf_range(-30, 30))
		for j in range(6):
			var s := rng.randf_range(28.0, 60.0)
			xfs.append(Transform3D(Basis().scaled(Vector3(s, s * 0.55, s)), Vector3(at.x + rng.randf_range(-30, 30), rng.randf_range(58, 78), at.y + rng.randf_range(-20, 20))))
	_multi(host, q, m, xfs, false, 1500.0)
