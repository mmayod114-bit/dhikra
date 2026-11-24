extends Node3D
# فرقة التفكيك ٣D: اقتحام وتفكيك. بلا دماء: الإصابة «تعطيل» فقط. بلا موسيقى.

const GX := -22.0
const GZ := -17.0
const GW := 44
const GH := 34
const WALLS := [
	[0, -16, 40, 1], [0, 16, 40, 1], [-20, 0, 1, 32], [20, 0, 1, 32],
	[-14.5, 0, 11, 1], [0, 0, 8, 1], [14.5, 0, 11, 1],
	[-6.5, 6, 3, 1.5], [6.5, 6, 3, 1.5], [0, -6, 4, 1.5],
	[-16, -5, 2, 2], [16, -5, 2, 2], [-10, -12, 1, 5], [10, -12, 1, 5],
	[-12, 9, 2, 2], [12, 9, 2, 2]]
const SITES := {"A": Vector3(-13, 0, -9), "B": Vector3(13, 0, -9)}
const WIN_SCORE := 4

var actors: Array = []
var state := 0 # 0 تحضير 1 جارية 2 انتهت
var planted := false
var bomb_pos := Vector3.ZERO
var bomb_t := 0.0
var round_t := 0.0
var prep_t := 0.0
var score := [0, 0]
var rnd := 0
var player: Actor
var cam: Camera3D
var pitch := 0.0
var blocked := PackedByteArray()
var bomb_node: Node3D
var font: Font
var lbl_top: Label
var lbl_hp: Label
var lbl_msg: Label
var lbl_hint: Label
var hit_rect: ColorRect
var btn_fire: Control
var btn_act: Control
var joy_id := -1
var joy_o := Vector2.ZERO
var joy_v := Vector2.ZERO
var look_id := -1
var fire_down := false
var act_down := false
var act_prog := 0.0
var fire_cd := 0.0
var ended := false
var testing := false
var snd := {}
var apl: AudioStreamPlayer

func _ready() -> void:
	testing = "--test" in OS.get_cmdline_user_args()
	font = load("res://font.ttf")
	_world()
	_grid()
	_sounds()
	_hud()
	for i in 6:
		var a := Actor.new()
		a.setup(0 if i < 3 else 1, self, i == 0)
		a.role = "AB"[i % 2]
		add_child(a)
		actors.append(a)
	player = actors[0]
	cam = Camera3D.new()
	cam.fov = 78
	cam.position.y = 1.55
	cam.near = 0.05
	player.add_child(cam)
	_gun_view()
	_new_round()

func _world() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.7, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.78)
	env.ambient_light_energy = 0.8
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 0.9
	add_child(sun)
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 32), Color(0.78, 0.68, 0.5), true)
	for w in WALLS:
		var h := 3.0
		var col := Color(0.62, 0.5, 0.38)
		if w[2] <= 3 and w[3] <= 3 and w[0] != 0 or (w[0] == 0 and w[1] == -6):
			h = 1.3
			col = Color(0.45, 0.55, 0.4)
		if abs(w[0]) == 20 or abs(w[1]) == 16:
			col = Color(0.5, 0.4, 0.32)
		_box(Vector3(w[0], h / 2.0, w[1]), Vector3(w[2], h, w[3]), col, true)
	for k in SITES:
		var p: Vector3 = SITES[k]
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(5, 5)
		m.mesh = q
		m.rotation_degrees.x = -90
		m.position = p + Vector3(0, 0.02, 0)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.9, 0.8, 0.2, 0.55)
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mt
		add_child(m)

func _box(p: Vector3, s: Vector3, c: Color, solid: bool) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.position = p
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s
	m.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	m.material_override = mt
	b.add_child(m)
	if solid:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s
		cs.shape = sh
		b.add_child(cs)
	add_child(b)

func _grid() -> void:
	blocked.resize(GW * GH)
	for w in WALLS:
		var x0: int = int(floor(w[0] - w[2] / 2.0 - 0.45 - GX))
		var x1: int = int(floor(w[0] + w[2] / 2.0 + 0.45 - GX))
		var z0: int = int(floor(w[1] - w[3] / 2.0 - 0.45 - GZ))
		var z1: int = int(floor(w[1] + w[3] / 2.0 + 0.45 - GZ))
		for x in range(x0, x1 + 1):
			for z in range(z0, z1 + 1):
				if x >= 0 and x < GW and z >= 0 and z < GH:
					blocked[z * GW + x] = 1

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x - GX)), 0, GW - 1), clampi(int(floor(p.z - GZ)), 0, GH - 1))

func _free_near(c: Vector2i) -> Vector2i:
	if blocked[c.y * GW + c.x] == 0:
		return c
	for r in range(1, 5):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var q := Vector2i(c.x + dx, c.y + dz)
				if q.x >= 0 and q.x < GW and q.y >= 0 and q.y < GH and blocked[q.y * GW + q.x] == 0:
					return q
	return c

