extends Node3D
# المنقِّب: حي + آلة لاعب (منظور أول/ثالث) + قفز مزدوج، اندفاع، تسلّق مغناطيسي، خطّاف، وتفاعل مع الأبواب والصناديق

const SPD := 6.0
const GRAV := 22.0
const JUMP := 6.8
const SC := 0.6

var combat: Combat
var react: React
var mapui: MapUI
var carry: Carry
var pl: CharacterBody3D
var mech: Node3D
var mech_sc := Vector3.ONE * SC # يُحسب من أبعاد النموذج (حجم إنسان)
const MECH_H := 1.2
var cam: Camera3D
var yaw := 0.0
var pitch := -0.2
var tps := true
var in_vec := Vector2.ZERO
var jump_q := false
var jump_held := false
var coyote := 0.0
var _fall := 0.0
var _slash_buf := 0.0
var iframe := 0.0 # لحظة المراوغة: لا ضرر
var _last_at := Vector3.ZERO
var cam_y := 0.0
var cam_d := 3.4 # بُعد الكاميرا المنعَّم
var obj_open := false
const OBJ_BTN := Rect2(16, 14, 42, 42)
var _mant := -1.0
var _mant_a := Vector3.ZERO
var _mant_b := Vector3.ZERO
var jbuf := 0.0
var pressed := {}
var btn_touch := {}
var cam_p := Vector3.ZERO
var cam_init := false
var fov_now := 70.0
var was_air := false
var land_dip := 0.0
var look_v := Vector2.ZERO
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
var _wake := 0.0
var _mech_up := Vector3.UP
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
var gp_n := Vector3.UP
var gp_len := 0.0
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
var tut := 0
var tut_wait := -1.0
var moved := 0.0
var look_acc := 0.0
var f_jump := false
var f_djump := false
var f_dash := false
var f_climb := false
var f_grap := false
var f_chest := false
var f_valve := false
var ctx_idx := -1
var chest_p := Vector3.INF
var valve_p := Vector3.INF
const TUT := [
	["تحرّك: حرّك العصا اليسرى", "المركز: ممتاز، لنختبر المحركات."],
	["انظر حولك: اسحب على يمين الشاشة", "المركز: راقب الحي من حولك."],
	["اقفز: اضغط «قفز»", "المركز: التعليق يمتص الصدمة."],
	["قفزة مزدوجة: اضغط «قفز» مرتين", "المركز: القفزة الثانية في الهواء."],
	["اندفاع: اضغط «اندفاع»", "المركز: اندفاعة قصيرة لتجاوز الفجوات."],
	["تسلّق: ادفع نحو الجدار المصدوع", "المركز: المغناطيس يثبّتك على الجدار."],
	["خطّاف: وجّه الكاميرا للعلامة واضغط «خطّاف»", "المركز: نقاط التعلّق على العوارض."],
	["افتح الصندوق: اقترب منه واضغط الزر", "المركز: فيه خلية طاقة."],
	["أدِر صمام الفيضان", "المركز: سيبدأ الماء بالارتفاع!"],
	["اهرب للأعلى: تسلّق أو استخدم الخطّاف", "المركز: اصعد قبل أن يغمرك الماء!"],
]

func _ready() -> void:
	test = "--test" in OS.get_cmdline_user_args()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	font = load("res://font.ttf")
	_env()
	var sp := _map()
	_player(sp)
	_ui()
	_setup_addons_experiment()

var nav_region: NavigationRegion3D
var mechanical_spark_emitter: GPUParticles3D

func _setup_addons_experiment() -> void:
	nav_region = NavigationRegion3D.new()
	nav_region.name = "RecastNavRegion"
	var nmesh := NavigationMesh.new()
	nmesh.agent_radius = 0.6
	nmesh.agent_height = 1.8
	nav_region.navigation_mesh = nmesh
	add_child(nav_region)
	mechanical_spark_emitter = GPUParticles3D.new()
	mechanical_spark_emitter.name = "MechanicalSparksVFX"
	mechanical_spark_emitter.amount = 32
	mechanical_spark_emitter.lifetime = 0.4
	mechanical_spark_emitter.one_shot = true
	mechanical_spark_emitter.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 45.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3(0, -18.0, 0)
	mechanical_spark_emitter.process_material = pm
	add_child(mechanical_spark_emitter)

func trigger_mechanical_sparks(pos: Vector3) -> void:
	if mechanical_spark_emitter:
		mechanical_spark_emitter.global_position = pos
		mechanical_spark_emitter.restart()

var _we: WorldEnvironment = null
var _sun: DirectionalLight3D = null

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
	en.tonemap_mode = Environment.TONE_MAPPER_ACES
	en.ssao_enabled = false
	en.ssao_intensity = 2.0
	en.ssao_detail = 0.5
	en.glow_enabled = true
	en.glow_intensity = 0.8
	en.glow_bloom = 0.15
	en.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	en.volumetric_fog_enabled = false
	en.volumetric_fog_density = 0.05
	en.volumetric_fog_albedo = Color(0.8, 0.7, 0.5)
	en.volumetric_fog_emission = Color(0.1, 0.08, 0.05)
	en.volumetric_fog_gi_inject = 0.5
	en.adjustment_enabled = true
	en.adjustment_contrast = 1.1
	en.adjustment_saturation = 1.1
	we.environment = en
	add_child(we)
	_we = we
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-35), 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48.0 # الأبعد يغطيه الضباب
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL # تقسيم واحد: نصف كلفة الظل
	add_child(sun)
	_sun = sun

