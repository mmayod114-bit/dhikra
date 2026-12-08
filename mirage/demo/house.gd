extends Node3D
# تجربة: بيت حوشي من خامات Poly Haven (assets55) عبر MatLib. تشغيل: godot --path mirage res://demo/house.tscn -- --shot

const Y0 := 0.45
var shots := []
var fr := 0

func box(sz: Vector3, pos: Vector3, mat: String, uv := 0.5, rot := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = MatLib.mat(mat, uv)
	m.position = pos
	m.rotation.y = rot
	add_child(m)
	return m

func wall_with_openings(x0: float, x1: float, z: float, h: float, t: float, mat: String, holes: Array) -> void:
	# holes: [[cx, w, y0, y1]] على امتداد X؛ يُبنى الجدار قطعًا حول الفتحات
	var cuts := [x0]
	var segs := []
	var cur := x0
	holes.sort_custom(func(a, b): return a[0] < b[0])
	for hl in holes:
		var a: float = hl[0] - hl[1] * 0.5
		var b: float = hl[0] + hl[1] * 0.5
		if a > cur:
			segs.append([cur, a, 0.0, h])
		if hl[2] > 0.0:
			segs.append([a, b, 0.0, hl[2]])
		if hl[3] < h:
			segs.append([a, b, hl[3], h])
		cur = b
	if cur < x1:
		segs.append([cur, x1, 0.0, h])
	for s in segs:
		var w: float = s[1] - s[0]
		var hh: float = s[3] - s[2]
		box(Vector3(w, hh, t), Vector3((s[0] + s[1]) * 0.5, (s[2] + s[3]) * 0.5 + Y0, z), mat, 0.5)

func _ready() -> void:
	var W := 10.0
	var D := 8.0
	var H := 3.4
	var T := 0.45
	# سماء وإضاءة
	var env := Environment.new()
	var sky := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.25, 0.46, 0.78)
	pm.sky_horizon_color = Color(0.72, 0.78, 0.84)
	pm.ground_horizon_color = Color(0.72, 0.7, 0.64)
	pm.ground_bottom_color = Color(0.3, 0.27, 0.22)
	pm.sun_angle_max = 25.0
	sky.sky_material = pm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_exposure = 0.8
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = false
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.78, 0.65)
	env.fog_density = 0.0015
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	# أرض: زقاق مرصوف + حوش حجري + مرجة
	box(Vector3(60, 0.3, 60), Vector3(0, -0.15, 0), "cobblestone_floor_01", 0.35)
	box(Vector3(W + 6, 0.12, 5), Vector3(0, 0.02, D * 0.5 + 2.6), "stone_tiles_02", 0.4)
	box(Vector3(14, 0.1, 8), Vector3(-17, 0.03, 3), "grass_ground", 0.25)
	# أساس حجري وجدران
	box(Vector3(W + 0.8, 0.45, D + 0.8), Vector3(0, 0.22, 0), "rock_wall_06", 0.4)
	# أرضية داخلية
	box(Vector3(W - T, 0.1, D - T), Vector3(0, 0.5, 0), "terracotta_floor_tiles", 0.5)
	var y0 := Y0
	# الجدار الأمامي (z موجب) بباب ونافذتين
	wall_with_openings(-W * 0.5, W * 0.5, D * 0.5, H, T, "sandstone_cracks",
		[[0.0, 1.5, 0.0, 2.5], [-3.2, 1.2, 1.0, 2.4], [3.2, 1.2, 1.0, 2.4]])
	wall_with_openings(-W * 0.5, W * 0.5, -D * 0.5, H, T, "sandstone_cracks", [[0.0, 1.2, 1.0, 2.4]])
	# الجانبان
	box(Vector3(T, H, D), Vector3(-W * 0.5, H * 0.5 + y0, 0), "sandstone_cracks", 0.5)
	box(Vector3(T, H, D), Vector3(W * 0.5, H * 0.5 + y0, 0), "sandstone_cracks", 0.5)
	# جدار داخلي من الجص التالف
	box(Vector3(0.25, H, D * 0.55), Vector3(-1.2, H * 0.5 + y0, -D * 0.22), "damaged_plaster", 0.5)
	# سقف: عوارض خشبية + بلاطة + حاجز
	for i in range(11):
		box(Vector3(0.3, 0.4, D + 0.6), Vector3(-W * 0.5 + 0.5 + i * (W - 1.0) / 10.0, H + y0 - 0.05, 0), "dark_wood", 0.6)
	box(Vector3(W + 0.4, 0.3, D + 0.4), Vector3(0, H + y0 + 0.3, 0), "old_wood_floor", 0.4)
	box(Vector3(W + 0.6, 0.55, 0.3), Vector3(0, H + y0 + 0.7, D * 0.5 + 0.1), "sandstone_cracks", 0.5)
	box(Vector3(W + 0.6, 0.55, 0.3), Vector3(0, H + y0 + 0.7, -D * 0.5 - 0.1), "sandstone_cracks", 0.5)
	box(Vector3(0.3, 0.55, D + 0.2), Vector3(-W * 0.5 - 0.1, H + y0 + 0.7, 0), "sandstone_cracks", 0.5)
	box(Vector3(0.3, 0.55, D + 0.2), Vector3(W * 0.5 + 0.1, H + y0 + 0.7, 0), "sandstone_cracks", 0.5)
	# باب خشبي بإطار ونوافذ بشبك معدني صدئ
	var door := box(Vector3(1.4, 2.4, 0.12), Vector3(0, 0, 0), "rough_wood", 0.6, 0.0)
	door.position = Vector3(-0.7 + cos(deg_to_rad(-75.0)) * 0.7, 1.2 + y0 + 0.05, D * 0.5 - 0.05 - sin(deg_to_rad(-75.0)) * 0.7 * -1.0)
	door.rotation.y = deg_to_rad(75.0)
	box(Vector3(1.7, 0.18, 0.5), Vector3(0, 2.55 + y0, D * 0.5), "dark_wood", 0.6)
	for xx in [-3.2, 3.2]:
		box(Vector3(1.3, 0.08, 0.1), Vector3(xx, 1.0 + y0, D * 0.5 + 0.1), "dark_wood", 0.6)
		for k in range(5):
			box(Vector3(0.04, 1.4, 0.04), Vector3(xx - 0.5 + k * 0.25, 1.7 + y0, D * 0.5 + 0.05), "rusty_metal_02", 1.0)
	# أثاث: طاولة خشب قديم + مزهرية نحاسية
	box(Vector3(2.2, 0.12, 1.0), Vector3(3.0, 1.15, -2.0), "old_wood_floor", 0.6)
	for lx in [-0.95, 0.95]:
		for lz in [-0.4, 0.4]:
			box(Vector3(0.12, 0.65, 0.12), Vector3(3.0 + lx, 0.83, -2.0 + lz), "dark_wood", 0.6)
	var vs := MatLib.model("brass_vase_01")
	if vs != null:
		var v := vs.instantiate() as Node3D
		v.position = Vector3(3.0, 1.21, -2.0)
		v.scale = Vector3.ONE * 1.6
		add_child(v)
	# صناديق معدن صدئ في الزقاق
	box(Vector3(1.0, 1.0, 1.0), Vector3(7.5, 0.5, 7.0), "rusty_metal_02", 0.7, 0.4)
	box(Vector3(0.8, 0.8, 0.8), Vector3(7.7, 1.4, 6.9), "rusty_metal_02", 0.7, 0.9)
	# مصابيح داخلية
	for p in [Vector3(-3.5, 3.0, 0), Vector3(3.0, 3.0, -1.5)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color(1.0, 0.8, 0.5)
		l.light_energy = 2.0
		l.omni_range = 7.0
		l.shadow_enabled = true
		add_child(l)
	# كاميرا
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.fov = 62
	add_child(cam)
	shots = [
		[Vector3(11.0, 3.2, 15.0), Vector3(0.0, 2.2, 0.0), "house_ext"],
		[Vector3(-1.0, 1.9, 3.2), Vector3(3.0, 1.2, -2.0), "house_in"],
		[Vector3(-9.0, 7.5, 12.0), Vector3(0.0, 2.0, 0.0), "house_high"],
	]

func _process(_d: float) -> void:
	fr += 1
	var cam: Camera3D = get_node("Cam")
	var idx := fr / 14 - 1
	if idx >= shots.size():
		get_tree().quit()
		return
	if idx < 0:
		return
	if fr % 14 == 0:
		cam.global_position = shots[idx][0]
		cam.look_at(shots[idx][1])
	if fr % 14 == 10:
		get_viewport().get_texture().get_image().save_png("/tmp/%s.png" % shots[idx][2])