func find_path(a: Vector3, b: Vector3) -> Array:
	var s := _free_near(_cell(a))
	var t := _free_near(_cell(b))
	var open := [s]
	var came := {}
	var gs := {s: 0.0}
	var closed := {}
	var guard := 0
	while open.size() > 0 and guard < 1500:
		guard += 1
		var bi := 0
		var bf := 1e9
		for i in open.size():
			var c: Vector2i = open[i]
			var f: float = gs[c] + Vector2(c).distance_to(Vector2(t))
			if f < bf:
				bf = f
				bi = i
		var cur: Vector2i = open[bi]
		open.remove_at(bi)
		if cur == t:
			break
		closed[cur] = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var n: Vector2i = cur + d
			if n.x < 0 or n.x >= GW or n.y < 0 or n.y >= GH or closed.has(n):
				continue
			if blocked[n.y * GW + n.x] == 1:
				continue
			if d.x != 0 and d.y != 0 and (blocked[cur.y * GW + n.x] == 1 or blocked[n.y * GW + cur.x] == 1):
				continue
			var ng: float = gs[cur] + Vector2(d).length()
			if not gs.has(n) or ng < gs[n]:
				gs[n] = ng
				came[n] = cur
				if not open.has(n):
					open.append(n)
	var out: Array = []
	var c2 := t
	if not came.has(t) and t != s:
		return out
	while c2 != s:
		out.push_front(Vector3(c2.x + GX + 0.5, 0, c2.y + GZ + 0.5))
		c2 = came[c2]
	return out

func site_pos(r: String) -> Vector3:
	return SITES[r]

func los(a: Vector3, b: Vector3, ex: Node) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ---------- أصوات آلية ----------
func _wav(freq: float, dur: float, noise: float, vol: float) -> AudioStreamWAV:
	var n := int(22050 * dur)
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		var t := float(i) / 22050.0
		var env := pow(1.0 - float(i) / n, 2.0)
		var v := (sin(TAU * freq * t) * (1.0 - noise) + (randf() * 2.0 - 1.0) * noise) * env * vol
		d.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = d
	return w

func _sounds() -> void:
	snd["shot"] = _wav(180, 0.12, 0.8, 0.7)
	snd["beep"] = _wav(1400, 0.08, 0.0, 0.5)
	snd["hit"] = _wav(500, 0.1, 0.4, 0.6)
	snd["boom"] = _wav(60, 0.9, 0.7, 1.0)
	snd["ok"] = _wav(900, 0.25, 0.0, 0.6)
	apl = AudioStreamPlayer.new()
	add_child(apl)

