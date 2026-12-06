extends Node3D
# المنقِّب: حي + آلة لاعب (منظور أول/ثالث) + قفز مزدوج، اندفاع، تسلّق مغناطيسي، خطّاف، وتفاعل مع الأبواب والصناديق

const SPD := 6.0
const GRAV := 22.0
const JUMP := 6.8
const SC := 0.6

var pl: CharacterBody3D
var mech: Node3D
var cam: Camera3D
var yaw := 0.0
var pitch := -0.2
var tps := true
var in_vec := Vector2.ZERO
var jump_q := false
var touches := {}
var joy_id := -1
var joy_o := Vector2.ZERO
var joy_p := Vector2.ZERO
var look_id := -1
var ui: Control
var font: Font
var test := false
var test_in := Vector2.ZERO
var t_t := 0.0
var step := 0
var mdl_yaw := 0.0
var anim: AnimationPlayer
var danim: AnimationPlayer
var air_jumps := 0
var climbing := false
var climb_n := Vector3.ZERO
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector3.ZERO
var gp_on := false
var gp_t := Vector3.ZERO
var gp_time := 0.0
var gp_line: MeshInstance3D
var anchors: Array = []
var climb_pts: Array = []
var autos: Array = []
var inter: Array = []
var walk_zones: Array = []
var in_walk := false
var msg := ""
var msg_t := 0.0
var shake := 0.0
var flood_started := false
var root_map: Node3D

func _ready() -> void:
	test = "--test" in OS.get_cmdline_user_args()
	font = load("res://font.ttf")
	_env()
	var sp := _map()
	_player(sp)
	_ui()

func _env() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://sky/noon.hdr")
	pm.energy_multiplier = 1.7
	sky.sky_material = pm
	en.sky = sky
	en.background_mode = Environment.BG_SKY
	en.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	en.ambient_light_energy = 0.9
	en.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	en.fog_enabled = true
	en.fog_light_color = Color(0.82, 0.78, 0.7)
	en.fog_density = 0.0025
	we.environment = en
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-35), 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

func _gp(mr: Node, nm: String) -> Vector3:
	var n: Node = mr.find_child(nm, true, false)
	if n is Node3D:
		return (n as Node3D).global_position
	return Vector3.INF