func _gp(mr: Node, nm: String) -> Vector3:
	var n: Node = mr.find_child(nm, true, false)
	if n is Node3D:
		return (n as Node3D).global_position
	return Vector3.INF

func _map() -> Vector3:
	var sp := Vector3(0, 0.5, 44)
	var ps = load("res://assets/district.glb"); if ps == null: ps = load("res://district.glb")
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
		if nm == "Static_Mirage_PerimeterSand":
			mi.material_override = MatLib.mat("Ground083", 0.2)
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
	# بيت Poly Haven في الساحة الجنوبية خارج البوابة الرئيسية، واجهته نحو البوابة (-Z)
	var dg := _gp(mr, "Door_Citadel_Main_Left")
	if dg != Vector3.INF:
		if not City.fit(Vector3(dg.x - 20.0, 0.0, dg.z + 25.0), deg_to_rad(180.0), 9.0, 3):
			var hn := Node3D.new()
			hn.name = "House_PH_01"
			hn.position = Vector3(dg.x - 20.0, 0.0, dg.z + 25.0)
			hn.rotation.y = deg_to_rad(180.0)
			root.add_child(hn)
			HouseBuild.new().build(hn, false, true)
	MirageLook.retexture(root)
	City.setup(self)
	var qt := Quarter.new()
	qt.host = self
	qt.build(root, 90.0)
	inter.append_array(qt.it.inters)
	Village.build_all(root, self, inter)
	var training := Training.new()
	training.name = "Training"
	training.district = mr
	root.add_child(training)
	Live.setup(self, _we, _sun)
	BiomeWorld.build(self, World.footprint(root))
	var dc := DayCycle.new()
	dc.name = "DayCycle"
	add_child(dc)
	dc.setup(_we, _sun)
	for cp in [Vector3(-4.2, 0, 140), Vector3(4.2, 0, 172), Vector3(-4.2, 0, 206), Vector3(73.5, 0, 338), Vector3(-111.5, 0, 413), Vector3(118.5, 0, 508), Vector3(-36.5, 0, 643)]:
		Live.chest(root, cp, randf() * TAU, self, inter, 15 + randi() % 20)
	if Live.quests != null:
		Live.quests.start("clock")
	var still: Array = []
	for top in mr.get_children():
		if String(top.name).begins_with("Static_"):
			if top is MeshInstance3D:
				still.append(top)
			still.append_array(top.find_children("*", "MeshInstance3D", true, false))
	print("BATCH static=", still.size(), " → ", Batch.cells(root, still))
	for c in root.get_children(): # البيوت والأثاث المبني بالكود
		if c is Node3D and c.get_script() == null and c.find_children("*", "MeshInstance3D", true, false).size() >= 12:
			Batch.leaves(c)
	print("PERF ", Perf.apply(root))
	get_viewport().mesh_lod_threshold = 3.0
	var cap := LightCap.new()
	cap.root3d = root
	add_child(cap)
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
	if c1 != Vector3.INF: inter.append(["5_Chest_And_Relic_Core", c1, 3.2, "تم فتح الصندوق", "افتح"]); chest_p = c1
	if s1 != Vector3.INF: inter.append(["8_Flood_Valve_Switch", s1, 3.2, "فُتح صمام الفيضان: اهرب للأعلى", "أدِر الصمام"]); valve_p = s1
	if b1 != Vector3.INF: inter.append(["6_Breakable_Impact_Sequence", b1, 3.5, "تحطّم الحاجز", "حطّم"])
	print("MAP colliders=", n_col, " anchors=", anchors.size(), " autos=", autos.size(), " spawn=", sp)
	return sp

func _player(sp: Vector3) -> void:
	pl = CharacterBody3D.new()
	pl.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(pl)
	pl.position = sp + Vector3(0, 0.3, 0)
	pl.reset_physics_interpolation()
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.5
	sh.height = MECH_H
	cs.shape = sh
	cs.position.y = MECH_H * 0.5
	pl.add_child(cs)
	pl.floor_snap_length = 0.35
	mech = MechRig.new()
	Batch.leaves(mech.get_child(0), ["Drill", "Saw", "Hammer", "Scan", "Fan", "Blade", "Blade2", "Shield", "Engine"])
	(mech as MechRig).morphed.connect(_morphed)
	mech_sc = Vector3.ONE
	pl.add_child(mech)
	var sfx := Sfx.new()
	sfx.main = self
	add_child(sfx)
	if anim != null:
		for nm in anim.get_animation_list():
			anim.get_animation(nm).loop_mode = Animation.LOOP_LINEAR if String(nm).begins_with("1_") else Animation.LOOP_NONE
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 420.0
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

var pad := Pad.new()

func _btns() -> Dictionary:
	var ctx := String(inter[ctx_idx][4]) if ctx_idx >= 0 else ""
	var quiet := false
	if combat != null and pl != null:
		var u: Dictionary = combat.nearest(pl.global_position, 4.0)
		quiet = not u.is_empty() and combat.tactics.silent(u)
	return pad.layout(ui.size, ctx, quiet)