func play(k: String) -> void:
	if testing:
		return
	var p := AudioStreamPlayer.new()
	p.stream = snd[k]
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# ---------- واجهة ----------
func _lbl(sz: int, al: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = al
	return l

func _hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(root)
	hit_rect = ColorRect.new()
	hit_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit_rect.color = Color(1, 0, 0, 0)
	hit_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hit_rect)
	lbl_top = _lbl(30, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_top.position = Vector2(-300, 8)
	lbl_top.size = Vector2(600, 40)
	root.add_child(lbl_top)
	lbl_hp = _lbl(34, HORIZONTAL_ALIGNMENT_LEFT)
	lbl_hp.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lbl_hp.position = Vector2(20, -60)
	lbl_hp.size = Vector2(300, 50)
	root.add_child(lbl_hp)
	lbl_msg = _lbl(44, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_msg.set_anchors_preset(Control.PRESET_CENTER)
	lbl_msg.position = Vector2(-400, -120)
	lbl_msg.size = Vector2(800, 120)
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	root.add_child(lbl_msg)
	lbl_hint = _lbl(26, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lbl_hint.position = Vector2(-300, -110)
	lbl_hint.size = Vector2(600, 40)
	root.add_child(lbl_hint)
	var ch := _lbl(34, HORIZONTAL_ALIGNMENT_CENTER)
	ch.text = "+"
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.position = Vector2(-20, -24)
	ch.size = Vector2(40, 48)
	root.add_child(ch)
	btn_fire = _btn(root, "أطلق", Control.PRESET_BOTTOM_RIGHT, Vector2(-170, -170), Color(0.8, 0.25, 0.2, 0.55))
	btn_act = _btn(root, "زرع", Control.PRESET_BOTTOM_RIGHT, Vector2(-310, -110), Color(0.9, 0.7, 0.2, 0.55))

func _btn(root: Control, t: String, pre: int, pos: Vector2, col: Color) -> Control:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_preset(pre)
	r.position = pos
	r.size = Vector2(130, 130)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _lbl(30, HORIZONTAL_ALIGNMENT_CENTER)
	l.text = t
	l.size = Vector2(130, 130)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(l)
	root.add_child(r)
	return r

func hud_hit() -> void:
	hit_rect.color = Color(1, 0, 0, 0.35)
	play("hit")

func _gun_view() -> void:
	var g := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.07, 0.35)
	g.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.15, 0.15, 0.18)
	g.material_override = mt
	g.position = Vector3(0.2, -0.22, -0.5)
	cam.add_child(g)

# ---------- جولات ----------
func _new_round() -> void:
	rnd += 1
	planted = false
	if bomb_node:
		bomb_node.queue_free()
		bomb_node = null
	state = 0
	prep_t = 2.0 if testing else 4.0
	round_t = 75.0
	var ti := 0
	var ci := 0
	for a in actors:
		var e: Actor = a
		var p := Vector3.ZERO
		if e.team == 0:
			p = Vector3(-3 + ti * 3, 0, 13)
			ti += 1
			e.reset_round(p)
			e.rotation.y = 0.0
		else:
			p = Vector3(-4 + ci * 4, 0, -13)
			ci += 1
			e.reset_round(p)
			e.rotation.y = PI
	pitch = 0.0
	cam.rotation.x = 0.0
	lbl_msg.text = "الجولة %d\nاقتحموا الموقع وازرعوا القنبلة" % rnd
	act_prog = 0.0

func _end_round(winner: int, why: String) -> void:
	if state == 2:
		return
	state = 2
	score[winner] += 1
	lbl_msg.text = ("فاز فريقك! " if winner == 0 else "فاز الخصم. ") + why
	prep_t = 3.5
	if score[winner] >= WIN_SCORE:
		ended = true
		lbl_msg.text = ("انتصرتم في المباراة! 🎉" if winner == 0 else "خسرتم المباراة") + "\nالنتيجة %d : %d — المسوا للبدء من جديد" % [score[0], score[1]]
	if testing:
		print("ROUND ", rnd, " winner ", winner, " ", why)

func on_death(a: Actor, from: Actor) -> void:
	if state != 1:
		return
	var t0 := 0
	var t1 := 0
	for x in actors:
		var e: Actor = x
		if e.alive:
			if e.team == 0:
				t0 += 1
			else:
				t1 += 1
	if t1 == 0:
		_end_round(0, "تم تعطيل جميع المدافعين")
	elif t0 == 0 and not planted:
		_end_round(1, "تم تعطيل جميع المهاجمين")

func shoot(s: Actor, t: Actor, d: float) -> void:
	play("shot")
	var p := clampf(0.8 - d * 0.025, 0.12, 0.7)
	if t.is_player:
		p *= 0.7
	if randf() < p:
		t.hurt(16.0 if t.is_player else 20.0, s)

func plant(a: Actor) -> void:
	if planted or state != 1:
		return
	planted = true
	var best := "A"
	var bd := 1e9
	for k in SITES:
		var d: float = a.global_position.distance_to(SITES[k])
		if d < bd:
			bd = d
			best = k
	bomb_pos = SITES[best]
	bomb_t = 25.0
	bomb_node = Node3D.new()
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.25, 0.35)
	m.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.9, 0.1, 0.1)
	mt.emission_enabled = true
	mt.emission = Color(1, 0.1, 0.1)
	m.material_override = mt
	bomb_node.add_child(m)
	bomb_node.position = bomb_pos + Vector3(0, 0.15, 0)
	add_child(bomb_node)
	lbl_msg.text = "تم زرع القنبلة في الموقع " + best
	play("beep")
	for x in actors:
		var e: Actor = x
		e.goal_t = 0.0
		e.path = []

func defuse(a: Actor) -> void:
	if not planted or state != 1:
		return
	planted = false
	_end_round(1, "تم تفكيك القنبلة")

func _explode() -> void:
	play("boom")
	_end_round(0, "انفجرت القنبلة (مناطق التدريب آمنة)")

# ---------- لعب ----------
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var e := ev as InputEventScreenTouch
		if e.pressed:
			if ended:
				_restart()
				return
			if btn_fire.get_global_rect().has_point(e.position):
				fire_down = true
			elif btn_act.get_global_rect().has_point(e.position):
				act_down = true
			elif e.position.x < get_viewport().get_visible_rect().size.x * 0.4 and joy_id == -1:
				joy_id = e.index
				joy_o = e.position
			elif look_id == -1:
				look_id = e.index
		else:
			if e.index == joy_id:
				joy_id = -1
				joy_v = Vector2.ZERO
			if e.index == look_id:
				look_id = -1
			fire_down = false if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else fire_down
			act_down = false if not Input.is_key_pressed(KEY_E) else act_down
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		if d.index == joy_id:
			joy_v = ((d.position - joy_o) / 70.0).limit_length(1.0)
		elif d.index == look_id:
			_look(d.relative * 0.0045)
	elif ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((ev as InputEventMouseMotion).relative * 0.003)
	elif ev is InputEventMouseButton:
		var m := ev as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not DisplayServer.is_touchscreen_available():
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			fire_down = m.pressed
			if m.pressed and ended:
				_restart()

