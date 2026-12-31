class_name MechRig
extends Node3D
## آلة تتحول بين مركبة (أربع عجلات) وآلة واقفة على عجلتين بأدوات. النموذج من tools/blender/rig.py.
## المقدمة +Z، وأسفل العجلات عند y = 0.

var robot := true            ## الوضع المطلوب
var _m := 1.0                ## 0 مركبة، 1 واقفة
var _t := 0.0
var _n := {}
var _dust: CPUParticles3D
var _bot: Node3D
var _parts: Array = [] # [عقدة، موضع الوقوف]
var _walk := 0.0
var _sparks: CPUParticles3D
var _atk := 0.0
var _land := 0.0
var _air := false
var _stride := 0.0 # 0 وقوف .. 1 جري، منعَّم

signal morphed(to_robot: bool) ## لحظة ارتطام التحوّل بالأرض

# مدة كل ضربة في السلسلة: قطرية، ردّ خلفي، دكّة علوية
const ATK := [0.50, 0.42, 0.58]
var _wc := 1.0 # وزن الحركة المسجلة مقابل الإجرائية
var _cyc := 0.0 # طور المشي 0..1
var _airw := 0.0
var _combat_t := 0.0
var _hurt_t := 0.0
static var _clips := {}
var mantle := -1.0 # 0..1 أثناء الارتقاء فوق الحافة
var _cph := 0.0 # طور التسلق: يتقدم بالمسافة لا بالزمن
var _cwas := Vector3.ZERO
var _sm: Array = [] # تنعيم أخير لكل قطعة: لا قفزة بين أي حالتين
var _step := 0
var _g: Node3D
var _lean_f := Spring.new(2.6, 0.55)
var _lean_s := Spring.new(2.4, 0.5)
var _twist := Spring.new(3.2, 0.6)
var _dip := Spring.new(3.6, 0.35) # انضغاط الهبوط
var _arm := Spring.new(3.0, 0.5)
var _was := Vector3.INF
var _vel := Vector2.ZERO
var _yaw := 0.0
var _fall := 0.0
var _last_robot := true
var _trail: MeshInstance3D
const UPPER := ["P_chest", "P_engine", "P_exhaust_L", "P_exhaust_R", "P_turret"]

func _init() -> void:
	var g: Node3D = (load("res://assets/rig.glb") as PackedScene).instantiate()
	add_child(g)
	_g = g
	for k in ["Body", "Mast", "Scan", "Drill", "Saw", "FArm_L", "FArm_R", "Tool_L", "Tool_R", "Fore_L", "Fore_R",
			"RWheel_L", "RWheel_R", "FWheel_L", "FWheel_R", "Wing_L", "Wing_R", "Crane", "Blade", "Hammer", "Top", "Mid", "Digger", "Elbow", "Shield", "Blade2", "Fan", "Engine"]:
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
	_sparks = CPUParticles3D.new() # شرر أثناء التحوّل
	var sq := BoxMesh.new()
	sq.size = Vector3(0.012, 0.05, 0.012)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1.0, 0.75, 0.25)
	sq.material = sm
	_sparks.mesh = sq
	_sparks.amount = 40
	_sparks.lifetime = 0.45
	_sparks.position = Vector3(0, 0.7, 0)
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.4
	_sparks.direction = Vector3(0, 1, 0)
	_sparks.spread = 180.0
	_sparks.initial_velocity_min = 1.0
	_sparks.initial_velocity_max = 3.0
	_sparks.particle_flag_align_y = true
	_sparks.emitting = false
	add_child(_sparks)
	_bot = find_child("Bot", true, false)
	for c in _bot.get_children():
		_parts.append([c, (c as Node3D).position])
	animate(0.0, false, true, 10.0)

## ضربة أو رمي: تحضير ثم هوي ثم رجوع. step يحدد شكلها في السلسلة
func strike(step := 0) -> void:
	if _atk <= 0.0 or _atk < 0.12:
		_step = step % 3
		_atk = ATK[_step]
		_combat_t = 5.0
		_slash_arc()

## تُستدعى عند تلقّي ضربة
func flinch() -> void:
	_hurt_t = 0.45