func _draw_ui() -> void:
	var b := _btns()
	var tm := Time.get_ticks_msec() / 1000.0
	pad.held.clear()
	for f in btn_touch:
		pad.held[btn_touch[f]] = true
	pad.draw(ui, font, b, pressed, {"dash": clampf(dash_cd / 0.9, 0.0, 1.0)})
	if joy_id >= 0:
		pad.stick(ui, joy_o, joy_p)
	elif not pad.open:
		pad.stick(ui)
	var c := ui.size * 0.5
	ui.draw_circle(c, 2.5, Color(1, 1, 1, 0.8))
	# علامة المهام: صغيرة في الزاوية، تفتح اللوحة وتغلقها
	var m := OBJ_BTN.get_center()
	var dia := PackedVector2Array([m + Vector2(0, -21), m + Vector2(21, 0), m + Vector2(0, 21), m + Vector2(-21, 0)])
	ui.draw_colored_polygon(dia, Color(0.05, 0.07, 0.09, 0.75))
	dia.append(dia[0])
	ui.draw_polyline(dia, Color(1.0, 0.82, 0.25), 2.0, true)
	ui.draw_string(font, m + Vector2(-14, 6), "✕" if obj_open else "!", HORIZONTAL_ALIGNMENT_CENTER, 28, 18, Color(1, 1, 1))
	if obj_open:
		var done := tut_wait >= 0.0
		var job: String = combat.tactics.line().get_slice("  |  ", 0) if combat != null else ""
		Hud.panel(ui, Rect2(16, 62, 340, 78))
		if tut < TUT.size():
			ui.draw_string(font, Vector2(26, 82), "%d/%d" % [tut + 1, TUT.size()], HORIZONTAL_ALIGNMENT_LEFT, 80, 12, Color(1.0, 0.82, 0.25))
			ui.draw_string(font, Vector2(26, 86), ("✓ أحسنت" if done else String(TUT[tut][0])), HORIZONTAL_ALIGNMENT_RIGHT, 320, 16, Color(1, 1, 1))
			ui.draw_string(font, Vector2(26, 106), String(TUT[tut][1]), HORIZONTAL_ALIGNMENT_RIGHT, 320, 11, Color(0.72, 0.82, 0.92))
		ui.draw_string(font, Vector2(26, 129), job, HORIZONTAL_ALIGNMENT_RIGHT, 320, 13, Color(1.0, 0.9, 0.65))
	if tut < TUT.size():
		var tg := _tut_target()
		if tg != Vector3.INF and cam != null:
			var sz := ui.size
			var p := cam.unproject_position(tg)
			var off := cam.is_position_behind(tg)
			if off:
				p = sz * 0.5 - (p - sz * 0.5)
			p = Vector2(clampf(p.x, 40.0, sz.x - 40.0), clampf(p.y, 120.0, sz.y - 40.0))
			var r := 11.0 + 1.5 * sin(tm * 4.0)
			ui.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), Color(1.0, 0.82, 0.25, 0.95))
			ui.draw_arc(p, r + 7.0, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 1.5, true)
			ui.draw_string(font, p + Vector2(-30, r + 24), "%d م" % int(cam.global_position.distance_to(tg)), HORIZONTAL_ALIGNMENT_CENTER, 60, 15, Color(1, 0.95, 0.7))
	if ctx_idx >= 0 and cam != null and b.has("ctx"):
		var cb: Array = b["ctx"]
		ui.draw_arc(cb[0], cb[1] + 7.0 + 3.0 * sin(tm * 6.0), 0.0, TAU, 48, Color(1.0, 0.82, 0.25, 0.8), 2.5, true)
		var wp: Vector3 = inter[ctx_idx][1] + Vector3(0, 1.3, 0)
		if not cam.is_position_behind(wp):
			var q := cam.unproject_position(wp)
			Hud.panel(ui, Rect2(q.x - 62, q.y - 20, 124, 34))
			ui.draw_string(font, Vector2(q.x - 58, q.y + 4), String(inter[ctx_idx][4]), HORIZONTAL_ALIGNMENT_CENTER, 116, 17, Color(1, 1, 1))
	if msg_t > 0.0:
		var w := ui.size.x
		var a := clampf(msg_t / 0.4, 0.0, 1.0)
		Hud.panel(ui, Rect2(w * 0.5 - 260, ui.size.y - 76, 520, 40), a)
		ui.draw_string(font, Vector2(w * 0.5 - 260, ui.size.y - 49), msg, HORIZONTAL_ALIGNMENT_CENTER, 520, 20, Color(1, 1, 1, a))

func _say(t: String) -> void:
	msg = t
	msg_t = 2.6

func _btn_at(p: Vector2) -> String:
	var k := pad.pick(_btns(), p)
	if k == "" and pad.open:
		pad.set_open(false, ui) # لمسة خارج الحلقة تغلقها
	return k

func _press(k: String) -> void:
	if not pad.accept(k):
		return
	if not k in ["jump", "slash", "fire"]: # هذه لها أصوات أفعالها
		Sfx.play("ui", -14.0)
	if k == "more":
		pad.set_open(not pad.open, ui)
		return
	if pad.open and k != "map":
		pad.set_open(false, ui)
	pressed[k] = 0.14
	if not test:
		Input.vibrate_handheld(18)
	if k == "jump":
		jump_q = true
		jump_held = true
		jbuf = 0.13
	elif k == "view":
		tps = not tps
	elif k == "dash":
		_dash()
	elif k == "mode" and not climbing:
		(mech as MechRig).toggle()
	elif k == "fire" and combat != null:
		(mech as MechRig).strike()
		combat.fire(pl.global_position, _face())
	elif k == "wpn" and combat != null:
		_say(combat.arsenal.cycle())
	elif k == "guard" and combat != null:
		combat.arsenal.guard()
	elif k == "scan" and combat != null:
		combat.tactics.scan(pl.global_position)
	elif k == "focus" and combat != null:
		combat.tactics.strike(pl.global_position, _face())
	elif k == "smoke" and combat != null:
		if not combat.alert.smoke(self, pl.global_position):
			_say("الدخان يُعاد شحنه")
	elif k == "map" and mapui != null:
		mapui.toggle()
	elif k == "slash" and combat != null:
		_slash()
	elif k == "take" and carry != null:
		_say(carry.toggle(pl.global_position, _face()))
	elif k == "use" and carry != null:
		_say(carry.use(pl.global_position))
	elif k == "grap":
		_grapple()
	elif k == "ctx":
		_interact()
	elif k == "up":
		in_vec.y = 1.0
	elif k == "down":
		in_vec.y = -1.0
	elif k == "left":
		in_vec.x = -1.0
	elif k == "right":
		in_vec.x = 1.0

