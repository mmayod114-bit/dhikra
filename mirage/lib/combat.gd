class_name Combat
extends Node3D
## قتال الآلات: سيف ومدفع، جيوش آلية ومقرات وزعماء. كل الأعداء آلات صمّاء بلا ملامح.
## القصة تُربط بتعديل BASES فقط (الاسم، الموضع، الجنود، الزعيم).

const BASES := [
	{"name": "مقر الرمال", "at": Vector2(150, -150), "walkers": 6, "drones": 4, "boss": "المدمّر", "hp": 400, "model": "turret"},
	{"name": "مقر الغابة", "at": Vector2(-170, -150), "walkers": 8, "drones": 6, "boss": "الحصّاد", "hp": 600, "model": "astro"},
	{"name": "مقر الحديد", "at": Vector2(30, 260), "walkers": 10, "drones": 8, "boss": "العملاق", "hp": 900, "model": "sweeper"},
]

var host: Node
var arsenal: Arsenal
var arena: Arena
var alert: Alert
var board: Board
var cine: Cine
var tactics: Tactics
var _hex_done := false
var moves: BossMoves
var _region := -1
var _was_level := 0
## حرّاس القطاعات: بقية الأنماط العشرة
const GUARDS := [
	{"boss": "حفّارة الصدع العميق", "model": "drill", "at": Vector2(-330, -60), "hp": 450},
	{"boss": "مصفاة العادم الحرارية", "model": "exhaust", "at": Vector2(300, -250), "hp": 450},
	{"boss": "رافعة القنوات المغناطيسية", "model": "crane", "at": Vector2(-300, 230), "hp": 500},
	{"boss": "قاطعة المفاصل المزدوجة", "model": "cutter", "at": Vector2(230, 90), "hp": 420},
	{"boss": "بطارية القذائف المتعددة", "model": "battery", "at": Vector2(-80, 370), "hp": 500},
	{"boss": "مُثبِّت المحاور", "model": "pinner", "at": Vector2(330, 260), "hp": 550},
	{"boss": "مولّد الترددات البلورية", "model": "resonator", "at": Vector2(-390, -250), "hp": 600},
	{"boss": "نواة التبريد والتفريغ", "model": "core", "at": Vector2(130, -360), "hp": 800},
]
const LAST := {"boss": "مُجَمِّع الطاقة السداسي", "model": "hex", "hp": 1600, "at": Vector2(0, -330)}
var hp := 100.0
var units: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var _cool := 0.0
var _hud: Hud
var _metal: StandardMaterial3D
var _dark: StandardMaterial3D
var _centre := Vector2.ZERO
var _home := Vector3.INF
var _calm := 0.0

func setup(h: Node, c: Vector2) -> void:
	host = h
	arsenal = Arsenal.new()
	add_child(arsenal)
	arena = Arena.new()
	add_child(arena)
	alert = Alert.new()
	add_child(alert)
	board = Board.new()
	add_child(board)
	board.setup(h, c)
	tactics = Tactics.new()
	tactics.combat = self
	add_child(tactics)
	cine = Cine.new()
	add_child(cine)
	_centre = c
	moves = BossMoves.new()
	moves.combat = self
	add_child(moves)
	add_child(Comms.new())
	Comms.say("captain", "M9 على الخط. أراك عبر مستشعراتك. تحرك بهدوء.")
	_metal = _mat(Color(0.34, 0.27, 0.2), 0.8, 0.45)
	_dark = _mat(Color(0.07, 0.07, 0.08), 0.6, 0.5)
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Hud.new()
	_hud.font = load("res://font.ttf")
	layer.add_child(_hud)
	var kit := Towns.kit()
	for b: Dictionary in BASES:
		var at: Vector2 = Places._flat(c + b["at"], 6)
		var batch := {}
		for i in range(-2, 3):
			Towns.put(batch, "Wall", at + Vector2(i * 10.0, -24), 0.0)
			Towns.put(batch, "Wall", at + Vector2(-24, i * 10.0), PI * 0.5)
			Towns.put(batch, "Wall", at + Vector2(24, i * 10.0), PI * 0.5)
			if i != 0:
				Towns.put(batch, "Wall", at + Vector2(i * 10.0, 24), 0.0)
		Towns.put(batch, "Gate", at + Vector2(0, 24), 0.0)
		for x: float in [-24.0, 24.0]:
			for z: float in [-24.0, 24.0]:
				Towns.put(batch, "Tower", at + Vector2(x, z), 0.0)
		for i in 10:
			Towns.put(batch, "Crate" if i % 2 else "Barrel", at + Vector2(-19 + i * 1.7, -19), float(i))
		Towns.flush(self, kit, batch)
		for i in int(b["walkers"]):
			_unit("walker", at + Vector2.from_angle(i * TAU / b["walkers"]) * 13.0, 60.0, b)
		for i in int(b["drones"]):
			_unit("drone", at + Vector2.from_angle(i * TAU / b["drones"] + 0.4) * 19.0, 35.0, b)
		_unit("boss", at + Vector2(0, -12), float(b["hp"]), b)
	for g: Dictionary in GUARDS:
		_unit("boss", Places._flat(c + g["at"], 6), float(g["hp"]), g)