# ——— حركات بشرية محوّلة لمفاصل الآلة: [ارتفاع الحوض، 10 دورانات] ———
static func _clip(name: String) -> Array:
	if not _clips.has(name):
		var raw: Array = AnimData.CLIPS[name]
		var frames := []
		for i in raw.size() / AnimData.W:
			var o: int = i * AnimData.W
			var f := [float(raw[o])]
			for j in 10:
				var k := o + 1 + j * 4
				f.append(Quaternion(raw[k], raw[k + 1], raw[k + 2], raw[k + 3]).normalized())
			frames.append(f)
		_clips[name] = frames
	return _clips[name]

static func _at(name: String, u: float, loop := true) -> Array:
	var c := _clip(name)
	var n := c.size()
	var x := fposmod(u, 1.0) * (n - 1) if loop else clampf(u, 0.0, 1.0) * (n - 1)
	var i := int(x)
	return _mix(c[i], c[mini(i + 1, n - 1)], x - i)

static func _mix(a: Array, b: Array, w: float) -> Array:
	if w <= 0.001:
		return a
	if w >= 0.999:
		return b
	var out := [lerpf(a[0], b[0], w)]
	for j in range(1, 11):
		out.append((a[j] as Quaternion).slerp(b[j], w))
	return out

func _clip_pose(speed: float, grounded: bool, climbing: bool, dt: float) -> Array:
	var run := smoothstep(2.0, 4.5, speed)
	var fast := smoothstep(6.0, 8.5, speed)
	_cyc = fposmod(_cyc + dt * speed / lerpf(lerpf(1.8, 3.2, run), 4.4, fast), 1.0)
	_combat_t = maxf(0.0, _combat_t - dt)
	var rest := _at("guard" if _combat_t > 0.0 else "idle", _t / (2.1 if _combat_t > 0.0 else 3.1))
	var p := _mix(rest, _at("walk", _cyc), smoothstep(0.15, 1.4, speed))
	p = _mix(p, _at("jog", _cyc), run)
	p = _mix(p, _at("sprint", _cyc), fast)
	_airw = move_toward(_airw, 0.0 if grounded or climbing else 1.0, dt * 8.0)
	p = _mix(p, _at("air", _t / 3.0), _airw)
	if _land > 0.0:
		p = _mix(p, _at("land", 1.0 - _land / 0.3, false), sin(_land / 0.3 * PI) * (1.0 - smoothstep(1.0, 4.0, speed) * 0.6))
	if _atk > 0.0 and _step < 2:
		var u: float = 1.0 - _atk / ATK[_step]
		var a := _at("slash" if _step == 0 else "jab", u, false)
		var w := clampf(minf(u * 7.0, (1.0 - u) * 4.0), 0.0, 1.0)
		var full := _mix(p, a, w)
		# أثناء الجري تبقى الساقان تجريان
		var legs := smoothstep(1.0, 3.0, speed)
		for j in range(7, 11):
			full[j] = (full[j] as Quaternion).slerp(p[j], legs)
		p = full
	if _hurt_t > 0.0:
		var h := _at("hit", 1.0 - _hurt_t / 0.45, false)
		var w := sin(_hurt_t / 0.45 * PI)
		p = p.duplicate()
		for j in [1, 2]:
			p[j] = (p[j] as Quaternion).slerp(h[j], w)
	return p

# دوران حول مفصل: مزيج الإجرائي والمسجل
func _jq(at: Vector3, proc: Vector3, clip: Quaternion, w: float) -> Transform3D:
	var q := Quaternion.from_euler(proc).slerp(clip, w)
	return Transform3D(Basis.IDENTITY, at) * Transform3D(Basis(q), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -at)

func busy() -> bool:
	return _atk > 0.12