func _input(ev: InputEvent) -> void:
	if mapui != null and mapui.open:
		return
	# اللمس يولّد فأرة مقلَّدة: كانت تجعل إصبع الحركة يدير الكاميرا وتضغط الأزرار مرتين
	if ev is InputEventMouse and ev.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var tap := Vector2.INF
	if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
		tap = (ev as InputEventScreenTouch).position
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		tap = (ev as InputEventMouseButton).position
	if tap != Vector2.INF and OBJ_BTN.grow(12.0).has_point(ui.get_global_transform_with_canvas().affine_inverse() * tap):
		obj_open = not obj_open
		ui.queue_redraw()
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var k := _btn_at(mb.position)
				if k != "":
					btn_touch[99] = k
					_press(k)
				elif mb.position.x < ui.size.x * 0.45 and joy_id < 0:
					joy_id = 99
					joy_o = mb.position
					joy_p = mb.position
				elif look_id < 0:
					look_id = 99
			else:
				if btn_touch.get(99, "") == "jump":
					jump_held = false
				var released_k = btn_touch.get(99, "")
				if released_k in ["up", "down"]: in_vec.y = 0.0
				if released_k in ["left", "right"]: in_vec.x = 0.0
				btn_touch.erase(99)
				if joy_id == 99:
					joy_id = -1
					in_vec = Vector2.ZERO
				if look_id == 99:
					look_id = -1
			ui.queue_redraw()
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if joy_id == 99 and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var v := mm.position - joy_o
			if v.length() > 70.0:
				v = v.normalized() * 70.0
			joy_p = joy_o + v
			var m := v.length() / 70.0
			m = 0.0 if m < 0.12 else pow((m - 0.12) / 0.88, 1.15)
			in_vec = Vector2(v.x, -v.y).normalized() * m if v.length() > 0.5 else Vector2.ZERO
			ui.queue_redraw()
		elif look_id == 99 and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var lv := mm.relative * (0.0052 if tps else 0.0044)
			yaw -= lv.x
			look_acc += absf(lv.x)
			pitch = clampf(pitch - lv.y, -1.2, 0.9)
			ui.queue_redraw()
	elif ev is InputEventScreenTouch:
		var e := ev as InputEventScreenTouch
		if e.pressed:
			var k := _btn_at(e.position)
			if k != "":
				btn_touch[e.index] = k
				_press(k)
			elif e.position.x < ui.size.x * 0.45 and joy_id < 0:
				joy_id = e.index
				joy_o = e.position
				joy_p = e.position
			elif look_id < 0:
				look_id = e.index
		else:
			if btn_touch.get(e.index, "") == "jump":
				jump_held = false
			btn_touch.erase(e.index)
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
			var m := v.length() / 70.0
			m = 0.0 if m < 0.12 else pow((m - 0.12) / 0.88, 1.15)
			in_vec = Vector2(v.x, -v.y).normalized() * m if v.length() > 0.5 else Vector2.ZERO
		elif d.index == look_id:
			var lv := d.relative * (0.0052 if tps else 0.0044)
			yaw -= lv.x
			look_acc += absf(lv.x)
			pitch = clampf(pitch - lv.y, -1.2, 0.9)
		ui.queue_redraw()
	elif ev is InputEventKey and not (ev as InputEventKey).pressed and (ev as InputEventKey).keycode == KEY_SPACE:
		jump_held = false
	elif ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var k := (ev as InputEventKey).keycode
		if k == KEY_SPACE: _press("jump")
		elif k == KEY_V: _press("view")
		elif k == KEY_T: _press("mode")
		elif k == KEY_SHIFT: _press("dash")
		elif k == KEY_G: _press("grap")
		elif k == KEY_F: _press("take")
		elif k == KEY_X: _press("fire")
		elif k == KEY_C: _press("slash")
		elif k == KEY_R: _press("use")
		elif k == KEY_E: _press("ctx")

func _kb() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): v.y += 1.0
	if Input.is_key_pressed(KEY_S): v.y -= 1.0
	if Input.is_key_pressed(KEY_D): v.x += 1.0
	if Input.is_key_pressed(KEY_A): v.x -= 1.0
	if Input.is_key_pressed(KEY_LEFT):
		yaw += 0.03
		look_acc += 0.03
	if Input.is_key_pressed(KEY_RIGHT):
		yaw -= 0.03
		look_acc += 0.03
	return v

func _face() -> Vector3:
	return Vector3(-sin(mdl_yaw), 0, -cos(mdl_yaw))