func _look(r: Vector2) -> void:
	player.rotation.y -= r.x
	pitch = clampf(pitch - r.y, -1.3, 1.3)
	cam.rotation.x = pitch

func _restart() -> void:
	ended = false
	score = [0, 0]
	rnd = 0
	_new_round()

func _near_site() -> bool:
	for k in SITES:
		var p: Vector3 = SITES[k]
		if Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length() < 3.0:
			return true
	return false

func _player_fire() -> void:
	play("shot")
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 60.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 3)
	q.exclude = [player.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and r["collider"] is Actor:
		var a: Actor = r["collider"]
		if a.team != 0:
			var head: bool = r["position"].y > 1.45
			a.hurt(100.0 if head else 34.0, player)
			lbl_hint.text = "إصابة!" if not head else "إصابة الرأس! تعطيل فوري"

func _physics_process(dt: float) -> void:
	hit_rect.color.a = maxf(0.0, hit_rect.color.a - dt * 0.8)
	var al := 0
	for x in actors:
		if (x as Actor).alive and (x as Actor).team == 0:
			al += 1
	var dl := 0
	for x in actors:
		if (x as Actor).alive and (x as Actor).team == 1:
			dl += 1
	var tm := maxf(0.0, round_t if not planted else bomb_t)
	lbl_top.text = "%d  :  %d      %d      ⚔ %d / %d" % [score[0], score[1], int(ceil(tm)), al, dl]
	if planted:
		lbl_top.text += "   💣"
	lbl_hp.text = "الصحة %d" % int(max(player.hp, 0.0))
	if state != 1:
		prep_t -= dt
		if prep_t <= 0.0 and not ended:
			if state == 0:
				state = 1
				lbl_msg.text = ""
			else:
				_new_round()
		return
	round_t -= dt
	if planted:
		bomb_t -= dt
		if int(bomb_t * 2) % 2 == 0 and fmod(bomb_t, 1.0) > 0.9:
			play("beep")
		if bomb_t <= 0.0:
			_explode()
			return
	elif round_t <= 0.0:
		_end_round(1, "انتهى الوقت")
		return
	if lbl_hint.text != "" and randf() < 0.02:
		lbl_hint.text = ""
	# حركة اللاعب
	if player.alive:
		var mv := joy_v
		if Input.is_key_pressed(KEY_A): mv.x -= 1
		if Input.is_key_pressed(KEY_D): mv.x += 1
		if Input.is_key_pressed(KEY_W): mv.y -= 1
		if Input.is_key_pressed(KEY_S): mv.y += 1
		mv = mv.limit_length(1.0)
		var b := player.global_transform.basis
		player.velocity = (b.x * mv.x + b.z * mv.y) * 5.0
		player.move_and_slide()
		player.position.y = 0.0
		fire_cd -= dt
		if fire_down and fire_cd <= 0.0:
			fire_cd = 0.14
			_player_fire()
		# زرع/تفكيك بالضغط المستمر
		if Input.is_key_pressed(KEY_E):
			act_down = true
		elif not _touch_act_held():
			act_down = false
		var can := (not planted and _near_site()) or (planted and Vector2(bomb_pos.x - player.global_position.x, bomb_pos.z - player.global_position.z).length() < 2.2)
		var need := 3.0 if not planted else 5.0
		if act_down and can:
			act_prog += dt
			lbl_hint.text = ("جارٍ الزرع %d%%" if not planted else "جارٍ التفكيك %d%%") % int(act_prog / need * 100.0)
			if act_prog >= need:
				act_prog = 0.0
				plant(player)
		else:
			if act_prog > 0.0:
				lbl_hint.text = ""
			act_prog = 0.0
		(btn_act.get_child(0) as Label).text = "زرع" if not planted else "فكّ"
	else:
		lbl_hint.text = "تم تعطيلك — شاهد زملاءك"
	if testing:
		_test_drive()

func _touch_act_held() -> bool:
	return act_down and DisplayServer.is_touchscreen_available()

var _tt := 0.0
func _test_drive() -> void:
	_tt += dt_fix
	if _tt > 9.0 and _tt < 9.05:
		get_viewport().get_texture().get_image().save_png("/tmp/sq_a.png")
		print("SHOT")
	if _tt > 30.0 and not _quit:
		_quit = true
		print("DONE rounds=", rnd, " score=", score)
		get_tree().quit()
const dt_fix := 0.01667
var _quit := false