func _map() -> Vector3:
	var sp := Vector3(0, 0.5, 44)
	var ps = load("res://assets/district.glb")
	if ps == null:
		push_error("district.glb missing")
		return sp
	var root: Node3D = ps.instantiate()
	root_map = root
	add_child(root)
	var mr: Node = root.find_child("Map_Root", true, false)
	if mr == null:
		mr = root
	var n_col := 0
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var top: Node = c
		while top.get_parent() != null and top.get_parent() != mr:
			top = top.get_parent()
		var nm := String(top.name)
		var mi := c as MeshInstance3D
		if nm.begins_with("Col_"):
			mi.create_trimesh_collision()
			mi.visible = false
			n_col += 1
		elif nm.begins_with("Static_") or nm.begins_with("Climb_") or nm.begins_with("Fountain_"):
			mi.create_trimesh_collision()
			if nm.begins_with("Climb_"):
				var sb := mi.get_child(mi.get_child_count() - 1)
				sb.set_meta("climb", true)
			n_col += 1
		elif nm.begins_with("Trigger_") or nm.begins_with("Zone_") or nm.begins_with("Link_") or nm.begins_with("Spawn_") or nm.begins_with("Mission_"):
			mi.visible = false
	var spn: Node = mr.find_child("Spawn_Player", true, false)
	if spn is Node3D:
		sp = (spn as Node3D).global_position
	for a in root.find_children("*", "AnimationPlayer", true, false):
		danim = a
	for n in mr.find_children("Grapple_Anchor_*", "Node3D", true, false):
		anchors.append((n as Node3D).global_position)
	for n in mr.find_children("Climb_Cracked_Wall_*", "Node3D", true, false):
		climb_pts.append((n as Node3D).global_position)
	for n in mr.find_children("Trigger_Walk_React_*", "Node3D", true, false):
		var t3 := n as Node3D
		walk_zones.append([t3.global_position, t3.scale * 0.5])
	var a1 := _gp(mr, "Door_Street_Gate_Left")
	var a9 := _gp(mr, "Door_Citadel_Main_Left")
	var a4 := _gp(mr, "Door_Central_Vault_Blast")
	if a1 != Vector3.INF: autos.append(["1_Main_Street_Gates", a1, 11.0, false])
	if a9 != Vector3.INF: autos.append(["9_Citadel_Grand_Gate", a9, 13.0, false])
	if a4 != Vector3.INF: autos.append(["4_Security_Arm_And_Vault_Door", a4, 11.0, false])
	for n in mr.find_children("Door_House_*", "Node3D", true, false):
		autos.append(["10_House_Interactive_Doors", (n as Node3D).global_position, 4.5, false])
	var c1 := _gp(mr, "Chest_01")
	var s1 := _gp(mr, "Switch_Flood_Valve_01")
	var b1 := _gp(mr, "Break_01")
	if c1 != Vector3.INF: inter.append(["5_Chest_And_Relic_Core", c1, 3.2, "تم فتح الصندوق"])
	if s1 != Vector3.INF: inter.append(["8_Flood_Valve_Switch", s1, 3.2, "فُتح صمام الفيضان: اهرب للأعلى"])
	if b1 != Vector3.INF: inter.append(["6_Breakable_Impact_Sequence", b1, 3.5, "تحطّم الحاجز"])
	print("MAP colliders=", n_col, " anchors=", anchors.size(), " autos=", autos.size(), " spawn=", sp)
	return sp

func _player(sp: Vector3) -> void:
	pl = CharacterBody3D.new()
	add_child(pl)
	pl.position = sp + Vector3(0, 0.3, 0)
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.42
	sh.height = 0.95
	cs.shape = sh
	cs.position.y = 0.48
	pl.add_child(cs)
	pl.floor_snap_length = 0.35
	var ps = load("res://assets/player_mech.glb")
	mech = ps.instantiate()
	mech.scale = Vector3.ONE * SC
	mech.position.y = 0.36 * SC
	pl.add_child(mech)
	for a in mech.find_children("*", "AnimationPlayer", true, false):
		anim = a
	if anim != null:
		for nm in anim.get_animation_list():
			anim.get_animation(nm).loop_mode = Animation.LOOP_LINEAR if String(nm).begins_with("1_") else Animation.LOOP_NONE
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 500.0
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	gp_line = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.025
	cm.height = 1.0
	cm.radial_segments = 6
	gp_line.mesh = cm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.3, 0.9, 1.0)
	mt.emission_enabled = true
	mt.emission = Color(0.3, 0.9, 1.0)
	gp_line.material_override = mt
	gp_line.visible = false
	add_child(gp_line)

func _ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_ui)
	cl.add_child(ui)

func _btns() -> Dictionary:
	var s := ui.size
	return {
		"jump": [Vector2(s.x - 110, s.y - 110), 54.0, "قفز"],
		"dash": [Vector2(s.x - 235, s.y - 70), 40.0, "اندفاع"],
		"grap": [Vector2(s.x - 100, s.y - 235), 42.0, "خطّاف"],
		"act": [Vector2(s.x - 225, s.y - 175), 42.0, "تفاعل"],
		"view": [Vector2(s.x - 56, 54), 36.0, "منظور"],
	}