func _dash() -> void:
	if dash_cd > 0.0 or climbing:
		return
	f_dash = true
	dash_t = 0.22
	iframe = 0.34
	dash_cd = 0.9
	dash_dir = _face()
	_play("3_Grapple_And_MagClimb_Deploy")

# خطاف العنكبوت: يتعلق بأي سطح أو شجرة أمامه ويتأرجح، والضغط ثانية أو القفز يفلته
func _grapple() -> void:
	if gp_on:
		_release(false)
		return
	var hit := Hook.aim(self, pl, cam, anchors)
	if hit.is_empty():
		_say("لا شيء أمامك يتعلق به الخطاف")
		return
	f_grap = true
	gp_on = true
	gp_t = hit[0]
	gp_n = hit[1]
	gp_len = pl.global_position.distance_to(gp_t)
	gp_time = 0.0
	climbing = false
	if pl.is_on_floor():
		pl.velocity.y = 7.0
	_play("3_Grapple_And_MagClimb_Deploy")

func _release(boost: bool) -> void:
	gp_on = false
	if boost:
		pl.velocity = pl.velocity * 1.12 + Vector3(0, 6.5, 0)

func _interact() -> void:
	var best := -1
	var bd := 1e9
	for i in inter.size():
		var d := pl.global_position.distance_to(inter[i][1] as Vector3)
		if d < (inter[i][2] as float) and d < bd:
			bd = d
			best = i
	if best < 0:
		return
	var it: Array = inter[best]
	if it.size() > 5:
		(it[5] as Callable).call()
		shake = maxf(shake, 0.12)
		return
	_dplay(it[0])
	_say(it[3])
	if String(it[0]).begins_with("5_"): f_chest = true
	if String(it[0]).begins_with("8_"): f_valve = true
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

# سلسلة ضربات: تتجه للهدف، تندفع نحوه، وتُخزَّن الضغطة المبكرة
func _slash() -> void:
	if combat.cooling_down():
		_slash_buf = 0.25
		return
	var t := combat.nearest(pl.global_position, 6.0)
	if not t.is_empty():
		var d: Vector3 = (t["n"] as Node3D).position - pl.global_position
		mdl_yaw = atan2(-d.x, -d.z)
	var step := combat.slash(pl.global_position, _face())
	if step < 0:
		return
	(mech as MechRig).strike(step)
	var far := t.is_empty() or pl.global_position.distance_to((t["n"] as Node3D).position) > 2.2
	if far and pl.is_on_floor():
		var push := _face() * (8.0 if step == 2 else 5.0)
		pl.velocity.x = push.x
		pl.velocity.z = push.z

func _morphed(to_robot: bool) -> void:
	var at := pl.global_position
	React.ring(self, at + Vector3.UP * 0.1, 4.2 if to_robot else 3.0, Color(1.0, 0.72, 0.35, 0.9), 0.4)
	React.hit(self, at + Vector3.UP * 0.3, Color(1.0, 0.6, 0.25))
	shake = maxf(shake, 0.35 if to_robot else 0.2)

func _play(nm: String, spd := 1.0) -> void:
	if anim == null or not anim.has_animation(nm):
		return
	if anim.current_animation != nm or not anim.is_playing():
		anim.play(nm)
	anim.speed_scale = spd

