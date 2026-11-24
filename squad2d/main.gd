extends Node2D
# فرقة التفكيك ٢D: جولات زرع وتفكيك من الأعلى. بلا دماء ولا موسيقى.
const W := 1600.0
const H := 900.0
const WEAP := {
	"carbine": {"n": "كاربين", "d": 18.0, "r": 0.12, "s": 0.05, "m": 30, "rl": 1.3, "c": 0},
	"smg": {"n": "رشاش", "d": 11.0, "r": 0.065, "s": 0.12, "m": 40, "rl": 1.2, "c": 400},
	"cannon": {"n": "مدفع", "d": 90.0, "r": 1.1, "s": 0.03, "m": 999, "rl": 0.1, "c": 0},
	"rifle": {"n": "قناصة", "d": 75.0, "r": 0.85, "s": 0.008, "m": 5, "rl": 1.9, "c": 700}}
const SITES := [Vector2(1330, 170), Vector2(1330, 730)]
const MAPS := [
	{"n": "الواحة", "floor": Color(0.80, 0.70, 0.52), "wall": Color(0.55, 0.42, 0.30),
	 "w": [[300, 200, 20, 300], [300, 620, 300, 20], [700, 120, 20, 330], [700, 560, 20, 220], [1000, 260, 300, 20], [1180, 260, 20, 280], [1000, 640, 300, 20], [480, 400, 120, 20], [880, 420, 100, 20], [1450, 420, 20, 60]]},
	{"n": "المستودع", "floor": Color(0.55, 0.58, 0.60), "wall": Color(0.32, 0.36, 0.40),
	 "w": [[250, 150, 200, 20], [250, 730, 200, 20], [550, 200, 20, 200], [550, 500, 20, 200], [850, 300, 20, 300], [850, 120, 250, 20], [850, 760, 250, 20], [1100, 350, 20, 200], [1100, 300, 140, 20], [1100, 580, 140, 20], [380, 430, 100, 40], [700, 430, 80, 40]]},
	{"n": "الحيّ", "floor": Color(0.62, 0.50, 0.42), "wall": Color(0.45, 0.30, 0.24),
	 "w": [[200, 300, 350, 20], [200, 580, 350, 20], [650, 100, 20, 250], [650, 550, 20, 250], [650, 420, 200, 20], [950, 200, 20, 220], [950, 500, 20, 220], [1100, 420, 250, 20], [1200, 100, 20, 160], [1200, 640, 20, 160], [400, 430, 40, 40]]}]
const GC := 40.0
const SKINS := ["s1", "h1", "sv", "mo", "r1"]
const SKIN_N := ["الجندي", "الغامض", "الناجي", "المخضرم", "الآلي"]
const TANKC := ["sand", "blue", "green", "red", "sand"]
const CHK := ["s1", "h1", "mo", "sv", "mb", "mr", "r1"]
const POSES := ["stand", "machine", "silencer", "gun", "reload"]
const T2 := ["fx_muzzle_02", "fx_smoke_05", "ub_blue", "ub_green", "ub_red", "ub_yellow", "ub_grey", "ur_red", "ur_blue", "car_suv_military", "ex0", "ex1", "ex2", "ex3", "ex4", "ex5", "ex6", "ex7", "ex8"]
const TEXS := ["tankBody_blue", "tankBody_red", "tankBody_sand", "tankBody_green", "tankBlue_barrel1", "tankRed_barrel1", "tankSand_barrel1", "tankGreen_barrel1", "tileSand1", "tileSand2", "crateWood", "crateMetal", "sandbagBeige", "barrelBlack_top", "treeGreen_small"]
var tex := {}
var vehs: Array = []
var fire_held := false
var fire_id := -1
var act_id := -1
var sbx := {}
var planes := []
var blasts := []
var skin := 0
var walls: Array = []
var mp := 0
var blocked := {}
var ents: Array = []
var bullets: Array = []
var smokes: Array = []
var flashes: Array = []
var bomb = null
var player: Dictionary
var state := "shop"
var st_t := 0.0
var round_t := 0.0
var score := [0, 0]
var rnd := 0
var credits := 600
var owned := ["carbine"]
var gad := {"flash": 2, "smoke": 1, "air": 0}
var armor := false
var msg := ""
var msg_t := 0.0
var font: Font
var ui: Control
var cam: Camera2D
var snd := {}
var joy_id := -1
var joy_o := Vector2.ZERO
var mv := Vector2.ZERO
var aim_id := -1
var aim_o := Vector2.ZERO
var aim_v := Vector2.ZERO
var btns := {}
var held_act := false
var shop_rects := []
var testing := false
var tt := 0.0
var shake := 0.0
var tut := true
var last_v := 0.0
var ended := false

func _ready() -> void:
	testing = "--test" in OS.get_cmdline_user_args()
	font = load("res://font.ttf")
	for n in TEXS:
		tex[n] = load("res://tex/%s.png" % n)
	for n in CHK:
		for p in POSES:
			tex["c_%s_%s" % [n, p]] = load("res://tex2/c_%s_%s.png" % [n, p])
	for n in T2:
		tex[n] = load("res://tex2/%s.png" % n)
	for c in ["blue", "green", "red", "yellow", "grey"]:
		var sb := StyleBoxTexture.new()
		sb.texture = tex["ub_" + c]
		sb.texture_margin_left = 18
		sb.texture_margin_right = 18
		sb.texture_margin_top = 18
		sb.texture_margin_bottom = 18
		sbx[c] = sb
	cam_zoom()
	var cf := ConfigFile.new()
	if cf.load("user://sq2.cfg") == OK:
		tut = not cf.get_value("s", "seen", false)
	if testing:
		tut = false
	for k in ["shot", "beep", "boom", "hit", "ok", "click"]:
		snd[k] = _wav({"shot": 160, "beep": 1400, "boom": 55, "hit": 500, "ok": 900, "click": 700}[k], {"shot": 0.1, "beep": 0.07, "boom": 0.9, "hit": 0.08, "ok": 0.25, "click": 0.04}[k], {"shot": 0.85, "beep": 0.0, "boom": 0.7, "hit": 0.4, "ok": 0.0, "click": 0.3}[k])
	cam = Camera2D.new()
	cam.zoom = Vector2(1.15, 1.15)
	add_child(cam)
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_ui_draw)
	cl.add_child(ui)
	_new_match()