func _draw_ui() -> void:
	var b := _btns()
	for k in b:
		var d: Array = b[k]
		ui.draw_circle(d[0], d[1], Color(1, 1, 1, 0.16))
		ui.draw_arc(d[0], d[1], 0.0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
		ui.draw_string(font, d[0] + Vector2(-d[1], 8), d[2], HORIZONTAL_ALIGNMENT_CENTER, d[1] * 2.0, 20, Color(1, 1, 1, 0.92))
	if joy_id >= 0:
		ui.draw_circle(joy_o, 70.0, Color(1, 1, 1, 0.12))
		ui.draw_circle(joy_p, 30.0, Color(1, 1, 1, 0.35))
	if msg_t > 0.0:
		var w := ui.size.x
		ui.draw_rect(Rect2(w * 0.5 - 260, 18, 520, 38), Color(0, 0, 0, 0.45))
		ui.draw_string(font, Vector2(w * 0.5 - 260, 45), msg, HORIZONTAL_ALIGNMENT_CENTER, 520, 22, Color(1, 1, 1, 0.95))

func _say(t: String) -> void:
	msg = t
	msg_t = 2.6

func _btn_at(p: Vector2) -> String:
	var b := _btns()
	for k in b:
		var d: Array = b[k]
		if p.distance_to(d[0]) <= d[1] + 10.0:
			return k
	return ""

func _press(k: String) -> void:
	if k == "jump":
		jump_q = true
	elif k == "view":
		tps = not tps
	elif k == "dash":
		_dash()
	elif k == "grap":
		_grapple()
	elif k == "act":
		_interact()

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var e := ev as InputEventScreenTouch
		if e.pressed:
			var k := _btn_at(e.position)
			if k != "":
				_press(k)
			elif e.position.x < ui.size.x * 0.45 and joy_id < 0:
				joy_id = e.index
				joy_o = e.position
				joy_p = e.position
			elif look_id < 0:
				look_id = e.index
		else:
			if e.index == joy_id:
				joy_id = -1
				in_vec = Vector2.ZERO
			if e.index == look_id:
				look_id = -1
		ui.queue_redraw()
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		if d.index == joy_id:
			var v := d.position - joy_o
			if v.length() > 70.0:
				v = v.normalized() * 70.0
			joy_p = joy_o + v
			in_vec = Vector2(v.x / 70.0, -v.y / 70.0)
		elif d.index == look_id:
			yaw -= d.relative.x * 0.006
			pitch = clampf(pitch - d.relative.y * 0.006, -1.2, 0.9)
		ui.queue_redraw()
	elif ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var k := (ev as InputEventKey).keycode
		if k == KEY_SPACE: _press("jump")
		elif k == KEY_V: _press("view")
		elif k == KEY_SHIFT: _press("dash")
		elif k == KEY_G: _press("grap")
		elif k == KEY_E: _press("act")

func _kb() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): v.y += 1.0
	if Input.is_key_pressed(KEY_S): v.y -= 1.0
	if Input.is_key_pressed(KEY_D): v.x += 1.0
	if Input.is_key_pressed(KEY_A): v.x -= 1.0
	if Input.is_key_pressed(KEY_LEFT): yaw += 0.03
	if Input.is_key_pressed(KEY_RIGHT): yaw -= 0.03
	return v

func _face() -> Vector3:
	return Vector3(-sin(mdl_yaw), 0, -cos(mdl_yaw))

func _dash() -> void:
	if dash_cd > 0.0 or climbing:
		return
	dash_t = 0.22
	dash_cd = 0.9
	dash_dir = _face()
	_play("3_Grapple_And_MagClimb_Deploy")

func _grapple() -> void:
	if gp_on:
		gp_on = false
		return
	var cf := -cam.global_basis.z
	var best := -1.0
	var bp := Vector3.INF
	for a in anchors:
		var to: Vector3 = (a as Vector3) - (pl.global_position + Vector3(0, 0.6, 0))
		var d := to.length()
		if d > 34.0 or d < 2.0:
			continue
		var dt := cf.dot(to.normalized())
		if dt > 0.5 and dt > best:
			best = dt
			bp = a
	if bp == Vector3.INF:
		_say("لا نقطة تعلّق أمامك")
		return
	gp_on = true
	gp_t = bp
	gp_time = 0.0
	climbing = false
	_play("3_Grapple_And_MagClimb_Deploy")