func _climbable(p: Vector3) -> bool:
	var hw := _wall(1.0)
	if not hw.is_empty() and hw.collider != null and hw.collider.has_meta("climb"):
		return true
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
	if pl != null:
		if _last_at.distance_to(pl.global_position) > 2.0: # انتقال مفاجئ
			pl.reset_physics_interpolation()
		_last_at = pl.global_position
	iframe = maxf(0.0, iframe - dt)
	if carry == null and pl != null and pl.is_inside_tree():
		carry = Carry.new()
		add_child(carry)
		carry.spawn(pl.global_position)
	if combat == null and carry != null:
		add_child(AutoScale.new())
		var zn := Zones.new()
		zn.centre = World.footprint(root_map).get_center()
		zn.dc = get_node_or_null("DayCycle") as DayCycle
		add_child(zn)
		combat = Combat.new()
		add_child(combat)
		combat.setup(self, World.footprint(root_map).get_center())
		react = React.new()
		react.centre = World.footprint(root_map).get_center()
		add_child(react)
		mapui = MapUI.new()
		mapui.centre = react.centre
		mapui.player = pl
		mapui.board = combat.board
		add_child(mapui)
		var flora := Flora.new()
		flora.centre = react.centre
		add_child(flora)
		var compound := Compound.new()
		compound.name = "Compound"
		compound.centre = react.centre
		add_child(compound)
		var props := Props.new()
		props.centre = react.centre
		add_child(props)
		if OS.has_feature("android") or OS.has_feature("web"):
			var intro := Intro.new()
			intro.hud = combat._hud
			add_child(intro)
	if combat != null:
		combat.tick(dt, pl.global_position)
		react.tick(dt, pl.global_position, _face(), pl.is_on_floor(), Vector2(pl.velocity.x, pl.velocity.z).length())
	if carry != null:
		carry.follow(pl.global_position, _face(), mdl_yaw)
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
	if _mant >= 0.0: # الارتقاء: يصعد أولًا ثم يتقدم
		_mant += dt / 0.6
		var u := minf(_mant, 1.0)
		var at := _mant_a.lerp(_mant_b, smoothstep(0.4, 1.0, u))
		at.y = lerpf(_mant_a.y, _mant_b.y + 0.12, smoothstep(0.0, 0.65, u)) - 0.12 * smoothstep(0.65, 1.0, u)
		pl.global_position = at
		pl.velocity = Vector3.ZERO
		(mech as MechRig).mantle = u
		(mech as MechRig).animate(0.0, false, true, dt)
		if _mant >= 1.0:
			_mant = -1.0
			(mech as MechRig).mantle = -1.0
		jump_q = false
		return
	if gp_on:
		gp_time += dt
		var to := gp_t - (pl.global_position + Vector3(0, 0.6, 0))
		var d := to.length()
		var u := to / maxf(d, 0.01)
		pl.velocity += (Vector3(dir.x, 0, dir.z) * 14.0 + Vector3(0, -15.0, 0)) * dt
		gp_len = maxf(1.2, gp_len - 15.0 * dt) # يلف الحبل
		if d > gp_len:
			var radial := pl.velocity.dot(u)
			var want := clampf((d - gp_len) * 6.0, 4.0, 17.0)
			if radial < want:
				pl.velocity += u * (want - radial)
		pl.velocity = pl.velocity.limit_length(26.0)
		if jump_q:
			jump_q = false
			_release(true)
		elif d < 2.0 or (pl.is_on_wall() and gp_time > 0.25):
			gp_on = false
			if absf(gp_n.y) < 0.5: # جدار أو جذع: يلتصق ويتسلق
				climbing = true
				climb_n = Vector3(gp_n.x, 0, gp_n.z).normalized()
				pl.velocity = Vector3.ZERO
			else:
				pl.velocity = Vector3(u.x * 4.0, 8.0, u.z * 4.0)
		elif gp_time > 4.0 or (pl.is_on_floor() and gp_time > 0.6):
			gp_on = false
	elif climbing:
		_climb(iv, dt)
	elif dash_t > 0.0:
		dash_t -= dt
		pl.velocity.x = dash_dir.x * 16.0
		pl.velocity.z = dash_dir.z * 16.0
		pl.velocity.y = 0.0
	else:
		var hv := Vector2(pl.velocity.x, pl.velocity.z)
		var onf := pl.is_on_floor()
		var tgt := Vector2(dir.x, dir.z) * SPD * (1.0 if (mech as MechRig).robot else 1.7) * clampf(iv.length() * 1.15, 0.0, 1.0)
		# زخم حقيقي: تسارع، انعطاف بقوس، انزلاق عند عكس الاتجاه، وكبح
		if tgt.length() > 0.1 and hv.length() > 1.0 and hv.angle_to(tgt) < 2.2:
			var turn := (11.0 if onf else 3.0) * dt
			var sp := move_toward(hv.length(), tgt.length(), (22.0 if onf else 7.0) * dt)
			hv = hv.rotated(clampf(hv.angle_to(tgt), -turn, turn)).normalized() * sp
		else:
			var rate := 26.0 if tgt.length() > 0.1 else 30.0
			hv = hv.move_toward(tgt, (rate if onf else 8.0) * dt)
		pl.velocity.x = hv.x
		pl.velocity.z = hv.y
		coyote = 0.15 if onf else maxf(0.0, coyote - dt)
		jbuf = maxf(0.0, jbuf - dt)
		if jump_q:
			jbuf = 0.13
		if onf:
			air_jumps = 0
			pl.velocity.y = -1.0
			if was_air:
				land_dip = 0.12
				if _fall > 11.0 and tgt.length() > 0.5: # تدحرج يحفظ الزخم
					land_dip = 0.3
					dash_t = 0.2
					dash_dir = Vector3(tgt.x, 0, tgt.y).normalized()
			_fall = 0.0
		else:
			pl.velocity.y -= GRAV * dt * (1.5 if pl.velocity.y < 0.0 else 1.0)
			if pl.velocity.y > 0.0 and not jump_held and not test:
				pl.velocity.y -= GRAV * dt * 1.2
		was_air = not onf
		if not onf:
			_fall = maxf(_fall, -pl.velocity.y)
		# عبور تلقائي: عائق عند الساق والصدر خالٍ
		elif iv.y > 0.6 and not _wall(0.15).is_empty() and _wall(0.9).is_empty():
			pl.velocity.y = JUMP * 0.62
		if jbuf > 0.0 and (onf or coyote > 0.0):
			f_jump = true
			pl.velocity.y = JUMP
			jbuf = 0.0
			coyote = 0.0
			_play("2_Parkour_Suspension_Jump")
		elif jump_q and not onf and air_jumps < 1:
			f_djump = true
			air_jumps += 1
			pl.velocity.y = JUMP * 0.9
			jbuf = 0.0
			_play("2_Parkour_Suspension_Jump")
		if iv.y > 0.2 and not pl.is_on_floor() or iv.y > 0.5:
			var h := _wall(0.6)
			if not h.is_empty() and _climbable(h["position"] as Vector3):
				climbing = true
				f_climb = true
				Comms.think("climb")
				climb_n = h["normal"] as Vector3
	jump_q = false
	if not _step_up(dt):
		pl.move_and_slide()
	for ci in pl.get_slide_collision_count():
		var cc := pl.get_slide_collision(ci)
		var rbp := cc.get_collider() as RigidBody3D
		if rbp != null:
			rbp.sleeping = false
			var pv := Vector3(pl.velocity.x, 0.0, pl.velocity.z)
			rbp.linear_velocity = rbp.linear_velocity.lerp(pv * (1.0 / (1.0 + rbp.mass * 0.03)), 0.35)
	if pl.is_on_floor():
		moved += Vector2(pl.velocity.x, pl.velocity.z).length() * dt
	if _slash_buf > 0.0:
		_slash_buf -= dt
		if combat != null and not combat.cooling_down():
			_slash_buf = 0.0
			_slash()
	(mech as MechRig).animate(Vector2(pl.velocity.x, pl.velocity.z).length(), climbing, pl.is_on_floor(), dt)
	_wake -= dt # دوائر الماء خلف الآلة
	if _wake <= 0.0 and pl.global_position.y < BiomeWorld.WL + 0.7 and Vector2(pl.velocity.x, pl.velocity.z).length() > 1.0:
		_wake = 0.28
		React.ring(self, Vector3(pl.global_position.x, BiomeWorld.WL + 0.04, pl.global_position.z), 1.8, Color(0.85, 0.95, 1.0, 0.55), 0.8)
	if climbing:
		_mech_up = Vector3.UP
		mech.basis = Basis(Vector3.UP, mdl_yaw + PI) * Basis.from_scale(mech_sc) # وجه النموذج +Z
	else:
		var up_t := pl.get_floor_normal() if pl.is_on_floor() else Vector3.UP
		_mech_up = _mech_up.lerp(up_t, minf(1.0, dt * 7.0)).normalized()
		mech.basis = Basis(Quaternion(Vector3.UP, _mech_up) * Quaternion(Vector3.UP, mdl_yaw + PI)) * Basis.from_scale(mech_sc)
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