# قوس ضوئي يتبع النصل ويتلاشى
func _slash_arc() -> void:
	if _trail != null:
		_trail.queue_free()
	var mesh := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, m)
	for i in 17:
		var k := i / 16.0
		var a := lerpf(-1.9, 1.9, k)
		var fade := sin(k * PI) * k
		for r: float in [0.9, 1.9]:
			mesh.surface_set_color(Color(1.0, 0.78, 0.4, fade * (0.9 if r > 1.0 else 0.15)))
			mesh.surface_add_vertex(Vector3(sin(a) * r, 0, cos(a) * r))
	mesh.surface_end()
	_trail = MeshInstance3D.new()
	_trail.mesh = mesh
	_trail.position = Vector3(0, 1.15, 0.2)
	_trail.rotation = Vector3(0, 0.0, [0.55, -0.55, 1.45][_step])
	_trail.scale = Vector3.ONE * (1.35 if _step == 2 else 1.0)
	_trail.visible = false
	add_child(_trail)
	var tr := _trail
	var tw := tr.create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(ATK[_step] * 0.3)
	tw.tween_callback(func(): tr.visible = true)
	tw.tween_property(tr, "rotation:y", (-1.0 if _step != 1 else 1.0), ATK[_step] * 0.3).from(1.0 if _step != 1 else -1.0)
	tw.tween_property(tr, "transparency", 1.0, 0.14)
	tw.tween_callback(tr.hide)

# الوزن: ميل مع التسارع والانعطاف، وانضغاط عند الهبوط، وقفزة التحوّل
func _physics_feel(grounded: bool, dt: float) -> void:
	if dt <= 0.0 or not is_inside_tree():
		return
	var p := global_position
	if _was == Vector3.INF or p.distance_to(_was) > 4.0:
		_was = p
	var d := (p - _was) / dt
	_was = p
	var v := Vector2(d.x, d.z)
	var acc := (v - _vel) / dt
	_vel = v
	var fwd := Vector2(global_basis.z.x, global_basis.z.z).normalized()
	var yaw := atan2(fwd.x, fwd.y)
	var turn := angle_difference(_yaw, yaw) / dt
	_yaw = yaw
	_lean_f.step(clampf(acc.dot(fwd) * 0.008, -0.28, 0.28), dt)
	_lean_s.step(clampf(-turn * v.length() * 0.006 + acc.dot(Vector2(fwd.y, -fwd.x)) * 0.004, -0.25, 0.25), dt)
	_twist.step(clampf(-turn * 0.05, -0.45, 0.45), dt)
	if grounded and _fall > 3.0:
		_dip.v -= minf(_fall, 14.0) * 0.16
		_fall = 0.0
	if not grounded:
		_fall = maxf(_fall, -d.y)
	_dip.step(0.0, dt)
	# التحوّل: انكماش تمهيدي، قفزة، ثم ارتطام
	var moving := _m > 0.001 and _m < 0.999
	var hop := sin(_m * PI) if moving else 0.0
	var squash := 1.0 - 0.16 * sin(clampf(_m * 5.0 if robot else (1.0 - _m) * 5.0, 0.0, 1.0) * PI) if moving else 1.0
	_g.position.y = hop * 0.55 + minf(0.0, _dip.x) * 0.5
	var s := squash * (1.0 + clampf(_dip.x, -0.14, 0.1))
	_g.scale = Vector3(1.0 / sqrt(s), s, 1.0 / sqrt(s))
	_g.rotation.x = _lean_f.x * (1.0 - _m * 0.6)
	_g.rotation.z = _lean_s.x
	if not moving and _last_robot != robot:
		_last_robot = robot
		_dip.v -= 2.4
		morphed.emit(robot)