static func _mat(col: Color, metal: float, rough: float, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _box(to: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	mi.visibility_range_end = 220.0
	to.add_child(mi)
	return mi

# جنزير وبرج ومدفع (ماشٍ) / قرص بمراوح (طائر) / قلعة متحركة (زعيم)
func _unit(kind: String, at: Vector2, health: float, base: Dictionary) -> void:
	var n := Node3D.new()
	var red := _mat(Color(1.0, 0.25, 0.08), 0.0, 0.5, 2.5)
	var rig: BossRig = null
	if kind == "boss":
		rig = BossRig.make(base["model"])
		n.add_child(rig)
	elif kind == "drone":
		_box(n, Vector3(0.9, 0.3, 0.9), Vector3.ZERO, _metal)
		_box(n, Vector3(0.5, 0.12, 0.5), Vector3(0, -0.2, 0), red)
		for x: float in [-0.75, 0.75]:
			for z: float in [-0.75, 0.75]:
				_box(n, Vector3(0.65, 0.04, 0.12), Vector3(x, 0.15, z), _dark)
				_box(n, Vector3(0.12, 0.04, 0.65), Vector3(x, 0.15, z), _dark)
	else:
		for x: float in [-0.85, 0.85]:
			_box(n, Vector3(0.5, 0.6, 2.2), Vector3(x, 0.3, 0), _dark)
		_box(n, Vector3(1.4, 0.55, 1.8), Vector3(0, 0.75, 0), _metal)
		_box(n, Vector3(0.9, 0.5, 0.9), Vector3(0, 1.3, 0), _metal)
		_box(n, Vector3(0.24, 0.24, 1.5), Vector3(0, 1.3, 1.0), _dark)
		_box(n, Vector3(0.7, 0.08, 0.05), Vector3(0, 0.82, 0.93), red)
		for x: float in [-0.6, 0.6]:
			_box(n, Vector3(0.12, 0.8, 0.12), Vector3(x, 1.6, -0.6), _dark)
	var y := BiomeWorld.h_at(at.x, at.y) + (4.0 if kind == "drone" else 0.0)
	n.position = Vector3(at.x, y, at.y)
	add_child(n)
	units.append({"n": n, "kind": kind, "hp": health, "max": health, "home": n.position, "base": base, "cool": randf() * 2.0})
	if rig != null:
		units[-1].merge({"rig": rig, "model": base["model"], "guard": GUARDS.has(base)})

func nearest(from: Vector3, reach: float) -> Dictionary:
	var best := {}
	for u in units:
		var d := from.distance_to((u["n"] as Node3D).position)
		if d < reach:
			reach = d
			best = u
	return best

func _bolt(from: Vector3, dir: Vector3, mine: bool, dmg: float) -> void:
	var mi := _box(self, Vector3(0.18, 0.18, 0.9), from, _mat(Color(0.3, 0.8, 1.0) if mine else Color(1.0, 0.3, 0.1), 0.0, 0.4, 4.0))
	mi.look_at_from_position(from, from + dir, Vector3.UP)
	shots.append({"n": mi, "v": dir.normalized() * (55.0 if mine else 24.0), "life": 2.0, "mine": mine, "dmg": dmg})

func fire(from: Vector3, fwd: Vector3) -> void:
	var id := arsenal.ranged
	var w: Dictionary = Arsenal.ALL[id]
	if _cool > 0.0 or not arsenal.ready_for(id):
		if _cool <= 0.0 and Progress.inst != null: # «نفاد الذخيرة» عندنا: امتلاء الحرارة
			Notify.ammo("السلاح محموم — انتظر التبريد")
		return
	arsenal.spend(id)
	_cool = w["cool"]
	Sfx.play("shot", -9.0)
	var muzzle := from + Vector3.UP * 0.5 + fwd * 0.8
	var u := nearest(from + fwd * 18.0, 22.0)
	var dir := fwd
	if not u.is_empty():
		dir = (u["n"] as Node3D).position + Vector3.UP * (2.5 if u["kind"] == "boss" else 0.6) - muzzle
	for k in int(w["shots"]):
		_bolt(muzzle, dir.rotated(Vector3.UP, (k - (int(w["shots"]) - 1) * 0.5) * 0.09), true, w["dmg"])
	React.hit(self, muzzle, w["col"])
	host.shake = maxf(host.shake, 0.12)

func cooling_down() -> bool:
	return _cool > 0.0

## يعيد رقم الضربة في السلسلة، أو -1 إن لم تُنفَّذ
func slash(from: Vector3, fwd: Vector3) -> int:
	var id := arsenal.melee
	var w: Dictionary = Arsenal.ALL[id]
	if _cool > 0.0 or not arsenal.ready_for(id):
		if _cool <= 0.0 and Progress.inst != null: # «نفاد الذخيرة» عندنا: امتلاء الحرارة
			Notify.ammo("السلاح محموم — انتظر التبريد")
		return -1
	arsenal.spend(id)
	_cool = w["cool"]
	Sfx.play("swing", -8.0, 0.85 if arsenal.combo == 2 else 1.0)
	var heavy: bool = w["kind"] == "ring" or arsenal.combo == 2
	if w["kind"] == "ring":
		React.ring(self, Vector3(from.x, BiomeWorld.h_at(from.x, from.z), from.z), w["reach"], Color(1.0, 0.6, 0.25, 0.95), 0.35)
		host.shake = maxf(host.shake, 0.5)
	elif arsenal.combo == 2:
		React.ring(self, from + fwd * 2.5 + Vector3.DOWN, 3.0, Color(0.85, 0.7, 0.45, 0.8), 0.3)
	var f2 := Vector2(fwd.x, fwd.z).normalized()
	var landed := false
	for u in units.duplicate():
		var d: Vector3 = (u["n"] as Node3D).position - from
		var reach: float = float(w["reach"]) + (2.8 if u["kind"] == "boss" else 0.0)
		if Vector2(d.x, d.z).length() < reach and absf(d.y) < 5.0 and Vector2(d.x, d.z).normalized().dot(f2) > float(w["dot"]) and _clear(from + Vector3.UP, (u["n"] as Node3D).position + Vector3.UP):
			React.hit(self, (u["n"] as Node3D).position + Vector3.UP * (2.0 if u["kind"] == "boss" else 0.8) - fwd * 0.6, w["col"], heavy)
			if tactics.silent(u):
				finish(u, true)
			else:
				_recoil(u, from, heavy)
				_damage(u, float(w["dmg"]) * (1.5 if arsenal.combo == 2 else 1.0))
			landed = true
	if landed:
		_impact_sound(heavy)
		_hit_stop(0.075 if heavy else 0.04)
	host.shake = maxf(host.shake, (0.5 if heavy else 0.3) if landed else 0.08)
	return arsenal.combo

# ردّ فعل المصاب: الآلة الصغيرة تُدفع، والزعيم يترنح جذعه
func _recoil(u: Dictionary, from: Vector3, heavy: bool) -> void:
	var n := u["n"] as Node3D
	_flash(n)
	if u["kind"] == "boss":
		if u.get("rig") != null:
			(u["rig"] as BossRig).flinch(1.0 if heavy else 0.5)
		return
	var away := n.position - from
	away.y = 0.0
	var push := _slide(n.position, away.normalized() * (1.8 if heavy else 0.8), 0.7)
	n.create_tween().tween_property(n, "position", n.position + push, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	u["cool"] = maxf(float(u["cool"]), 0.8) # ترنّح يقطع هجومه

## تجميد قصير (55ms) على الضربات الثقيلة دون تكدّس
func _hit_stop(dur := 0.055) -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.08
	get_tree().create_timer(dur, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

# وميض أبيض على المصاب
var _white: StandardMaterial3D
func _flash(n: Node3D) -> void:
	if _white == null:
		_white = _mat(Color(1.0, 0.92, 0.75), 0.0, 1.0, 1.5)
		_white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_white.albedo_color.a = 0.55
	var parts := n.find_children("*", "MeshInstance3D", true, false)
	for p in parts:
		(p as MeshInstance3D).material_overlay = _white
	get_tree().create_timer(0.09, true, false, true).timeout.connect(func():
		for p in parts:
			if is_instance_valid(p):
				(p as MeshInstance3D).material_overlay = null)

# ارتطام معدني مولَّد بالكود: خبطة منخفضة + رنين + خدش
var _snd: AudioStreamPlayer
var _clang: AudioStreamWAV
func _impact_sound(heavy: bool) -> void:
	if Sfx.play("hit_heavy" if heavy else "clash", -4.0 if heavy else -8.0):
		return
	if _snd == null:
		var rng := RandomNumberGenerator.new()
		var data := PackedByteArray()
		data.resize(13000)
		for i in 6500:
			var t := i / 22050.0
			var v := sin(TAU * (110.0 - 120.0 * t) * t) * 0.8 * exp(-t * 18.0) + (sin(TAU * 830.0 * t) + sin(TAU * 1270.0 * t)) * 0.2 * exp(-t * 14.0) + rng.randf_range(-0.6, 0.6) * exp(-t * 90.0)
			data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 24000.0))
		_clang = AudioStreamWAV.new()
		_clang.format = AudioStreamWAV.FORMAT_16_BITS
		_clang.mix_rate = 22050
		_clang.data = data
		_snd = AudioStreamPlayer.new()
		_snd.stream = _clang
		_snd.max_polyphony = 3
		add_child(_snd)
	_snd.pitch_scale = randf_range(0.7, 0.8) if heavy else randf_range(0.95, 1.2)
	_snd.volume_db = -5.0 if heavy else -10.0
	_snd.play()

## هل الخط خالٍ من الجدران؟
func _clear(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()

## حركة آلة لا تخترق الجدران: تنزلق على السطح
func _slide(from: Vector3, move: Vector3, radius: float) -> Vector3:
	if move.length_squared() < 0.000001:
		return move
	var a := from + Vector3.UP * 1.0
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + move + move.normalized() * radius, 1))
	if h.is_empty():
		return move
	var nrm: Vector3 = h["normal"]
	if absf(nrm.y) > 0.7: # أرض مائلة لا جدار
		return move
	var out := move.slide(Vector3(nrm.x, 0.0, nrm.z).normalized())
	return out if _clear(a, a + out + out.normalized() * radius) else Vector3.ZERO

## الأجسام صلبة: لا يعبر اللاعب آلة ولا تتراكب الآلات
func _solid_units() -> void:
	var pl: CharacterBody3D = host.pl
	for i in units.size():
		var u: Dictionary = units[i]
		if u["kind"] == "drone":
			continue
		var n := u["n"] as Node3D
		var boss: bool = u["kind"] == "boss"
		var r := 2.6 if boss else 1.1
		var d := pl.global_position - n.position
		var flat := Vector3(d.x, 0.0, d.z)
		if flat.length() < r and absf(d.y) < (4.0 if boss else 1.8) and flat.length() > 0.01:
			var out := flat.normalized()
			pl.move_and_collide(out * (r - flat.length()))
			var into := pl.velocity.dot(out)
			if into < 0.0:
				pl.velocity -= out * into
		for j in range(i + 1, units.size()):
			var o: Dictionary = units[j]
			if o["kind"] == "drone":
				continue
			var m := o["n"] as Node3D
			var gap := Vector3(m.position.x - n.position.x, 0.0, m.position.z - n.position.z)
			var need := r + (2.6 if o["kind"] == "boss" else 1.1)
			if gap.length() < need and gap.length() > 0.01:
				var half := gap.normalized() * (need - gap.length()) * 0.5
				m.position += _slide(m.position, half, 0.5)
				n.position += _slide(n.position, -half, 0.5)

## تعطيل فوري لا يكشفك
func finish(u: Dictionary, quiet: bool) -> void:
	u["hp"] = 0.0
	_destroy(u, quiet)

func _perk(id: String) -> int:
	return Progress.inst.perk(id) if Progress.inst != null else 0

func _damage(u: Dictionary, dmg: float) -> void:
	dmg *= 1.0 + 0.07 * _perk("power")
	var b := BASES.find(u["base"])
	dmg *= float(u.get("weak", 1.0))
	if u.get("model", "") == "sweeper": # الدرع الأمامي: التفّ على الجنب
		var front := (u["n"] as Node3D).basis.z
		if front.dot((host.pl.global_position - (u["n"] as Node3D).position).normalized()) > 0.5:
			dmg *= 0.45
	u["hp"] -= dmg * (1.5 if u["kind"] == "boss" and board.known(b) else 1.0)
	alert.expose()
	if u["hp"] <= 0.0:
		_destroy(u, false)

func _destroy(u: Dictionary, quiet: bool) -> void:
	if not units.has(u):
		return
	units.erase(u)
	tactics.downed(u, quiet)
	if quiet:
		Comms.think("silent")
	if Progress.inst != null:
		Progress.inst.event(u["kind"])
		if u["kind"] == "walker" and Progress.inst.kills % 4 == 0:
			Progress.inst.earn("HEX_VALVE")
		elif u["kind"] == "drone" and Progress.inst.kills % 5 == 0:
			Progress.inst.earn("SHADOW_THREAD")
	var n := u["n"] as Node3D
	React.hit(self, n.position + Vector3.UP, Color(1.0, 0.55, 0.15), true)
	Sfx.play("boom", -3.0 if u["kind"] == "boss" else -8.0, 0.8 if u["kind"] == "boss" else 1.1, n.position)
	_break_apart(n.position + Vector3.UP, 16 if u["kind"] == "boss" else 6, n.scale.x)
	n.queue_free()
	if u["kind"] == "boss":
		arena.end()
		moves.clear()
		if Progress.inst != null:
			Progress.inst.earn("HEX_VALVE" if u.get("guard", false) else "SCH_SEAL")
		Comms.say("salem", "انتهى أمرها. قطعها وصلتني، مر على الورشة.", "down", 5.0)
		if u.get("model", "") == "hex" and Progress.inst != null:
			for c in Progress.inst.get_parent().get_children():
				if c is Stealth and c.war != null:
					c.war.victory()
		var got := arsenal.unlock(BASES.find(u["base"]))
		if got != "" and Progress.inst != null:
			Notify.weapon(got)
		host._say("سقط " + str(u["base"]["boss"]) + ("" if got == "" else " — غنمت: " + got))

# حطام بفيزياء حقيقية (Jolt) يتدحرج ثم يختفي
func _break_apart(at: Vector3, count: int, s: float) -> void:
	for i in count:
		var r := RigidBody3D.new()
		r.collision_layer = 16
		r.collision_mask = 1
		var size := Vector3(randf_range(0.2, 0.6), randf_range(0.1, 0.4), randf_range(0.2, 0.6)) * s
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		r.add_child(cs)
		_box(r, size, Vector3.ZERO, _metal if i % 3 else _dark)
		r.position = at + Vector3(randf() - 0.5, randf(), randf() - 0.5) * s
		add_child(r)
		r.apply_impulse(Vector3(randf() - 0.5, randf(), randf() - 0.5) * 9.0 * r.mass)
		r.angular_velocity = Vector3(randf(), randf(), randf()) * 8.0
		get_tree().create_timer(5.0).timeout.connect(r.queue_free)

func tick(dt: float, me: Vector3) -> void:
	if _home == Vector3.INF:
		_home = me
	_cool -= dt
	_calm += dt
	if _calm > 6.0:
		hp = minf(100.0, hp + 6.0 * (1.0 + 0.2 * _perk("mend")) * dt)
	var target := ""
	cine.health(hp)
	Notify.tense = move_toward(Notify.tense, clampf(alert.level / 2.0, 0.0, 1.0), dt * 2.0)
	if not _hex_done and not units.any(func(u): return u["kind"] == "boss" and not u.get("guard", false)):
		_summon()
	board.tick(dt, me)
	var here := Progress.region_of(Vector2(me.x, me.z) - (Progress.inst.centre if Progress.inst != null else Vector2.ZERO))
	var band: Dictionary = Factions.LIST[here]
	alert.gain = pow(0.92, _perk("shadow")) * float(band["gain"])
	alert.extra = band["reach"]
	if Progress.inst != null and Progress.inst.flags.get("chapter", "") == "grand_statement_broadcast":
		alert.gain *= 0.85 # البيان الجامع أضعف أثر الشائعات
	arsenal.cooling = 1.0 + 0.1 * _perk("cool")
	tactics.scan_cool -= dt
	var ray := PhysicsRayQueryParameters3D.create(me + Vector3.UP * 1.5, me + Vector3.UP * 12.0, 1)
	alert.cover = not host.pl.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	if alert.tick(dt, me, Vector2(host.pl.velocity.x, host.pl.velocity.z).length(), units, host.yaw):
		_reinforce(me)
	for u in units:
		var n := u["n"] as Node3D
		var to := me - n.position
		var dist := to.length()
		var boss: bool = u["kind"] == "boss"
		if u.has("core") and not (n as Hexcore).ready_to_fight:
			continue
		if boss and arena.active.is_empty() and Vector2(to.x, to.z).length() < 18.0 and (alert.found or u.has("core") or n.basis.z.dot(to.normalized()) > 0.2 or u["hp"] < u["max"]):
			arena.begin(u)
			Comms.sub("النقيب", ["كثرة حرسه لا تحميه.", "الغادر يفضحه أول اختبار.", "لا يختفي أحد بلا أثر؛ نبدأ من آخر ظل."][randi() % 3])
			Comms.say("tariq", "%s أمامك، حرارتها ترتفع. راقب الإنذار الأرضي." % u["base"]["boss"])
			host._say("ساحة " + str(u["base"]["boss"]))
		var engaged: bool = alert.found or (boss and not arena.active.is_empty())
		# يبحث عند آخر موضع رُصدت فيه
		if not engaged and alert.sus > 0.35 and alert.blind_t <= 0.0 and not u.has("core") and dist < 35.0:
			var go := alert.last - n.position
			go.y = 0.0
			if go.length() > 2.0 and n.position.distance_to(u["home"]) < 40.0:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(go.x, go.z), dt * 3.0)
				n.position += _slide(n.position, go.normalized() * dt * 2.0, 0.8)
				n.position.y = BiomeWorld.h_at(n.position.x, n.position.z) + (4.0 if u["kind"] == "drone" else 0.0)
			else:
				n.rotation.y += dt * 1.2
		if not engaged or alert.blind_t > 0.0 or dist > (50.0 if boss else 35.0):
			continue
		n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), dt * (1.5 if boss else 4.0))
		var keep := 12.0 if boss else (9.0 if u["kind"] == "drone" else 7.0)
		var flat := Vector3(to.x, 0, to.z)
		if not u.has("core") and flat.length() > keep and n.position.distance_to(u["home"]) < 40.0:
			n.position += _slide(n.position, flat.normalized() * dt * (2.0 if boss else 3.5), 2.0 if boss else 0.8)
			n.position.y = BiomeWorld.h_at(n.position.x, n.position.z) + (4.0 if u["kind"] == "drone" else 0.0)
		u["cool"] -= dt
		if u["cool"] <= 0.0 and boss:
			u["cool"] = moves.attack(u, me)
		elif u["cool"] <= 0.0:
			u["cool"] = 2.2
			var from := n.position + Vector3.UP * 1.3
			_bolt(from, me + Vector3.UP * 0.5 - from, false, 5.0)
	for s in shots.duplicate():
		var m := s["n"] as Node3D
		var was := m.position
		m.position += s["v"] * dt
		s["life"] -= dt
		var hit: bool = s["life"] <= 0.0 or m.position.y < BiomeWorld.h_at(m.position.x, m.position.z)
		if not hit and not _clear(was, m.position):
			hit = true
			React.hit(self, was, Color(1.0, 0.7, 0.35))
		if not hit and s["mine"]:
			for u in units:
				var centre: Vector3 = (u["n"] as Node3D).position + Vector3.UP * (2.5 if u["kind"] == "boss" else 0.6)
				if m.position.distance_to(centre) < (3.2 if u["kind"] == "boss" else 1.3):
					_damage(u, s["dmg"])
					hit = true
					break
		elif not hit and m.position.distance_to(me + Vector3.UP * 0.4) < 1.1:
			_hurt(s["dmg"], me, m.position)
			hit = true
		if hit:
			shots.erase(s)
			m.queue_free()
	_solid_units()
	arena.tick(dt, me)
	if alert.level >= 3:
		if _was_level < 3:
			Comms.cut() # يُقطع الكلام فور الإغلاق
			Comms.think("lock")
	elif alert.level > _was_level:
		Comms.think("lkp")
	_was_level = alert.level
	# قرب المفاعل أثناء القتال تنقطع الإشارة
	if not arena.active.is_empty() and arena.active.get("model", "") == "hex":
		Comms.say("auto", "[إشارة متقطعة — اعتمد على شاشات الحرارة]", "jam", 40.0)
	else:
		if hp < 35.0:
			Comms.say("salem", "دروعك على وشك الانهيار. ابتعد ودعها تترمم.", "low")
		if alert.level >= 2:
			Comms.say("mansour", "الحصار يضيق. اقطع خط الرؤية أو حوّل إلى الدفع الرباعي.", "alarm", 45.0)
		if here != _region:
			if _region >= 0:
				Comms.say("karim", "دخلت قطاع %s. ممر %s." % [Progress.REGIONS[here]["name"], Factions.LIST[here]["name"]], "r%d" % here, 90.0)
			_region = here
	moves.tick(dt, me)
	var slam := arena.slam_damage(me)
	if slam > 0.0:
		_hurt(slam, me, me + Vector3.DOWN)
	arsenal.follow(dt, me, host._face())
	if hp <= 0.0:
		arena.end()
		moves.clear()
		for u in units:
			if u["kind"] == "boss":
				u["hp"] = u["max"]
		hp = 100.0
		host.pl.global_position = _home + Vector3.UP
		host.pl.velocity = Vector3.ZERO
		host._say("تعطّلت الآلة — عدت إلى نقطة البداية")
	_hud.hp = hp
	_hud.heat = arsenal.heat
	_hud.focus = tactics.focus
	_hud.weapon = Arsenal.ALL[arsenal.melee]["name"]
	_hud.target = target
	_hud.contract = tactics.line().get_slice("  |  ", 0)
	_hud.tick(dt)