# عتبة منخفضة أمامه: يرفعه فوقها بلا قفز، والكاميرا تنعّم الارتفاع
func _step_up(dt: float) -> bool:
	var move := Vector3(pl.velocity.x, 0, pl.velocity.z) * dt
	if climbing or not pl.is_on_floor() or pl.velocity.y > 0.0 or move.length() < 0.012:
		return false
	var lift := Vector3.UP * 0.45
	var t := pl.global_transform
	var hit := KinematicCollision3D.new()
	if not pl.test_move(t, move, hit) or hit.get_normal().y > 0.3 or hit.get_collider() is RigidBody3D:
		return false
	if pl.test_move(t, lift) or pl.test_move(t.translated(lift), move.normalized() * 0.3):
		return false
	var up := t.translated(lift + move)
	var down := KinematicCollision3D.new()
	if not pl.test_move(up, -lift, down) or down.get_normal().y < 0.7:
		return false
	pl.global_position = up.origin + down.get_travel()
	return true

func _climb(iv: Vector2, dt: float) -> void:
	var lo := _wall(0.5)
	var hi := _wall(1.0)
	if jump_q:
		# قفز موجّه: للخلف أو جانبًا حسب العصا
		pl.velocity = climb_n * 5.5 + Vector3(0, 5.5, 0) + climb_n.cross(Vector3.UP) * -iv.x * 6.0
		climbing = false
		return
	if lo.is_empty() and hi.is_empty():
		climbing = false
		return
	if hi.is_empty() and iv.y > 0.0:
		# بلغنا الحافة: ارتقِ فوقها
		var lg := MechClimb.ledge_free(get_world_3d().direct_space_state, pl.global_position, _face(), 1)
		if lg["ok"]:
			_mant_a = pl.global_position
			_mant_b = lg["target"]
			_mant = 0.0
			pl.velocity = Vector3.ZERO
			climbing = false
			_say("تسلّقت الحافة")
		else:
			pl.velocity = Vector3(0, 0.5, 0)
		return
	if pl.is_on_floor() and iv.y < -0.1:
		climbing = false
		return
	var up := 0.0
	if iv.y > 0.1: up = 3.4
	elif iv.y < -0.1: up = -3.0
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * iv.x * 1.6
	mdl_yaw = lerp_angle(mdl_yaw, atan2(climb_n.x, climb_n.z), 1.0 - exp(-dt * 10.0))
	pl.velocity = pl.velocity.lerp(Vector3(0, up, 0) + side - climb_n * 1.5, 1.0 - exp(-dt * 11.0))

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

func _tut_ok() -> bool:
	match tut:
		0: return moved > 6.0
		1: return look_acc > 1.0
		2: return f_jump
		3: return f_djump
		4: return f_dash
		5: return f_climb
		6: return f_grap
		7: return f_chest
		8: return f_valve
		9: return pl.global_position.y > 4.5
	return false

func _tut_target() -> Vector3:
	match tut:
		5:
			if climb_pts.size() > 0: return (climb_pts[0] as Vector3) + Vector3(2.0, -1.5, 0)
		6:
			if anchors.size() > 0: return anchors[0]
		7: return chest_p
		8: return valve_p
	return Vector3.INF

func _tut_tick(dt: float) -> void:
	if tut >= TUT.size():
		return
	if tut_wait >= 0.0:
		tut_wait -= dt
		if tut_wait < 0.0:
			tut += 1
			tut_wait = -1.0
			moved = 0.0
			look_acc = 0.0
			f_jump = false; f_djump = false; f_dash = false; f_climb = false; f_grap = false; f_chest = false; f_valve = false
			if tut >= TUT.size():
				_say("اكتمل التدريب — الحي مفتوح لك")
		return
	if _tut_ok():
		tut_wait = 1.1