func _interact() -> void:
	var best := -1
	var bd := 1e9
	for i in inter.size():
		var d := pl.global_position.distance_to(inter[i][1] as Vector3)
		if d < (inter[i][2] as float) and d < bd:
			bd = d
			best = i
	if best < 0:
		_say("لا شيء للتفاعل هنا")
		return
	var it: Array = inter[best]
	_dplay(it[0])
	_say(it[3])
	shake = 0.25
	if String(it[0]).begins_with("8_") and not flood_started:
		flood_started = true
		get_tree().create_timer(1.2).timeout.connect(func(): _dplay("2_Collapsing_Bridge_And_Flood"); _dplay_extra("3_Flood_Escape_Lifts"))

func _dplay(nm: String) -> void:
	if danim != null and danim.has_animation(nm):
		danim.play(nm)

func _dplay_extra(nm: String) -> void:
	# الحركة الواحدة فقط تعمل في المشغّل الواحد؛ نُلحق الثانية بعد الأولى
	if danim != null and danim.has_animation(nm):
		danim.queue(nm)

func _play(nm: String, spd := 1.0) -> void:
	if anim == null or not anim.has_animation(nm):
		return
	if anim.current_animation != nm or not anim.is_playing():
		anim.play(nm)
	anim.speed_scale = spd

func _climbable(p: Vector3) -> bool:
	for c in climb_pts:
		var cp: Vector3 = c
		if Vector2(p.x - cp.x, p.z - cp.z).length() < 4.5 and p.y < cp.y + 6.0:
			return true
	return false

