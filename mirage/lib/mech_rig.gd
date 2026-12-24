class_name MechRig
extends Node3D
## آلة تتحول بين مركبة (أربع عجلات) وآلة واقفة على عجلتين بأدوات. النموذج من tools/blender/rig.py.
## المقدمة +Z، وأسفل العجلات عند y = 0.

var robot := true            ## الوضع المطلوب
var _m := 1.0                ## 0 مركبة، 1 واقفة
var _t := 0.0
var _n := {}
var _dust: CPUParticles3D

func _init() -> void:
	var g: Node3D = (load("res://assets/rig.glb") as PackedScene).instantiate()
	add_child(g)
	for k in ["Body", "Mast", "Scan", "Drill", "Saw", "FArm_L", "FArm_R", "Tool_L", "Tool_R", "Fore_L", "Fore_R",
			"RWheel_L", "RWheel_R", "FWheel_L", "FWheel_R", "Wing_L", "Wing_R", "Crane", "Blade", "Hammer", "Top", "Mid", "Digger", "Elbow"]:
		var nd := g.find_child(k, true, false) as Node3D
		if nd == null:
			push_error("MechRig: عقدة مفقودة " + k)
			nd = Node3D.new()
			g.add_child(nd)
		_n[k] = nd
	for x in [-0.2, 0.2]: # كشافان أماميان ليلًا
		var sp := SpotLight3D.new()
		sp.position = Vector3(x, 0.62, 0.45)
		sp.rotation = Vector3(-0.12, PI, 0.0)
		sp.spot_range = 22.0
		sp.spot_angle = 30.0
		sp.light_energy = 3.0
		sp.light_color = Color(0.92, 0.95, 1.0)
		sp.add_to_group("night_lights")
		add_child(sp)
	_dust = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var mt := StandardMaterial3D.new()
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gr
	mt.albedo_texture = gt
	q.material = mt
	_dust.mesh = q
	_dust.amount = 24
	_dust.lifetime = 0.9
	_dust.local_coords = false
	_dust.position = Vector3(0, 0.08, -0.55)
	_dust.direction = Vector3(0, 1, -1)
	_dust.initial_velocity_min = 0.3
	_dust.initial_velocity_max = 1.0
	_dust.gravity = Vector3(0, 0.25, 0)
	_dust.color = Color(0.55, 0.46, 0.34, 0.4)
	_dust.emitting = false
	add_child(_dust)
	animate(0.0, false, true, 10.0)

func toggle() -> void:
	robot = not robot

## تُستدعى كل إطار فيزيائي: السرعة الأفقية م/ث، والتسلق، والملامسة للأرض.
func animate(speed: float, climbing: bool, grounded: bool, dt: float) -> void:
	_t += dt
	_m = move_toward(_m, 1.0 if (robot or climbing) else 0.0, dt * 1.8)
	var m := smoothstep(0.0, 1.0, _m)
	var run := clampf(speed / 6.0, 0.0, 1.0)
	var k := minf(1.0, dt * 9.0)
	var body: Node3D = _n["Body"]
	var lean := 0.22 * run if not climbing else 0.45
	body.rotation.x = lerp_angle(body.rotation.x, (-1.45 + lean) * m, k)
	body.position.y = 0.30 + sin(_t * 11.0) * 0.006 * run
	(_n["Mast"] as Node3D).rotation.x = 1.45 * smoothstep(0.55, 1.0, _m)
	var open := smoothstep(0.35, 0.8, _m)
	for i in 2: # الدروع تنزلق خارج العجلات ثم تميل
		var wg: Node3D = _n[["Wing_L", "Wing_R"][i]]
		var sd := -1.0 if i == 0 else 1.0
		wg.position.x = sd * lerpf(0.27, 0.62, open)
		wg.rotation.z = -sd * 0.55 * open
	(_n["Crane"] as Node3D).rotation.x = -0.55 * smoothstep(0.6, 1.0, _m) # ترتفع آخرًا
	(_n["Blade"] as Node3D).rotation.x = 1.2 * smoothstep(0.0, 0.4, _m)   # تنطوي أولًا
	(_n["Hammer"] as Node3D).position.z = 0.14 + (absf(sin(_t * 30.0)) * 0.05 if climbing else 0.0)
	# العمود التلسكوبي: يطول الجسم من ارتفاع مركبة إلى قامة شخص
	var up := smoothstep(0.3, 0.9, _m)
	(_n["Top"] as Node3D).position.z = 0.72 * up
	(_n["Mid"] as Node3D).position.z = 0.36 * up
	var dig := smoothstep(0.7, 1.0, _m)
	(_n["Digger"] as Node3D).rotation.x = -0.9 * dig + (sin(_t * 5.0) * 0.25 if climbing else 0.0)
	(_n["Elbow"] as Node3D).rotation.x = 1.3 * dig
	_dust.emitting = grounded and speed > 1.5
	for i in 2:
		var s: String = ["L", "R"][i]
		var side := -1.0 if i == 0 else 1.0
		var ph := _t * 7.0 + PI * i
		var arm := 1.15
		var tool := -1.2
		var fore := 2.2
		if climbing:
			arm = -0.2 + sin(ph) * 0.45
			tool = 2.9 + sin(ph) * 0.3
			fore = 0.2 + maxf(0.0, -sin(ph)) * 0.6
		elif not grounded:
			arm = 0.7
			tool = -0.6
		var fa: Node3D = _n["FArm_" + s]
		fa.rotation.x = lerp_angle(fa.rotation.x, arm * m, k)
		fa.rotation.z = side * 0.12 * m
		var tl: Node3D = _n["Tool_" + s]
		tl.position.x = side * lerpf(0.33, 0.62, minf(1.0, m * 2.0)) # تنزلق للخارج أولًا
		tl.rotation.x = lerp_angle(tl.rotation.x, tool * m, k)
		var fr: Node3D = _n["Fore_" + s]
		fr.rotation.x = lerp_angle(fr.rotation.x, fore * m, k)
	var roll := (3.0 if climbing else speed / 0.3) * dt
	for w in ["RWheel_L", "RWheel_R", "FWheel_L", "FWheel_R"]:
		(_n[w] as Node3D).rotate_x(roll)
	(_n["Scan"] as Node3D).rotate_y(1.4 * dt)
	var work := 18.0 if climbing else 0.0
	(_n["Drill"] as Node3D).rotate_z(work * dt)
	(_n["Saw"] as Node3D).rotate_x(work * dt)