func _process(dt: float) -> void:
	msg_t = maxf(0.0, msg_t - dt)
	ctx_idx = -1
	var bd := 1e9
	for i in inter.size():
		var d := pl.global_position.distance_to(inter[i][1] as Vector3)
		if d < (inter[i][2] as float) and d < bd:
			bd = d
			ctx_idx = i
	_tut_tick(dt)
	ui.queue_redraw()
	var at := pl.get_global_transform_interpolated().origin # يمنع ارتعاش الصورة على الشاشات السريعة
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	cam_y = clampf(lerpf(cam_y, at.y, 1.0 - exp(-dt * 12.0)), at.y - 1.2, at.y + 1.2)
	var head := Vector3(at.x, cam_y + 1.55, at.z)
	if tps: # إزاحة كتف كألعاب التصويب، تنكمش قرب الجدران
		head += b.x * CameraArm.resolve(get_world_3d().direct_space_state, head, b.x, 0.5, 1) * 0.9
	if tps:
		mech.visible = true
		var cdir := b * Vector3(0, 0, 1)
		var cd := CameraArm.resolve(get_world_3d().direct_space_state, head, cdir, 3.4, 1)
		cam_d = cd if cd < cam_d else lerpf(cam_d, cd, 1.0 - exp(-dt * 5.0)) # يقترب فورًا ويبتعد بهدوء
		cam_p = head + cdir * cam_d
		cam_init = true
		cam.global_position = cam_p
	else:
		mech.visible = false
		cam.global_position = at + Vector3(0, 1.62, 0) + _face() * 0.3
	var spd := Vector2(pl.velocity.x, pl.velocity.z).length()
	# اهتزاز الكاميرا (Head Bob) لوزن الآلة
	var bob_val := 0.0
	if pl.is_on_floor() and spd > 0.1:
		t_t += dt * spd * 1.8
		bob_val = sin(t_t) * 0.04
		cam.global_position += b.x * cos(t_t * 0.5) * 0.02
	
	cam.global_position.y += bob_val - land_dip * 0.6
	cam.global_basis = b
	var tf := 70.0 + clampf(spd / SPD, 0.0, 1.5) * 3.0 + (14.0 if dash_t > 0.0 else 0.0) + (6.0 if gp_on else 0.0) - (14.0 if Stealth.talking else 0.0) # الحوار يقرّب الكاميرا بهدوء
	fov_now = lerpf(fov_now, tf, 1.0 - exp(-dt * 8.0))
	cam.fov = fov_now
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
	sh.radius = 0.5
	sh.height = MECH_H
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
			sq.transform = Transform3D(Basis(), fp + Vector3(0, MECH_H * 0.5 + 0.1, 0))
			if space.intersect_shape(sq, 1).is_empty():
				return fp + Vector3(0, 0.05, 0)
	return p

func _tp(p: Vector3, y: float) -> void:
	pl.global_position = p
	pl.velocity = Vector3.ZERO
	yaw = y
	mdl_yaw = y

var tt_last := -1
var tt_t := 0.0
var fired := {}
func _at(t: float, k: String) -> bool:
	if tt_t >= t and not fired.has(k):
		fired[k] = true
		return true
	return false

func _wall_spot() -> Vector3:
	for dz in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0, 2.5, -2.5, 3.0, -3.0]:
		var cand := _free_near(Vector3(-10.5, 0.3, -6.5 + dz), 0.0)
		if cand.x < -10.0 and cand.x > -11.0:
			return cand
	return Vector3(-10.5, 0.3, -6.5)

func _autotest(dt: float) -> void:
	t_t += dt
	if tut != tt_last:
		print("TEST tut=", tut, " t=", snappedf(t_t, 0.1))
		tt_last = tut
		tt_t = 0.0
		fired = {}
		test_in = Vector2.ZERO
	tt_t += dt
	if t_t > 170.0:
		print("TEST timeout tut=", tut)
		get_tree().quit()
	match tut:
		0:
			test_in = Vector2(0, 1)
		1:
			look_acc += 0.05
		2:
			if _at(0.3, "j"):
				jump_q = true
		3:
			if _at(0.3, "j1"):
				jump_q = true
			elif fired.has("j1") and not pl.is_on_floor() and _at(0.0, "j2"):
				jump_q = true
		4:
			if _at(0.3, "d"):
				_dash()
		5:
			if _at(0.0, "tp"):
				_tp(_wall_spot(), PI / 2.0)
			elif tt_t > 0.5:
				test_in = Vector2(0, 1)
			if _at(2.5, "shot"):
				_shot("climb")
		6:
			if _at(0.0, "tp"):
				_tp(_free_near(Vector3(4.0, 0.3, 10.0)), 0.0)
				pitch = 0.45
			elif _at(0.8, "g"):
				_grapple()
		7:
			if _at(0.0, "tp"):
				_tp(_free_near(chest_p + Vector3(0, 0, 2.0), 3.0), PI)
				pitch = -0.15
			elif _at(0.8, "ctx"):
				print("TEST ctx_idx=", ctx_idx)
				_shot("ctx")
			elif _at(1.2, "i"):
				_interact()
		8:
			if _at(0.0, "tp"):
				_tp(_free_near(valve_p + Vector3(0, 0, 2.0), 3.0), PI)
			elif _at(0.8, "i"):
				_interact()
		9:
			if _at(0.0, "tp"):
				_tp(_free_near(Vector3(4.0, 0.3, 10.0)), 0.0)
				pitch = 0.45
			elif _at(0.8, "g"):
				_grapple()
			elif _at(4.0, "shot"):
				_shot("escape")
		_:
			if tt_t > 1.5:
				_shot("done")
				print("TEST all done, y=", pl.global_position.y)
				get_tree().quit()