# دوران حول مفصل
static func _joint(at: Vector3, x: float, y := 0.0, z := 0.0) -> Transform3D:
	return Transform3D(Basis.IDENTITY, at) * Transform3D(Basis.from_euler(Vector3(x, y, z)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -at)

## هيكل إجرائي: كل قطعة تتبع سلسلة مفاصلها (ورك←ركبة←كاحل، خصر←كتف←مرفق). الدوران السالب حول X يقدّم الطرف.
func _pose(speed: float, climbing: bool, grounded: bool, dt: float) -> void:
	_stride = move_toward(_stride, clampf(speed / 5.0, 0.0, 1.0) if grounded else 0.0, dt * 4.0)
	if grounded and _air:
		_land = 0.3
	_air = not grounded and not climbing
	_land = maxf(0.0, _land - dt)
	_atk = maxf(0.0, _atk - dt)
	_hurt_t = maxf(0.0, _hurt_t - dt)
	var c := _clip_pose(speed, grounded, climbing, dt)
	_wc = move_toward(_wc, 0.0 if climbing or mantle >= 0.0 or (_atk > 0.0 and _step == 2) else 1.0, dt * 9.0)
	var k := _wc
	var r := _stride
	var idle := 1.0 - r
	var ph := _walk * 1.9
	var breath := sin(_t * 1.7)
	var shift := sin(_t * 0.45) * idle # نقل الثقل بين القدمين
	var crouch := clampf(-_dip.x, -0.04, 0.24)
	# تحضير بطيء (-1)، هوي خاطف (+1)، ثم رجوع متمهل
	var wind := 0.0
	if _atk > 0.0:
		var u: float = 1.0 - _atk / ATK[_step]
		if u < 0.34:
			wind = -ease(u / 0.34, 0.4)
		elif u < 0.52:
			wind = lerpf(-1.0, 1.15, ease((u - 0.34) / 0.18, 2.6))
		else:
			wind = lerpf(1.15, 0.0, ease((u - 0.52) / 0.48, -1.8))
	var cut := maxf(0.0, wind)
	var back := maxf(0.0, -wind)
	var yaw_atk: float = [-0.65, 0.75, -0.15][_step] * wind
	if _step == 2: # الدكّة: الجسم يرتفع ثم يهوي
		crouch += cut * 0.14 - back * 0.08
	var root := Transform3D(Basis.IDENTITY, Vector3(shift * 0.035 * (1.0 - k), lerpf(absf(sin(ph)) * 0.075 * r + breath * 0.008 * idle - 0.015, clampf(c[0], -0.25, 0.15), k) - crouch, cut * 0.14 - back * 0.08))
	var waist := Vector3(0, 0.99, 0)
	var sp_proc := Quaternion.from_euler(Vector3(-0.07 * idle + 0.2 * r + breath * 0.012 + crouch * 1.2 + _lean_f.x * 0.7 + cut * (0.55 if _step == 2 else 0.22) - back * (0.3 if _step == 2 else 0.05),
		sin(ph) * 0.16 * r + yaw_atk + _twist.x + shift * 0.05, -shift * 0.025 - _lean_s.x * 0.5))
	var sp_clip := Quaternion.from_euler(Vector3(_lean_f.x * 0.6 + crouch, _twist.x * 0.6, -_lean_s.x * 0.5)) * Quaternion.IDENTITY.slerp(c[1], 0.55) # جذع الآلة ثقيل فنخفف ميله
	var spine := root * Transform3D(Basis.IDENTITY, waist) * Transform3D(Basis(sp_proc.slerp(sp_clip, k)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -waist)
	var head := spine * _jq(Vector3(0, 1.62, 0), Vector3(-0.04 * idle - 0.1 * r, sin(_t * 0.62) * 0.55 * sin(_t * 0.21) * idle - yaw_atk * 0.6 - _twist.x * 0.7, 0), c[2], k)
	for i in _parts.size():
		var n: Node3D = _parts[i][0]
		var rest: Vector3 = _parts[i][1]
		var nm := String(n.name)
		var sd := -1.0 if rest.x < 0.0 else 1.0
		var leg_ph := ph + (PI if sd > 0.0 else 0.0)
		var chain := root
		if nm.begins_with("P_thigh") or nm.begins_with("P_shin") or nm.begins_with("P_foot"):
			# وقفة متباعدة، وقدم متقدمة قليلًا
			var hip := -sin(leg_ph) * 0.62 * r - 0.09 * sd * idle
			var knee := (maxf(0.0, cos(leg_ph)) * 1.25 + maxf(0.0, -cos(leg_ph)) * 0.18) * r + 0.07 * idle
			hip -= cut * (0.35 if sd < 0.0 else -0.25) # خطوة مع الضربة
			knee += cut * (0.3 if sd < 0.0 else 0.05)
			if _air:
				hip = -0.55 if sd < 0.0 else -0.1
				knee = 0.9 if sd < 0.0 else 0.5
			elif climbing:
				hip = -0.8 + sin(_cph - PI * 0.5 * sd) * 0.55
				knee = 1.15 - sin(_cph - PI * 0.5 * sd) * 0.45
			if mantle >= 0.0: # ركبة ترتفع على الحافة ثم ينهض
				var lift := sin(clampf((mantle - 0.25) / 0.75, 0.0, 1.0) * PI)
				hip = -lift * (1.6 if sd > 0.0 else 0.7) - 0.15 * (1.0 - mantle)
				knee = lift * (1.9 if sd > 0.0 else 1.1) + 0.1
			hip -= crouch * 3.2
			knee += crouch * 6.0
			var splay := 0.085 * sd * idle
			var j := 7 if sd > 0.0 else 9
			var qh := Quaternion.from_euler(Vector3(hip, 0, splay)).slerp(Quaternion.from_euler(Vector3(-crouch * 3.2, 0, splay)) * (c[j] as Quaternion), k)
			var qk := Quaternion.from_euler(Vector3(knee, 0, 0)).slerp((c[j + 1] as Quaternion) * Quaternion.from_euler(Vector3(crouch * 6.0, 0, 0)), k)
			chain = root * _jq(Vector3(sd * 0.2, 0.93, 0), Vector3.ZERO, qh, 1.0)
			if not nm.begins_with("P_thigh"):
				chain *= _jq(Vector3(sd * 0.25, 0.52, 0), Vector3.ZERO, qk, 1.0)
			if nm.begins_with("P_foot"): # القدم توازي الأرض
				chain *= _jq(Vector3(sd * 0.28, 0.16, 0), Vector3.ZERO, (qh * qk).inverse(), 1.0 if grounded else 0.4)
			if k < 0.5 and idle > 0.5 and not _air and not climbing:
				chain.origin.y -= (root.origin.y + 0.015) * idle
		elif nm.begins_with("P_arm") or nm.begins_with("P_forearm") or nm.begins_with("P_shoulder") or nm == "P_shield" or nm == "P_sword":
			var sword := sd > 0.0
			var swing := sin(leg_ph) * 0.55 * r + _arm.x * (1.0 if sword else 0.6)
			var sh_x := swing - 0.08 * idle + breath * 0.02
			var el_x := (-0.38 if sword else -0.55) - 0.45 * r
			var sh_z := 0.13 * sd + breath * 0.012 * sd
			if _air:
				sh_x = -0.5
				sh_z = 0.45 * sd
			elif climbing:
				sh_x = -2.45 + sin(_cph + PI * 0.5 * sd) * 0.6
				el_x = -0.45 - maxf(0.0, -cos(_cph + PI * 0.5 * sd)) * 0.9
			if mantle >= 0.0: # اليدان تتشبثان ثم تدفعان للأسفل
				sh_x = lerpf(-2.7, -0.2, smoothstep(0.1, 0.75, mantle))
				el_x = -0.3 - sin(mantle * PI) * 1.2
			if sword and _atk > 0.0:
				match _step:
					0: # قطرية من أعلى اليمين
						sh_x = -2.3 * back - 0.9 * cut
						sh_z = 0.7 * back - 0.55 * cut
						el_x = -1.3 * back - 0.1
					1: # ردّ خلفي أفقي
						sh_x = -1.45 * back - 1.35 * cut
						sh_z = -0.5 * back + 0.85 * cut
						el_x = -0.9 * back - 0.08
					_: # دكّة علوية
						sh_x = -2.9 * back - 0.55 * cut
						sh_z = 0.12
						el_x = -0.9 * back - 0.05
			elif _atk > 0.0: # ذراع الترس تُوازن
				sh_x += 0.6 * cut - 0.8 * back if _step == 2 else -0.3 * back
				sh_z += 0.35 * sd * cut
			var j := 3 if sd > 0.0 else 5
			var out_z := 0.14 * sd # إبعاد الذراع عن الجذع العريض
			var qs := Quaternion.from_euler(Vector3(sh_x, 0, sh_z)).slerp(Quaternion.from_euler(Vector3(_arm.x, 0, out_z)) * (c[j] as Quaternion), k)
			if nm.begins_with("P_shoulder"):
				qs = Quaternion.IDENTITY.slerp(qs, 0.3)
			chain = spine * _jq(Vector3(sd * 0.46, 1.52, 0), Vector3.ZERO, qs, 1.0)
			if nm.begins_with("P_forearm") or nm == "P_shield" or nm == "P_sword":
				chain *= _jq(Vector3(sd * 0.57, 1.08, 0.04), Vector3(el_x, 0, 0), c[j + 1], k)
		elif nm == "P_turret":
			chain = head
		elif nm in UPPER:
			chain = spine
		var goal := chain * Transform3D(Basis.IDENTITY, rest)
		if i >= _sm.size():
			_sm.append(goal)
		_sm[i] = (_sm[i] as Transform3D).interpolate_with(goal, 1.0 - exp(-dt * (34.0 if _atk > 0.0 else 17.0)))
		n.transform = _sm[i]

func toggle() -> void:
	robot = not robot

## تُستدعى كل إطار فيزيائي: السرعة الأفقية م/ث، والتسلق، والملامسة للأرض.
func animate(speed: float, climbing: bool, grounded: bool, dt: float) -> void:
	_t += dt
	if is_inside_tree():
		if climbing:
			_cph += minf(global_position.distance_to(_cwas), 0.2) * 3.0
		_cwas = global_position
	_m = move_toward(_m, 1.0 if (robot or climbing) else 0.0, dt * 1.35)
	_arm.step(0.0, dt)
	_arm.v += _lean_f.v * dt * 6.0
	_physics_feel(grounded or climbing, dt)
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
	# الترس ينتقل من جانب المركبة إلى الأمام، والنصل يخرج للجانب
	var sw := smoothstep(0.45, 0.95, _m)
	var shield: Node3D = _n["Shield"]
	shield.position = Vector3(-0.36, 0.24, 0.30).lerp(Vector3(-0.66, -0.02, 0.20), sw)
	shield.rotation.z = 1.5708 * sw
	var blade: Node3D = _n["Blade2"]
	blade.position = Vector3(0.36, 0.22, 0.10).lerp(Vector3(0.66, -0.06, 0.16), sw)
	blade.rotation.z = TAU * sw # دورة كاملة أثناء الإشهار
	blade.rotation.x = (sin(_t * 9.0) * 0.5 if climbing else 0.0)
	(_n["Fan"] as Node3D).rotate_z((6.0 + speed * 4.0) * dt)
	var moving := _m > 0.02 and _m < 0.98
	_sparks.emitting = moving
	# ارتداد المحرك واهتزازه أثناء التحوّل
	(_n["Engine"] as Node3D).position.y = 0.34 + (sin(_t * 45.0) * 0.012 if moving else 0.0)
	# عند منتصف التحوّل تنفصل الصفائح من قلب المركبة وتتركّب بالتتابع من القدمين إلى الرأس
	var bot_on := _m > 0.45
	for c in _bot.get_parent().get_children():
		(c as Node3D).visible = (c == _bot) == bot_on
	if bot_on:
		_walk += dt * speed * 1.6
		var built := clampf((_m - 0.45) / 0.55, 0.0, 1.0)
		if built >= 1.0:
			_pose(speed, climbing, grounded, dt)
		else:
			_sm.clear()
			for i in _parts.size():
				var n: Node3D = _parts[i][0]
				var to: Vector3 = _parts[i][1]
				var delay := clampf(to.y / 1.8, 0.0, 1.0) * 0.45
				var u := clampf((built - delay) / 0.55, 0.0, 1.0) - 1.0
				var e := 1.0 + 2.7 * u * u * u + 1.7 * u * u # تجاوز ثم استقرار
				n.position = Vector3(to.x * 0.25, 0.35, to.z * 0.3).lerp(to, e)
				n.rotation = Vector3((1.0 - e) * 2.6, (1.0 - e) * signf(to.x) * 1.8, 0.0)
		for nm2: String in ["BWheel_L", "BWheel_R", "SWheel_L", "SWheel_R"]:
			var bw := _bot.find_child(nm2, true, false) as Node3D
			if bw != null:
				bw.rotation.x = _walk / 0.2
	_dust.emitting = grounded and speed > 1.5
	for i in 2:
		var s: String = ["L", "R"][i]
		var side := -1.0 if i == 0 else 1.0
		var ph := (_cph if climbing else _t * 7.0) + PI * i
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