## الصدّ: في اللحظة الأولى يردّ الضربة كاملة، وبعدها يخففها
func _hurt(dmg: float, me: Vector3, from: Vector3) -> void:
	if host.iframe > 0.0: # مراوغة موفقة
		return
	if arsenal.guard_t > 0.0:
		var parry := arsenal.guard_age < 0.28
		React.hit(self, me + (from - me).normalized() + Vector3.UP * 0.5, Color(0.3, 0.95, 1.0), parry)
		Sfx.play("parry" if parry else "clash", -6.0)
		if parry:
			React.ring(self, me + Vector3.UP * 0.4, 2.5, Color(0.3, 0.95, 1.0, 0.9), 0.25)
			arsenal.heat = maxf(0.0, arsenal.heat - 15.0)
			return
		dmg *= 0.25
	(host.mech as MechRig).flinch()
	Sfx.play("hurt", -7.0)
	hp -= dmg
	alert.expose()
	tactics.hurt()
	_calm = 0.0
	host.shake = maxf(host.shake, 0.25)

## الدرجة 2 ترسل طائرات مراقبة، والدرجة 3 آليات ثقيلة
func _reinforce(me: Vector3) -> void:
	host._say("اكتُشفت — درجة الخطر %d" % alert.level)
	if alert.level < 2 or units.size() > 40:
		return
	var from := Vector2(me.x, me.z) + Vector2.from_angle(randf() * TAU) * 24.0
	for i in (2 if alert.level == 2 else 3):
		var kind := "drone" if alert.level == 2 else "walker"
		_unit(kind, from + Vector2(i * 4.0, 0), 35.0 if alert.level == 2 else 110.0, BASES[0])

## يظهر بعد سقوط القادة الثلاثة
func _summon() -> void:
	_hex_done = true
	var at := _centre + (LAST["at"] as Vector2)
	var core := Hexcore.new()
	core.position = Vector3(at.x, BiomeWorld.h_at(at.x, at.y), at.y)
	add_child(core)
	units.append({"n": core, "kind": "boss", "core": true, "hp": float(LAST["hp"]), "max": float(LAST["hp"]), "home": core.position, "base": LAST, "cool": 4.0, "model": "hex"})
	units[-1]["rig"] = core.rig
	host._say("استيقظ مُجَمِّع الطاقة السداسي في الشمال")