func cam_zoom() -> void:
	snd["shot"] = load("res://sfx/shoot.ogg")
	snd["hit"] = load("res://sfx/hurt.ogg")
	snd["ok"] = load("res://sfx/level.ogg")

func _wav(freq: float, dur: float, noise: float) -> AudioStreamWAV:
	var n := int(22050 * dur)
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		var t := float(i) / 22050.0
		var e := pow(1.0 - float(i) / n, 2.0)
		var v := (sin(TAU * freq * t) * (1.0 - noise) + (randf() * 2.0 - 1.0) * noise) * e * 0.7
		d.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = d
	return w

func play(k: String, p: Vector2 = Vector2.ZERO) -> void:
	if testing:
		return
	var a := AudioStreamPlayer.new()
	a.stream = snd[k]
	if p != Vector2.ZERO and player != null:
		a.volume_db = -3.0 - clampf(p.distance_to(player.pos) / 120.0, 0.0, 18.0)
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func buzz(ms: int) -> void:
	if not testing:
		Input.vibrate_handheld(ms)

func say(t: String, d := 2.5) -> void:
	msg = t
	msg_t = d

# ---------- المباراة ----------
func _new_match() -> void:
	score = [0, 0]
	rnd = 0
	credits = 600
	owned = ["carbine"]
	gad = {"flash": 2, "smoke": 1, "air": 0}
	armor = false
	ended = false
	_new_round()

func _load_map() -> void:
	walls = [Rect2(0, 0, W, 20), Rect2(0, H - 20, W, 20), Rect2(0, 0, 20, H), Rect2(W - 20, 0, 20, H)]
	for r in MAPS[mp]["w"]:
		walls.append(Rect2(r[0], r[1], r[2], r[3]))
	blocked = {}
	for gx in int(W / GC):
		for gy in int(H / GC):
			var c := Vector2(gx + 0.5, gy + 0.5) * GC
			for w in walls:
				if (w as Rect2).grow(20.0).has_point(c):
					blocked[Vector2i(gx, gy)] = true
					break

func _mk(team: int, pos: Vector2, type: String, ai: bool) -> Dictionary:
	var hp := 100.0
	if type == "heavy":
		hp = 200.0
	if type == "tank":
		hp = 300.0
	return {"team": team, "pos": pos, "type": type, "hp": hp, "max": hp, "alive": true, "ang": 0.0 if team == 0 else PI, "wp": "carbine" if team == 0 else ["carbine", "smg", "rifle"].pick_random(), "ammo": 30, "cd": 0.0, "rl": 0.0, "path": [], "goal_t": 0.0, "think": randf() * 0.3, "tgt": null, "react": 0.0, "blind": 0.0, "act": 0.0, "ai": ai, "role": randi() % 2, "hurt": 0.0, "kills": 0, "wander": Vector2.ZERO, "veh": null, "stash": "carbine", "bang": 0.0}

func _new_round() -> void:
	rnd += 1
	mp = (rnd - 1) % MAPS.size()
	_load_map()
	ents = []
	bullets = []
	smokes = []
	flashes = []
	bomb = null
	var p := _mk(0, Vector2(120, 450), "op", testing)
	var wp: String = "carbine"
	if "rifle" in owned:
		wp = "rifle"
	elif "smg" in owned:
		wp = "smg"
	p.wp = wp
	p.ammo = WEAP[wp].m
	if armor:
		p.hp = 150.0
		p.max = 150.0
	player = p
	ents.append(p)
	ents.append(_mk(0, Vector2(120, 380), "flank", true))
	ents.append(_mk(0, Vector2(120, 520), "op", true))
	var types := ["patrol", "sniper", "heavy", "flank"]
	for i in 3:
		ents.append(_mk(1, Vector2(1480, 330 + i * 120), types[(rnd + i) % 4], true))
	if rnd >= 3:
		var tk := _mk(1, Vector2(1470, 450), "tank", true)
		tk.wp = "cannon"
		ents.append(tk)
	vehs = [{"kind": "tank", "pos": Vector2(210, 450), "hp": 400.0, "alive": true, "ang": 0.0}, {"kind": "car", "pos": Vector2(210, 560), "hp": 160.0, "alive": true, "ang": 0.0}]
	planes = []
	blasts = []
	for e in ents:
		e.ammo = WEAP[e.wp].m
	state = "shop"
	st_t = 3.0 if testing else 12.0
	round_t = 70.0
	say("الخريطة: " + MAPS[mp]["n"] + " — الجولة %d" % rnd, 3.0)

func _end_round(win: int, why: String) -> void:
	if state == "end":
		return
	state = "end"
	st_t = 1.0 if testing else 3.5
	score[win] += 1
	if win == 0:
		credits += 300
	else:
		credits += 150
	say(("فاز فريقك! " if win == 0 else "فاز الخصم. ") + why, 3.4)
	if testing:
		print("ROUND ", rnd, " win ", win, " ", why, " credits ", credits)
	if score[win] >= 4:
		ended = true
		st_t = 99999.0
		say(("انتصرتم في المباراة!" if win == 0 else "خسرتم المباراة") + " — المسوا للإعادة", 99999.0)
		if testing:
			print("MATCH OVER ", score)