func _wall(h: float) -> Dictionary:
	var f := _face()
	var o := pl.global_position + Vector3(0, h, 0)
	var q := PhysicsRayQueryParameters3D.create(o, o + f * 0.75, 1, [pl.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)

func _physics_process(dt: float) -> void:
	var iv := in_vec + _kb()
	if test:
		iv = test_in
	if iv.length() > 1.0:
		iv = iv.normalized()
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var rt := Vector3(cos(yaw), 0, -sin(yaw))
	var dir := fwd * iv.y + rt * iv.x
	dash_cd = maxf(0.0, dash_cd - dt)
	if dir.length() > 0.1 and not climbing:
		mdl_yaw = lerp_angle(mdl_yaw, atan2(-dir.x, -dir.z), minf(1.0, dt * 9.0))
	if gp_on:
		gp_time += dt
		var to := gp_t - (pl.global_position + Vector3(0, 0.6, 0))
		if to.length() < 1.6 or gp_time > 2.2:
			gp_on = false
			pl.velocity = Vector3(0, 5.0, 0) + to.normalized() * 2.0
		else:
			pl.velocity = to.normalized() * 20.0
	elif climbing:
		_climb(iv, dt)
	elif dash_t > 0.0:
		dash_t -= dt
		pl.velocity.x = dash_dir.x * 16.0
		pl.velocity.z = dash_dir.z * 16.0
		pl.velocity.y = 0.0
	else:
		var hv := Vector2(pl.velocity.x, pl.velocity.z)
		hv = hv.lerp(Vector2(dir.x, dir.z) * SPD, minf(1.0, dt * 10.0))
		pl.velocity.x = hv.x
		pl.velocity.z = hv.y
		if pl.is_on_floor():
			air_jumps = 0
			pl.velocity.y = -1.0
			if jump_q:
				pl.velocity.y = JUMP
				_play("2_Parkour_Suspension_Jump")
		else:
			pl.velocity.y -= GRAV * dt
			if jump_q and air_jumps < 1:
				air_jumps += 1
				pl.velocity.y = JUMP * 0.9
				_play("2_Parkour_Suspension_Jump")
		if iv.y > 0.2 and not pl.is_on_floor() or iv.y > 0.5:
			var h := _wall(0.6)
			if not h.is_empty() and _climbable(h["position"] as Vector3):
				climbing = true
				climb_n = h["normal"] as Vector3
	jump_q = false
	pl.move_and_slide()
	mech.rotation.y = mdl_yaw
	if climbing:
		_play("3_Grapple_And_MagClimb_Deploy")
	elif gp_on or dash_t > 0.0:
		pass
	elif pl.is_on_floor():
		var sp := Vector2(pl.velocity.x, pl.velocity.z).length()
		if sp > 0.3:
			_play("1_Drive_Wheels_Spin", clampf(sp / SPD, 0.3, 1.6))
		elif anim != null and anim.current_animation.begins_with("1_"):
			anim.pause()
	if pl.global_position.y < -20.0:
		pl.global_position = Vector3(0, 1.0, 44)
		pl.velocity = Vector3.ZERO
	_world_triggers(dt)

func _climb(iv: Vector2, dt: float) -> void:
	var lo := _wall(0.5)
	var hi := _wall(1.0)
	if jump_q:
		pl.velocity = climb_n * 5.5 + Vector3(0, 5.5, 0)
		climbing = false
		return
	if lo.is_empty() and hi.is_empty():
		climbing = false
		return
	if hi.is_empty() and iv.y > 0.0:
		# بلغنا الحافة: ارتقِ فوقها
		pl.global_position += _face() * 0.9 + Vector3(0, 0.9, 0)
		pl.velocity = Vector3.ZERO
		climbing = false
		_say("تسلّقت الحافة")
		return
	if pl.is_on_floor() and iv.y < -0.1:
		climbing = false
		return
	var up := 0.0
	if iv.y > 0.1: up = 3.4
	elif iv.y < -0.1: up = -3.0
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * iv.x * 1.6
	pl.velocity = Vector3(0, up, 0) + side - climb_n * 1.5

func _world_triggers(dt: float) -> void:
	for a in autos:
		var near := pl.global_position.distance_to(a[1] as Vector3) < (a[2] as float)
		if near and not a[3]:
			_dplay(a[0])
		a[3] = near
	var inside := false
	for z in walk_zones:
		var p := pl.global_position - (z[0] as Vector3)
		var h := z[1] as Vector3
		if absf(p.x) < h.x and absf(p.z) < h.z and absf(p.y) < 3.0:
			inside = true
	if inside and not in_walk:
		_dplay("7_Tabletop_Walk_And_Water_Reaction")
	in_walk = inside

func _process(dt: float) -> void:
	msg_t = maxf(0.0, msg_t - dt)
	if msg_t > 0.0 or ui.visible:
		ui.queue_redraw()
	var head := pl.global_position + Vector3(0, 0.85, 0)
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	if tps:
		mech.visible = true
		var want := head + b * Vector3(0, 0, 3.4)
		var q := PhysicsRayQueryParameters3D.create(head, want, 1, [pl.get_rid()])
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		var pos := want
		if not h.is_empty():
			pos = (h["position"] as Vector3) - (want - head).normalized() * 0.25
		cam.global_position = pos
	else:
		mech.visible = false
		cam.global_position = pl.global_position + Vector3(0, 0.62, 0) + _face() * 0.25
	cam.global_basis = b
	if shake > 0.0:
		shake = maxf(0.0, shake - dt)
		cam.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.12
	if gp_on:
		var a := pl.global_position + Vector3(0, 0.5, 0)
		var d := gp_t - a
		gp_line.visible = true
		gp_line.global_position = a + d * 0.5
		if d.length() > 0.1:
			gp_line.look_at(gp_t, Vector3.UP)
			gp_line.rotate_object_local(Vector3.RIGHT, PI / 2.0)
		gp_line.scale = Vector3(1, d.length(), 1)
	else:
		gp_line.visible = false
	if test:
		_autotest(dt)

func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/mir_%s.png" % name)

func _free_near(p: Vector3, rmax := 5.0) -> Vector3:
	var sh := CapsuleShape3D.new()
	sh.radius = 0.45
	sh.height = 1.0
	var space := get_world_3d().direct_space_state
	for r in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
		if r > rmax:
			break
		for k in 8:
			var a := TAU * k / 8.0
			var c: Vector3 = p + Vector3(cos(a), 0, sin(a)) * float(r)
			var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.5, 0), c + Vector3(0, -3, 0), 1)
			var h := space.intersect_ray(q)
			if h.is_empty():
				continue
			var fp: Vector3 = h["position"]
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = sh
			sq.transform = Transform3D(Basis(), fp + Vector3(0, 0.6, 0))
			if space.intersect_shape(sq, 1).is_empty():
				return fp + Vector3(0, 0.05, 0)
	return p

