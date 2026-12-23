class_name MechRig
extends Node3D
## آلة تتحول بين مركبة (أربع عجلات) وآلة واقفة على عجلتين بأدوات. النموذج من tools/blender/rig.py.
## المقدمة +Z، وأسفل العجلات عند y = 0.

var robot := true            ## الوضع المطلوب
var _m := 1.0                ## 0 مركبة، 1 واقفة
var _t := 0.0
var _n := {}

func _init() -> void:
	var g: Node3D = (load("res://assets/rig.glb") as PackedScene).instantiate()
	add_child(g)
	for k in ["Body", "Mast", "Scan", "Drill", "Saw", "FArm_L", "FArm_R", "Tool_L", "Tool_R", "Fore_L", "Fore_R",
			"RWheel_L", "RWheel_R", "FWheel_L", "FWheel_R"]:
		var nd := g.find_child(k, true, false) as Node3D
		if nd == null:
			push_error("MechRig: عقدة مفقودة " + k)
			nd = Node3D.new()
			g.add_child(nd)
		_n[k] = nd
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
	(_n["Mast"] as Node3D).rotation.x = 1.45 * m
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