func _alive(team: int) -> int:
	var n := 0
	for e in ents:
		if e.alive and e.team == team:
			n += 1
	return n

# ---------- فيزياء ----------
func _push(pos: Vector2, r: float) -> Vector2:
	for k in 2:
		for w in walls:
			var rc: Rect2 = w
			var cp := Vector2(clampf(pos.x, rc.position.x, rc.end.x), clampf(pos.y, rc.position.y, rc.end.y))
			var d := pos - cp
			var l := d.length()
			if l < r:
				if l < 0.001:
					d = Vector2(0, -1)
					l = 1.0
				pos = cp + d / l * r
	return pos

func los(a: Vector2, b: Vector2) -> bool:
	for w in walls:
		var rc: Rect2 = w
		var ps := [rc.position, Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.position.x, rc.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(a, b, ps[i], ps[(i + 1) % 4]) != null:
				return false
	for s in smokes:
		if Geometry2D.get_closest_point_to_segment(s.pos, a, b).distance_to(s.pos) < 70.0:
			return false
	return true

func find_path(a: Vector2, b: Vector2) -> Array:
	var s := Vector2i(int(a.x / GC), int(a.y / GC))
	var t := Vector2i(int(b.x / GC), int(b.y / GC))
	s = _free(s)
	t = _free(t)
	var open := [s]
	var came := {}
	var g := {s: 0.0}
	var closed := {}
	var guard := 0
	while open.size() > 0 and guard < 900:
		guard += 1
		var bi := 0
		var bf := 1e9
		for i in open.size():
			var c: Vector2i = open[i]
			var f: float = g[c] + Vector2(c).distance_to(Vector2(t))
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
			if n.x < 0 or n.y < 0 or n.x >= int(W / GC) or n.y >= int(H / GC) or closed.has(n) or blocked.has(n):
				continue
			if d.x != 0 and d.y != 0 and (blocked.has(Vector2i(cur.x + d.x, cur.y)) or blocked.has(Vector2i(cur.x, cur.y + d.y))):
				continue
			var ng: float = g[cur] + Vector2(d).length()
			if not g.has(n) or ng < g[n]:
				g[n] = ng
				came[n] = cur
				if not open.has(n):
					open.append(n)
	var out := []
	if not came.has(t) and t != s:
		return out
	var c2 := t
	while c2 != s:
		out.push_front((Vector2(c2) + Vector2(0.5, 0.5)) * GC)
		c2 = came[c2]
	return out

func _free(c: Vector2i) -> Vector2i:
	if not blocked.has(c):
		return c
	for r in range(1, 5):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var q := Vector2i(c.x + dx, c.y + dy)
				if not blocked.has(q) and q.x >= 0 and q.y >= 0:
					return q
	return c

# ---------- إطلاق النار ----------
func fire(e: Dictionary) -> void:
	var w = WEAP[e.wp]
	if e.cd > 0.0 or e.rl > 0.0 or e.ammo <= 0:
		if e.ammo <= 0 and e.rl <= 0.0:
			e.rl = w.rl
		return
	e.cd = w.r
	e.ammo -= 1
	var sp: float = w.s * (1.0 if e.ai == false else 1.5)
	var a: float = e.ang + randf_range(-sp, sp)
	var cn: bool = e.wp == "cannon"
	bullets.append({"p": e.pos + Vector2.from_angle(e.ang) * (44.0 if cn else 20.0), "v": Vector2.from_angle(a) * (650.0 if cn else 900.0), "d": w.d, "team": e.team, "src": e, "t": 1.6, "sp": 75.0 if cn else 0.0})
	play("shot", e.pos)
	if e == player:
		shake = 3.0
		buzz(15)

func _blast(p: Vector2, r: float, d: float, team: int, src) -> void:
	blasts.append({"pos": p, "t": 0.35, "r": r})
	play("boom", p)
	for o in ents:
		if o.alive and o.team != team and o.pos.distance_to(p) < r:
			hurt(o, d, src)

func _exit_veh(e: Dictionary, destroyed: bool) -> void:
	var v = e.veh
	e.veh = null
	e.wp = e.stash
	e.ammo = WEAP[e.wp].m
	e.pos = _push(v.pos + Vector2(55, 0), 15.0)
	if destroyed:
		v.alive = false
		_blast(v.pos, 80.0, 40.0, 0, e)
		say("دُمّرت الدبابة!", 1.5)

func hurt(e: Dictionary, d: float, src) -> void:
	if not e.alive:
		return
	if e.veh != null:
		e.veh.hp -= d
		e.hurt = 0.1
		if e.veh.hp <= 0.0:
			_exit_veh(e, true)
		return
	e.hp -= d
	e.hurt = 0.15
	if e == player:
		buzz(40)
		play("hit")
	if e.hp <= 0.0:
		e.alive = false
		if src != null:
			src.kills += 1
			if src == player:
				credits += 100
				say("تم تعطيل خصم +100", 1.2)
		if state == "live":
			if _alive(1) == 0:
				_end_round(0, "تم تعطيل جميع المدافعين")
			elif _alive(0) == 0 and bomb == null:
				_end_round(1, "تم تعطيل جميع المهاجمين")

func plant(e: Dictionary) -> void:
	if bomb != null or state != "live":
		return
	var best := 0
	if e.pos.distance_to(SITES[1]) < e.pos.distance_to(SITES[0]):
		best = 1
	bomb = {"pos": e.pos, "t": 25.0, "site": best, "def": 0.0}
	say("زُرعت القنبلة في الموقع " + ["A", "B"][best], 2.5)
	play("beep")
	for x in ents:
		x.path = []
		x.goal_t = 0.0

func _near_site(p: Vector2) -> bool:
	for s in SITES:
		if p.distance_to(s) < 75.0:
			return true
	return false

# ---------- ذكاء البوت ----------
func _ai(e: Dictionary, dt: float) -> Vector2:
	e.think -= dt
	if e.think <= 0.0:
		e.think = 0.25
		var best = null
		var bd := 650.0
		for o in ents:
			if o.alive and o.team != e.team:
				var d: float = o.pos.distance_to(e.pos)
				if d < bd and los(e.pos, o.pos):
					bd = d
					best = o
		if best != null and e.tgt != best:
			e.react = 0.35 + randf() * 0.3
		e.tgt = best
		if best == null:
			_goals(e)
	var dir := Vector2.ZERO
	if e.tgt != null and e.tgt.alive and e.blind <= 0.0:
		var to: Vector2 = e.tgt.pos - e.pos
		e.ang = lerp_angle(e.ang, to.angle(), 0.25)
		e.react -= dt
		if e.react <= 0.0:
			fire(e)
		if e.type == "flank":
			dir = to.orthogonal().normalized() * sin(tt * 1.3 + e.role)
		elif e.type != "sniper" and to.length() > 260.0:
			dir = to.normalized() * 0.6
		e.act = 0.0
	elif e.blind > 0.0:
		e.ang += dt * 6.0
		fire(e)
	else:
		while e.path.size() > 0 and (e.path[0] as Vector2).distance_to(e.pos) < 22.0:
			e.path.pop_front()
		if e.path.size() > 0:
			dir = ((e.path[0] as Vector2) - e.pos).normalized()
			e.ang = lerp_angle(e.ang, dir.angle(), 0.2)
		else:
			_act_here(e, dt)
	return dir

func _goals(e: Dictionary) -> void:
	e.goal_t -= 0.25
	if e.goal_t > 0.0 and e.path.size() > 0:
		return
	var tgt := Vector2.ZERO
	if e.team == 0:
		if bomb == null:
			tgt = SITES[e.role] + Vector2(randf_range(-40, 40), randf_range(-40, 40))
		else:
			tgt = bomb.pos + Vector2(randf_range(-110, 110), randf_range(-110, 110))
	else:
		if bomb == null:
			tgt = SITES[e.role] + Vector2(randf_range(-110, 110), randf_range(-110, 110))
			if e.type == "sniper":
				tgt = Vector2(1180, 450)
		else:
			tgt = bomb.pos + Vector2(30, 0)
	if e.pos.distance_to(tgt) > 40.0:
		e.path = find_path(e.pos, tgt)
		e.goal_t = 3.0

func _act_here(e: Dictionary, dt: float) -> void:
	if e.team == 0 and bomb == null and _near_site(e.pos):
		e.act += dt
		if e.act >= 3.0:
			e.act = 0.0
			plant(e)
	elif e.team == 1 and bomb != null and e.pos.distance_to(bomb.pos) < 60.0:
		e.act += dt
		bomb.def = max(bomb.def, e.act)
		if e.act >= 5.0:
			bomb = null
			_end_round(1, "تم تفكيك القنبلة")
	else:
		e.act = 0.0

# ---------- الحلقة ----------
func _physics_process(dt: float) -> void:
	tt += dt
	msg_t -= dt
	shake = max(0.0, shake - dt * 20.0)
	if testing:
		_test(dt)
	if state == "shop":
		st_t -= dt
		if st_t <= 0.0:
			state = "live"
			say("اقتحموا وازرعوا القنبلة", 2.0)
		_redraw()
		return
	if state == "end":
		st_t -= dt
		if st_t <= 0.0:
			_new_round()
		_redraw()
		return
	round_t -= dt
	if bomb != null:
		bomb.t -= dt
		if fmod(bomb.t, 1.0) > 0.92:
			play("beep")
		if bomb.t <= 0.0:
			play("boom")
			shake = 14.0
			bomb = null
			_end_round(0, "انفجرت القنبلة")
	elif round_t <= 0.0:
		_end_round(1, "انتهى الوقت")
	for e in ents:
		if not e.alive:
			continue
		e.cd -= dt
		e.blind -= dt
		e.hurt -= dt
		if e.rl > 0.0:
			e.rl -= dt
			if e.rl <= 0.0:
				e.ammo = WEAP[e.wp].m
		var v := Vector2.ZERO
		var sp := 215.0
		var pr := 15.0
		if e.type == "heavy":
			sp = 150.0
		if e.type == "tank" or (e.veh != null and e.veh.kind == "tank"):
			sp = 120.0
			pr = 26.0
		elif e.veh != null:
			sp = 270.0
			pr = 20.0
		if e.ai:
			v = _ai(e, dt) * sp
		else:
			v = _player_ctl(e, dt) * sp
		e.pos = _push(e.pos + v * dt, pr)
		if v.length() > 5.0:
			e.bang = lerp_angle(e.bang, v.angle(), 0.12)
		if e.veh != null:
			e.veh.pos = e.pos
			e.veh.ang = e.bang
			if e.veh.kind == "car" and v.length() > 150.0 and e.cd <= 0.0:
				for o in ents:
					if o.alive and o.team != e.team and o.pos.distance_to(e.pos) < 34.0:
						hurt(o, 45.0, e)
						e.cd = 0.5
						shake = 6.0
	for b in bullets:
		b.t -= dt
		var np: Vector2 = b.p + b.v * dt
		if not los(b.p, np):
			b.t = 0.0
			if b.sp > 0.0:
				_blast(b.p, b.sp, b.d * 0.5, b.team, b.src)
		else:
			for e in ents:
				var rr := 17.0
				if e.type == "tank" or (e.veh != null and e.veh.kind == "tank"):
					rr = 30.0
				elif e.veh != null:
					rr = 22.0
				if e.alive and e.team != b.team and e.pos.distance_to(np) < rr:
					hurt(e, b.d, b.src)
					if b.sp > 0.0:
						_blast(np, b.sp, b.d * 0.5, b.team, b.src)
					b.t = 0.0
					break
		b.p = np
	bullets = bullets.filter(func(b): return b.t > 0.0)
	for pl in planes:
		pl.t += dt
		var px: float = pl.tgt.x - 520.0 + pl.t * 900.0
		pl.x = px
		while pl.drop * 0.1 < pl.t and pl.drop < 12:
			pl.drop += 1
			_blast(Vector2(pl.tgt.x - 520.0 + pl.drop * 0.1 * 900.0, pl.tgt.y), 70.0, 60.0, 0, player)
	planes = planes.filter(func(pl): return pl.t < 1.4)
	for bl in blasts:
		bl.t -= dt
	blasts = blasts.filter(func(bl): return bl.t > 0.0)
	for s in smokes:
		s.t -= dt
	smokes = smokes.filter(func(s): return s.t > 0.0)
	flashes = flashes.filter(func(f): f.t -= dt; return f.t > 0.0)
	cam.position = cam.position.lerp(player.pos + Vector2.from_angle(player.ang) * 70.0, 0.18) + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	_redraw()

func _redraw() -> void:
	queue_redraw()
	ui.queue_redraw()

func _player_ctl(e: Dictionary, dt: float) -> Vector2:
	var m := mv
	if Input.is_key_pressed(KEY_A): m.x -= 1
	if Input.is_key_pressed(KEY_D): m.x += 1
	if Input.is_key_pressed(KEY_W): m.y -= 1
	if Input.is_key_pressed(KEY_S): m.y += 1
	var fire_on: bool = fire_held
	if aim_v.length() > 0.2:
		e.ang = lerp_angle(e.ang, aim_v.angle(), 0.5)
		if aim_v.length() > 0.92:
			fire_on = true
	elif not DisplayServer.is_touchscreen_available():
		e.ang = (get_global_mouse_position() - e.pos).angle()
		fire_on = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	elif m.length() > 0.3 and not fire_held:
		e.ang = lerp_angle(e.ang, m.angle(), 0.15)
	if fire_on:
		_assist(e)
		fire(e)
	if e.ammo <= 0 and e.rl <= 0.0:
		e.rl = WEAP[e.wp].rl
	if Input.is_key_pressed(KEY_E):
		held_act = true
	# زرع / تفكيك بالضغط المستمر
	var can: bool = (bomb == null and _near_site(e.pos)) or (bomb != null and e.pos.distance_to(bomb.pos) < 60.0)
	if held_act and can:
		e.act += dt
		if bomb == null and e.act >= 3.0:
			e.act = 0.0
			plant(e)
		elif bomb != null and e.act >= 5.0:
			bomb = null
			_end_round(1, "تم تفكيك القنبلة")
		m *= 0.2
	else:
		e.act = 0.0
	if Input.is_key_pressed(KEY_R) and e.rl <= 0.0:
		e.rl = WEAP[e.wp].rl
	if Input.is_key_pressed(KEY_Q):
		_gadget("flash")
	if Input.is_key_pressed(KEY_F):
		_gadget("smoke")
	if Input.is_key_pressed(KEY_V) and tt - last_v > 0.6:
		_toggle_veh()
	if Input.is_key_pressed(KEY_G):
		_gadget("air")
	return m.limit_length(1.0)

func _assist(e: Dictionary) -> void:
	var best = null
	var ba := 0.5
	for o in ents:
		if o.alive and o.team != e.team:
			var to: Vector2 = o.pos - e.pos
			var df: float = abs(angle_difference(e.ang, to.angle()))
			if to.length() < 600.0 and df < ba and los(e.pos, o.pos):
				ba = df
				best = o
	if best != null:
		e.ang = lerp_angle(e.ang, (best.pos - e.pos).angle(), 0.4)

func _toggle_veh() -> void:
	last_v = tt
	if not player.alive or state != "live":
		return
	if player.veh != null:
		_exit_veh(player, false)
		return
	for v in vehs:
		if v.alive and player.pos.distance_to(v.pos) < 80.0:
			player.stash = player.wp
			player.veh = v
			if v.kind == "tank":
				player.wp = "cannon"
				player.ammo = 999
			player.pos = v.pos
			say("ركبت " + ("الدبابة" if v.kind == "tank" else "السيارة"), 1.2)
			return

func _gadget(k: String) -> void:
	if gad[k] <= 0 or state != "live" or not player.alive:
		return
	gad[k] -= 1
	if k == "air":
		var tg: Vector2 = player.pos + Vector2.from_angle(player.ang) * 320.0
		planes.append({"tgt": Vector2(clampf(tg.x, 100, W - 100), clampf(tg.y, 60, H - 60)), "t": 0.0, "x": 0.0, "drop": 0})
		say("طائرة الدعم في الطريق", 1.5)
		return
	var p: Vector2 = player.pos + Vector2.from_angle(player.ang) * 220.0
	if k == "flash":
		flashes.append({"p": p, "t": 0.3})
		for e in ents:
			if e.team == 1 and e.alive and e.pos.distance_to(p) < 260.0 and los(p, e.pos):
				e.blind = 3.0
		say("وميض!", 0.8)
	else:
		smokes.append({"pos": p, "t": 8.0})
	play("click")

# ---------- الإدخال ----------
func _rect_btn(pos: Vector2) -> String:
	for k in btns:
		if (btns[k] as Rect2).has_point(pos):
			return k
	return ""

func _input(ev: InputEvent) -> void:
	if tut and ((ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed)):
		tut = false
		var cf := ConfigFile.new()
		cf.set_value("s", "seen", true)
		cf.save("user://sq2.cfg")
		return
	if ev is InputEventScreenTouch:
		var e := ev as InputEventScreenTouch
		if e.pressed:
			_press(e.position, e.index)
		else:
			_release(e.index)
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		if d.index == joy_id:
			mv = ((d.position - joy_o) / 80.0).limit_length(1.0)
		elif d.index == aim_id:
			aim_v = ((d.position - aim_o) / 80.0).limit_length(1.0)
	elif ev is InputEventMouseButton and not DisplayServer.is_touchscreen_available():
		var m := ev as InputEventMouseButton
		if m.pressed:
			_press(m.position, 99)
		else:
			_release(99)

func _press(p: Vector2, idx: int) -> void:
	if ended:
		_new_match()
		return
	if state == "shop":
		for r in shop_rects:
			if (r[0] as Rect2).has_point(p):
				_buy(r[1])
				return
	var b := _rect_btn(p)
	if b == "act":
		held_act = true
		act_id = idx
		return
	if b == "fire":
		fire_held = true
		fire_id = idx
		return
	if b == "flash" or b == "smoke":
		_gadget(b)
		return
	if b == "veh":
		_toggle_veh()
		return
	if b == "air":
		_gadget("air")
		return
	if b == "reload":
		if player.rl <= 0.0:
			player.rl = WEAP[player.wp].rl
		return
	var vw := get_viewport().get_visible_rect().size
	if p.x < vw.x * 0.45 and joy_id == -1:
		joy_id = idx
		joy_o = p
	elif aim_id == -1 and idx != 99:
		aim_id = idx
		aim_o = p

func _release(idx: int) -> void:
	if idx == act_id:
		held_act = false
		act_id = -1
	if idx == fire_id:
		fire_held = false
		fire_id = -1
	if idx == joy_id:
		joy_id = -1
		mv = Vector2.ZERO
	if idx == aim_id:
		aim_id = -1
		aim_v = Vector2.ZERO

func _buy(k: String) -> void:
	if k == "start":
		st_t = 0.0
	elif WEAP.has(k):
		if k in owned:
			player.wp = k
			player.ammo = WEAP[k].m
		elif credits >= WEAP[k].c:
			credits -= WEAP[k].c
			owned.append(k)
			player.wp = k
			player.ammo = WEAP[k].m
			play("ok")
	elif k == "flash" or k == "smoke":
		if credits >= 150:
			credits -= 150
			gad[k] += 1
			play("ok")
	elif k == "air":
		if credits >= 250:
			credits -= 250
			gad.air += 1
			play("ok")
	elif k == "skin":
		skin = (skin + 1) % SKINS.size()
		play("click")
	elif k == "armor" and not armor and credits >= 300:
		credits -= 300
		armor = true
		player.hp = 150.0
		player.max = 150.0
		play("ok")

# ---------- اختبار ذاتي ----------
func _test(dt: float) -> void:
	Engine.time_scale = 3.0
	if state == "shop":
		_buy("smg")
		_buy("air")
		_buy("smg")
	if state == "live" and player.veh == null and int(tt) % 13 == 4:
		player.pos = vehs[0].pos + Vector2(30, 0)
		_toggle_veh()
	if state == "live" and int(tt * 3) % 25 == 0:
		_gadget("air")
	if int(tt * 10) % 7 == 0 and state == "live":
		held_act = true
	if tt > 2.0 and tt < 2.05 or (tt > 5.5 and tt < 5.55):
		get_viewport().get_texture().get_image().save_png("/tmp/sq2_%d.png" % int(tt))
	if tt > 70.0 or ended:
		print("DONE rounds=", rnd, " score=", score)
		get_tree().quit()

# ---------- الرسم ----------
func _draw() -> void:
	var m = MAPS[mp]
	for gx in range(0, int(W), 128):
		for gy in range(0, int(H), 128):
			draw_texture_rect(tex["tileSand1" if (gx / 128 + gy / 128) % 2 == 0 else "tileSand2"], Rect2(gx, gy, 128, 128), false, m.floor.lightened(0.35))
	for i in 2:
		draw_circle(SITES[i], 75.0, Color(0.95, 0.8, 0.2, 0.25))
		draw_arc(SITES[i], 75.0, 0, TAU, 40, Color(0.95, 0.8, 0.2, 0.8), 3.0)
		draw_string(font, SITES[i] + Vector2(-12, 14), ["A", "B"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(0.5, 0.35, 0.0, 0.9))
	for w in walls:
		var rc: Rect2 = w
		draw_rect(Rect2(rc.position + Vector2(5, 7), rc.size), Color(0, 0, 0, 0.25))
		if rc.size.x == 56.0 and rc.size.y == 56.0:
			draw_texture_rect(tex["crateWood"] if int(rc.position.x) % 2 == 0 else tex["crateMetal"], rc, false)
		else:
			draw_rect(rc, m.wall)
			draw_rect(rc.grow(-3), m.wall.lightened(0.12))
	if bomb != null:
		var on: bool = fmod(bomb.t, 1.0) > 0.5
		draw_rect(Rect2(bomb.pos - Vector2(12, 8), Vector2(24, 16)), Color(0.85, 0.1, 0.1) if on else Color(0.4, 0.05, 0.05))
		draw_arc(bomb.pos, 110.0 * (1.0 - bomb.t / 25.0) + 10.0, 0, TAU, 30, Color(1, 0.2, 0.1, 0.5), 2.0)
	for e in ents:
		if not e.alive:
			if e.pos.distance_to(player.pos) < 700.0:
				draw_circle(e.pos, 13.0, Color(0.5, 0.5, 0.5, 0.6))
				draw_line(e.pos + Vector2(-8, -8), e.pos + Vector2(8, 8), Color(0.2, 0.2, 0.2), 3.0)
				draw_line(e.pos + Vector2(-8, 8), e.pos + Vector2(8, -8), Color(0.2, 0.2, 0.2), 3.0)
			continue
		if e.team != 0 and not los(player.pos, e.pos) and player.alive:
			continue
		if e.veh != null and e.veh.kind == "car":
			draw_set_transform(e.pos, e.bang, Vector2(2.4, 2.4))
			draw_texture(tex["car_suv_military"], -tex["car_suv_military"].get_size() / 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if e.veh != null and e.veh.kind == "car":
			draw_set_transform(e.pos, e.ang, Vector2(1.0, 1.0))
			draw_texture(tex["c_%s_stand" % SKINS[skin]], -Vector2(10, 21))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if e == player:
				draw_arc(e.pos, 34.0, 0, TAU, 24, Color.WHITE, 2.0)
			continue
		if e.type == "tank" or e.veh != null:
			_tank(e.pos, e.bang, e.ang, TANKC[skin] if e.team == 0 else "red")
			if e == player:
				draw_arc(e.pos, 34.0, 0, TAU, 24, Color.WHITE, 2.0)
			continue
		var key: String = "s1"
		if e == player:
			key = SKINS[skin]
		elif e.team == 1:
			key = {"patrol": "mb", "flank": "mr", "sniper": "h1", "heavy": "r1"}.get(e.type, "mb")
		var pose := "machine"
		if e.wp == "smg":
			pose = "silencer"
		elif e.wp == "rifle":
			pose = "gun"
		if e.rl > 0.0:
			pose = "reload"
		var tx: Texture2D = tex["c_%s_%s" % [key, pose]]
		var sc := 1.25 if e.type != "heavy" else 1.6
		var tint := Color.WHITE if e.team == 0 else Color(0.8, 0.9, 1.0)
		if e.hurt > 0.0:
			tint = Color(2, 2, 2)
		draw_circle(e.pos + Vector2(3, 5), 15.0, Color(0, 0, 0, 0.25))
		draw_set_transform(e.pos, e.ang, Vector2(sc, sc))
		draw_texture(tx, -Vector2(14, 21.5), tint)
		if e.cd > WEAP[e.wp].r - 0.05 and e.wp != "cannon":
			draw_texture_rect(tex["fx_muzzle_02"], Rect2(22, -14, 30, 28), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if e == player:
			draw_arc(e.pos, 22.0, 0, TAU, 24, Color.WHITE, 2.0)
			draw_line(e.pos + Vector2.from_angle(e.ang) * 30.0, e.pos + Vector2.from_angle(e.ang) * 220.0, Color(1, 1, 1, 0.12), 2.0)
		if e.blind > 0.0:
			draw_string(font, e.pos + Vector2(-8, -24), "؟", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		if e.act > 0.0 and not e.ai:
			draw_arc(e.pos, 30.0, -PI / 2, -PI / 2 + TAU * e.act / (3.0 if bomb == null else 5.0), 24, Color(1, 0.9, 0.2), 5.0)
	for v in vehs:
		if v.alive and player.veh != v:
			if v.kind == "tank":
				_tank(v.pos, v.ang, v.ang, TANKC[skin])
			else:
				draw_set_transform(v.pos, v.ang, Vector2(2.4, 2.4))
				draw_texture(tex["car_suv_military"], -tex["car_suv_military"].get_size() / 2.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_arc(v.pos, 38.0, 0, TAU, 24, Color(0.4, 1, 0.5, 0.8), 2.0)
	for bl in blasts:
		var fr: int = clampi(int((0.35 - bl.t) / 0.35 * 9.0), 0, 8)
		draw_texture_rect(tex["ex%d" % fr], Rect2(bl.pos - Vector2(bl.r, bl.r) * 1.4, Vector2(bl.r, bl.r) * 2.8), false)
	for b in bullets:
		draw_line(b.p, b.p - b.v * 0.03, Color(1, 0.95, 0.6), 3.0)
	for s in smokes:
		var al: float = clampf(s.t, 0.0, 1.5) / 1.5
		draw_texture_rect(tex["fx_smoke_05"], Rect2(s.pos - Vector2(110, 110), Vector2(220, 220)), false, Color(1, 1, 1, 0.95 * al))
		draw_texture_rect(tex["fx_smoke_05"], Rect2(s.pos - Vector2(70, 90), Vector2(170, 170)), false, Color(0.9, 0.9, 0.9, 0.8 * al))
	for pl in planes:
		var pp := Vector2(pl.x, pl.tgt.y)
		var pts := PackedVector2Array([Vector2(44, 0), Vector2(8, -8), Vector2(-6, -44), Vector2(-16, -44), Vector2(-10, -6), Vector2(-34, -4), Vector2(-40, -16), Vector2(-48, -16), Vector2(-44, 0), Vector2(-48, 16), Vector2(-40, 16), Vector2(-34, 4), Vector2(-10, 6), Vector2(-16, 44), Vector2(-6, 44), Vector2(8, 8)])
		var sh := PackedVector2Array()
		var bd := PackedVector2Array()
		for q in pts:
			sh.append(pp + q + Vector2(40, 60))
			bd.append(pp + q)
		draw_colored_polygon(sh, Color(0, 0, 0, 0.25))
		draw_colored_polygon(bd, Color(0.55, 0.6, 0.65))
	for f in flashes:
		draw_circle(f.p, 90.0, Color(1, 1, 1, f.t * 2.5))

func _tank(p: Vector2, bang: float, tang: float, c: String) -> void:
	var body: Texture2D = tex["tankBody_" + c]
	var bar: Texture2D = tex["tank" + c.capitalize() + "_barrel1"]
	draw_set_transform(p + Vector2(4, 6), bang + PI / 2.0, Vector2.ONE)
	draw_texture_rect(body, Rect2(-27, -27, 54, 54), false, Color(0, 0, 0, 0.25))
	draw_set_transform(p, bang + PI / 2.0, Vector2.ONE)
	draw_texture_rect(body, Rect2(-27, -27, 54, 54), false)
	draw_set_transform(p, tang + PI / 2.0, Vector2.ONE)
	draw_texture_rect(bar, Rect2(-9, -34, 18, 38), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _txt(t: String, p: Vector2, sz: int, col := Color.WHITE, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	ui.draw_string(font, p + Vector2(2, 2), t, al, w, sz, Color(0, 0, 0, 0.7))
	ui.draw_string(font, p, t, al, w, sz, col)

func _ui_draw() -> void:
	if player == null:
		return
	var vw := ui.get_viewport_rect().size
	_txt("%d : %d      %d      ⚔ %d/%d" % [score[0], score[1], int(max(0.0, round_t if bomb == null else bomb.t)), _alive(0), _alive(1)], Vector2(0, 38), 32, Color.WHITE, vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	var hpw := 220.0 * clampf(player.hp / player.max, 0.0, 1.0)
	ui.draw_rect(Rect2(20, vw.y - 50, 220, 18), Color(0, 0, 0, 0.5))
	ui.draw_rect(Rect2(20, vw.y - 50, hpw, 18), Color(0.3, 0.8, 0.4))
	_txt("%s  %d/%d" % [WEAP[player.wp].n, player.ammo, WEAP[player.wp].m] + ("  ⟳" if player.rl > 0.0 else ""), Vector2(20, vw.y - 62), 24)
	_txt("رصيد %d   وميض %d   دخان %d   طائرة %d" % [credits, gad.flash, gad.smoke, gad.air], Vector2(20, 70), 22)
	if msg_t > 0.0:
		_txt(msg, Vector2(0, vw.y * 0.3), 34, Color(1, 0.95, 0.6), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	# أزرار
	btns = {}
	btns = {}
	var rw := vw.x
	var rh := vw.y
	btns["fire"] = Rect2(rw - 190, rh - 190, 160, 160)
	ui.draw_texture_rect(tex["ur_red"], btns["fire"], false, Color(1, 1, 1, 0.85))
	_txt("أطلق", btns["fire"].position + Vector2(0, 92), 30, Color.WHITE, 160, HORIZONTAL_ALIGNMENT_CENTER)
	_btn("act", Rect2(rw - 350, rh - 140, 140, 100), "زرع/فكّ", "yellow")
	_btn("veh", Rect2(rw - 350, rh - 250, 140, 90), "ركوب" if player.veh == null else "انزل", "green")
	_btn("reload", Rect2(rw - 190, rh - 270, 160, 70), "تلقيم", "blue")
	_btn("flash", Rect2(rw - 500, rh - 110, 110, 80), "وميض", "grey")
	_btn("smoke", Rect2(rw - 500, rh - 200, 110, 80), "دخان", "grey")
	_btn("air", Rect2(rw - 500, rh - 290, 110, 80), "طائرة", "red")
	if joy_id != -1:
		ui.draw_arc(joy_o, 80.0, 0, TAU, 32, Color(1, 1, 1, 0.4), 3.0)
		ui.draw_circle(joy_o + mv * 80.0, 26.0, Color(1, 1, 1, 0.5))
	if aim_id != -1:
		ui.draw_arc(aim_o, 80.0, 0, TAU, 32, Color(1, 0.5, 0.4, 0.4), 3.0)
		ui.draw_circle(aim_o + aim_v * 80.0, 26.0, Color(1, 0.5, 0.4, 0.6))
	shop_rects = []
	if state == "shop":
		ui.draw_rect(Rect2(vw.x * 0.1, 90, vw.x * 0.8, vw.y - 150), Color(0, 0, 0, 0.72))
		_txt("المتجر — يبدأ بعد %d ث" % int(st_t), Vector2(0, 135), 34, Color(1, 0.9, 0.5), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
		var items := [["smg", "رشاش 400"], ["rifle", "قناصة 700"], ["flash", "وميض 150"], ["smoke", "دخان 150"], ["armor", "درع 300"], ["air", "طائرة 250"], ["skin", "سكن: " + SKIN_N[skin]], ["start", "ابدأ الآن"]]
		for i in items.size():
			var r := Rect2(vw.x * 0.1 + 30 + (i % 3) * (vw.x * 0.8 - 60) / 3.0, 170 + (i / 3) * 110, (vw.x * 0.8 - 90) / 3.0, 90)
			var owned_it: bool = items[i][0] in owned or (items[i][0] == "armor" and armor)
			ui.draw_style_box(sbx["green" if owned_it else "blue"], r)
			_txt(items[i][1] + (" ✓" if owned_it else ""), r.position + Vector2(0, 55), 30, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			shop_rects.append([r, items[i][0]])
		_txt("اضغط سلاحًا مملوكًا لاختياره", Vector2(0, vw.y - 30), 22, Color(0.8, 0.8, 0.8), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	if tut:
		ui.draw_rect(Rect2(0, 0, vw.x, vw.y), Color(0, 0, 0, 0.82))
		var lines := ["يسار الشاشة: اسحب للحركة", "يمين الشاشة: اسحب للتصويب (الدفع بقوة = إطلاق)", "اذهب إلى A أو B واضغط «زرع/فكّ» مطولًا", "قرب دبابتك اضغط «دبابة» للركوب، و«طائرة» لقصف الهدف", "المس للبدء"]
		for i in lines.size():
			_txt(lines[i], Vector2(0, vw.y * 0.25 + i * 50), 30, Color.WHITE, vw.x, HORIZONTAL_ALIGNMENT_CENTER)

func _btn(k: String, r: Rect2, t: String, c: String) -> void:
	btns[k] = r
	ui.draw_style_box(sbx[c], r)
	_txt(t, r.position + Vector2(0, r.size.y * 0.62), 24, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