func _tp(p: Vector3, y: float) -> void:
	pl.global_position = p
	pl.velocity = Vector3.ZERO
	yaw = y
	mdl_yaw = y

func _autotest(dt: float) -> void:
	t_t += dt
	var arg := OS.get_cmdline_user_args()
	# 1) اجتياز + قفز مزدوج
	if step == 0 and t_t > 1.2:
		_shot("spawn")
		test_in = Vector2(0, 1)
		step = 1
	elif step == 1 and t_t > 3.0:
		jump_q = true
		step = 2
	elif step == 2 and t_t > 3.25:
		jump_q = true
		step = 3
	elif step == 3 and t_t > 3.7:
		_shot("tps")
		test_in = Vector2.ZERO
		print("TEST walk pos=", pl.global_position, " air_jumps=", air_jumps)
		# 2) تسلّق: قرب سور صدع 03 (-10.8, 3.2, -6.5) من الداخل
		var cp := Vector3(-10.4, 0.3, -6.5)
		for dz in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0, 2.5, -2.5, 3.0, -3.0]:
			var cand := _free_near(Vector3(-10.5, 0.3, -6.5 + dz), 0.0)
			if cand.x < -10.0 and cand.x > -11.0:
				cp = cand
				break
		_tp(cp, PI / 2.0)
		print("TEST climb start=", pl.global_position)
		step = 4
	elif step == 4 and t_t > 4.2:
		test_in = Vector2(0, 1)
		step = 5
	elif step == 5 and t_t > 6.2:
		print("TEST climb pos=", pl.global_position, " climbing=", climbing)
		_shot("climb")
		step = 6
	elif step == 6 and t_t > 8.2:
		print("TEST climb2 pos=", pl.global_position, " climbing=", climbing)
		test_in = Vector2.ZERO
		# 3) خطّاف: نحو Grapple_Anchor_03 (0,8.2,2)
		_tp(_free_near(Vector3(3.0, 0.3, 10.0)), 0.0)
		print("TEST grap start=", pl.global_position)
		pitch = 0.45
		step = 7
	elif step == 7 and t_t > 8.8:
		_grapple()
		step = 8
	elif step == 8 and t_t > 9.4:
		_shot("grapple")
		step = 9
	elif step == 9 and t_t > 11.0:
		print("TEST grapple pos=", pl.global_position, " on=", gp_on)
		# 4) بوابة الشارع وبوابة القلعة
		print("TEST autos=", autos.map(func(a): return [a[0], a[1]]))
		_tp(_free_near((autos[0][1] as Vector3) + Vector3(0, 0, 5.0)), 0.0)
		pitch = -0.1
		step = 10
	elif step == 10 and t_t > 12.0:
		print("TEST anim=", danim.current_animation if danim != null else "none")
		_shot("gate")
		tps = false
		step = 11
	elif step == 11 and t_t > 12.6:
		_shot("fps")
		get_tree().quit()
