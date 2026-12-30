class_name Quests
extends Node3D
## المهام الجانبية: مطاردة الافتتاح، الجواسيس، القوافل، المخابئ، التزوير، الرهائن، غوص الأختام، والمركبة المائية.

const PARTS := {"VALVE_HEX_PRESSURE": "صمام الضغط السداسي", "PLATE_REINFORCED_HULL": "ألواح البدن المقوّى",
	"PROP_SILENT_BRASS": "مروحة الصمت النحاسية", "CELL_SILENT_BATTERY": "بطارية الصمت", "LENS_TURBID_OPTIC": "عدسة العكارة",
	"SEAL_DOCK_OVERRIDE": "ختم الإرساء المشفّر"}
# المهمة: منطقة البداية وزاوية الموضع
const SITES := {"chase": [0, 0.4], "spy": [5, 2.2], "convoy": [3, 4.0], "vault": [4, 1.0], "drop": [2, 3.1], "hostage": [1, 5.2]}
const NAMES := {"chase": "صندوق الأرشيف المخطوف", "spy": "تعقّب الجاسوس", "convoy": "قافلة الفاسدين",
	"vault": "خزانة الأختام", "drop": "إسقاط الدليل", "hostage": "عنبر الرهائن"}

var stealth: Stealth
var posts := {} # مهمة -> عقدة البداية
var _runner: BossRig
var _run_id := ""
var _run_t := 0.0
var _followers: Array[Node3D] = []
var _escort_to := Vector3.ZERO
var _cool := {} # مهمة -> ثوانٍ حتى تتكرر
var _hit := ""
var _sea := Vector3.INF
var _air := 0.0
var _valves: Array[Node3D] = []
var _order := 0
var _boat: Node3D
var riding := false
var _cell := 0.0

func setup(s: Stealth) -> void:
	stealth = s
	process_physics_priority = 10
	for id: String in SITES:
		var home: Vector2 = s.centre + Progress.REGIONS[SITES[id][0]]["at"]
		posts[id] = _marker(s.free_spot(home + Vector2.from_angle(SITES[id][1]) * 48.0, Vector3(2, 3, 2)), Color(0.45, 0.75, 1.0))
	_sea = _deep(s.centre)
	if _sea != Vector3.INF:
		posts["sea"] = _marker(Vector3(_sea.x, BiomeWorld.WL, _sea.z), Color(0.2, 1.0, 0.8))
		for i in 3:
			var p := _sea + Vector3(cos(i * TAU / 3.0), 0, sin(i * TAU / 3.0)) * 7.0
			var v := _marker(Vector3(p.x, BiomeWorld.h_at(p.x, p.z), p.z), Color(1.0, 0.7, 0.2))
			v.visible = false
			_valves.append(v)

# أعمق ماء قريب من مركز العالم
func _deep(c: Vector2) -> Vector3:
	var best := Vector3.INF
	var depth := BiomeWorld.WL - 2.0
	for ix in range(-40, 41):
		for iz in range(-40, 41):
			var p := c + Vector2(ix, iz) * 18.0
			var h := BiomeWorld.h_at(p.x, p.y)
			if h < depth:
				depth = h
				best = Vector3(p.x, h, p.y)
	return best

func _marker(at: Vector3, col: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	var glow := Combat._mat(col, 0.0, 0.4, 2.0)
	stealth.mm(n, stealth.cyl(0.04, 0.04, 2.4, 6), Vector3(0, 1.2, 0), Combat._mat(Color(0.3, 0.24, 0.14), 0.8, 0.4))
	stealth.mm(n, stealth.cyl(0.0, 0.28, 0.5, 4), Vector3(0, 2.75, 0), glow)
	var t := TorusMesh.new()
	t.inner_radius = 0.8
	t.outer_radius = 0.9
	stealth.mm(n, t, Vector3(0, 0.08, 0), glow)
	return n

func parts() -> Array:
	return stealth.progress.flags.get("parts", [])

func give(part: String) -> void:
	var p := stealth.progress
	if parts().has(part):
		return
	p.flags["parts"] = parts() + [part]
	p.save()
	p.toast("قطعة مركبة", PARTS[part])

## 0 قارب، 1 غواصة خفيفة، 2 ناقلة إسناد
func tier() -> int:
	var have := parts()
	if not (have.has("VALVE_HEX_PRESSURE") and have.has("PLATE_REINFORCED_HULL")):
		return 0
	return 2 if have.size() == PARTS.size() else 1

func _done(id: String) -> void:
	_cool[id] = 300.0
	(posts[id] as Node3D).visible = false
	stealth.progress.flags["q_" + id] = int(stealth.progress.flags.get("q_" + id, 0)) + 1
	stealth.progress.save()
	stealth.progress.add(150, 60)

func near(me: Vector3) -> String:
	_hit = ""
	if _runner != null:
		if me.distance_to(_runner.position) < 3.0:
			_hit = "catch"
			return "أمسك به"
		return ""
	for i in _valves.size():
		if _valves[i].visible and me.distance_to(_valves[i].position) < 3.0:
			_hit = "valve%d" % i
			return "أدر الصمام %d" % (i + 1)
	for id: String in posts:
		var n := posts[id] as Node3D
		var d := Vector2(me.x - n.position.x, me.z - n.position.z).length()
		if n.visible and d < (6.0 if id == "sea" else 3.2):
			_hit = id
			return "غُص إلى قاع المحيط" if id == "sea" else NAMES[id]
	# استدعاء المركبة عند أي ماء
	if riding:
		_hit = "leave"
		return "غادر المركبة"
	var p: Vector3 = me + stealth.main._face() * 4.0
	if BiomeWorld.h_at(p.x, p.z) < BiomeWorld.WL - 0.8 and me.y < BiomeWorld.WL + 3.0:
		_hit = "summon"
		return "استدعِ " + ["القارب", "الغواصة", "ناقلة الإسناد"][tier()]
	return ""

func _run(id: String, from: Vector3) -> void:
	_run_id = id
	_run_t = 35.0
	_runner = BossRig.make("lantern", 0.6)
	add_child(_runner)
	var away: Vector3 = from - stealth.main.pl.global_position
	away.y = 0.0
	_runner.position = from + away.normalized() * 6.0
	Comms.say("captain", "إنه يهرب. لا تدعه يبلغ نقطة الإخلاء.", "run", 5.0)

func _ask(text: String, opts: Array, seconds := 0.0) -> void:
	stealth.dialog(text, opts, seconds)

func use() -> void:
	var p := stealth.progress
	var alert: Alert = stealth.main.combat.alert
	var me: Vector3 = stealth.main.pl.global_position
	if alert.level >= 4:
		p.toast("إغلاق صناعي", "لا مهام حتى يهدأ القطاع")
		return
	if _hit == "catch":
		_caught()
	elif _hit.begins_with("valve"):
		_valve(int(_hit.right(1)))
	elif _hit == "summon":
		_summon(me)
	elif _hit == "leave":
		riding = false
		_boat.visible = false
	elif _hit == "chase":
		_ask("آلة نقل تخطف صندوق الأرشيف وتندفع نحو الميناء!", [["طاردها", func(): _run("chase", (posts["chase"] as Node3D).position)], ["لاحقًا", Callable()]])
	elif _hit == "spy":
		_ask("أثر حبر طازج يقود إلى جاسوس على نقطة الالتقاء.", [["تعقّبه", func(): _run("spy", (posts["spy"] as Node3D).position)], ["لاحقًا", Callable()]])
	elif _hit == "convoy":
		var o: Array = [["تخريب صامت للصمامات", func():
			give("PROP_SILENT_BRASS")
			p.earn("PROOF_DOC")
			_done("convoy")],
			["كمين عند الجسر", func():
			alert.expose()
			alert.level = maxi(alert.level, 3)
			give("PLATE_REINFORCED_HULL")
			p.earn("HEX_VALVE")
			_done("convoy")]]
		if p.flags.has("spy_seal"):
			o.append(["حوّل وجهتها بختم الجاسوس", func():
				give("PROP_SILENT_BRASS")
				give("PLATE_REINFORCED_HULL")
				p.trust_add(1, 15)
				_done("convoy")])
		_ask("قافلة الكتيبة الفاسدة: كيف توقفها؟", o)
	elif _hit == "vault":
		_clue_step(0)
	elif _hit == "drop":
		if p.clues < 3 or not p.flags.has("spy_seal"):
			_ask("إسقاط الدليل يحتاج ثلاث قرائن وشهادة أسير من مهمة الجواسيس.", [["أعود بها", Callable()]])
			return
		_ask("المشرف الفاسد: هذا التقرير ملفّق؛ لن يصدّقه أحد.", [["السجل أمام السوق؛ الختم لا يكذب. (1 وثيقة)", func():
			if p.pay({"PROOF_DOC": 1}):
				Comms.think("silent")
				give("SEAL_DOCK_OVERRIDE")
				alert.level = maxi(0, alert.level - 2)
				_done("drop")
			else:
				p.toast("لا وثيقة", "اجمع الأدلة أولًا")], ["أمضي", Callable()]])
	elif _hit == "hostage":
		_ask("عمال إمداد محتجزون في العنبر السفلي. افتح المزلاج دون ضجيج ثم رافقهم.", [["افتح ورافق", func():
			for i in 3:
				var f := BossRig.make("lantern", 0.45)
				add_child(f)
				f.position = (posts["hostage"] as Node3D).position + Vector3(i - 1, 0, 1.5)
				_followers.append(f)
			var h: Vector2 = stealth.centre + Progress.REGIONS[SITES["hostage"][0]]["at"]
			_escort_to = stealth.free_spot(h + Vector2(-40, 30), Vector3(3, 3, 3))
			posts["exit"] = _marker(_escort_to, Color(0.4, 1.0, 0.4))
			(posts["hostage"] as Node3D).visible = false
			Comms.say("salem", "وصّلهم إلى العمود الأخضر. اضطرابك يعرّضهم للخطر.")], ["لاحقًا", Callable()]])
	elif _hit == "sea":
		_dive()

func _caught() -> void:
	var p := stealth.progress
	var id := _run_id
	_runner.queue_free()
	_runner = null
	if id == "chase":
		_done(id)
		p.earn("PROOF_DOC")
		Comms.say("captain", "الصندوق معك. افتحه لاحقًا في مكان آمن.")
		return
	# الاستجواب ثم الحبس
	var opts: Array = [["ختمك قديم، والحبر لم يجفّ؛ من فتح البوابة؟ (1 وثيقة)", func():
		if p.pay({"PROOF_DOC": 1}):
			_detain(true)
		else:
			_detain(false)],
		["لديك دقيقة قبل أن يقرأ السوق هذا السجل.", func(): _detain(p.trust_of(SITES["spy"][0]) >= 10)],
		["تكلّم الآن.", func(): _detain(false)]]
	_ask("الجاسوس مقيّد. كيف تستجوبه؟", opts, 20.0)

func _detain(truth: bool) -> void:
	var p := stealth.progress
	var told := "الشفرة: ختم الأيك، والحراسة تتبدّل عند التفريغ." if truth else "«البوابة الشرقية خالية»… (معلومة مضللة: لم يكن معك دليل)"
	if truth:
		p.flags["spy_seal"] = true
		give("CELL_SILENT_BATTERY")
		p.earn("SHADOW_THREAD")
	_ask(told, [["أودعه زنزانة القطاع", func():
		Comms.sub("قائد السرية", "أُغلق القيد؛ الشفرة بيدنا." if truth else "أُغلق القيد، وسنراجع قوله.")
		p.trust_add(SITES["spy"][0], 6)
		_done("spy")]])

const RIDDLE := [["تاريخ الختم على الخزانة؟", ["قبل الترميم", "بعد الترميم", "يوم السوق"], 1],
	["اتجاه الممر المحفور؟", ["شمالًا", "نحو القناة", "إلى السطح"], 1],
	["شهادة الأسير عن المفتاح؟", ["مع الحارس", "تحت العتبة", "في البرج"], 1]]

func _clue_step(i: int) -> void:
	if i >= RIDDLE.size():
		give("LENS_TURBID_OPTIC")
		stealth.progress.earn("SCH_SEAL")
		_done("vault")
		return
	var opts: Array = []
	for k in 3:
		opts.append([RIDDLE[i][1][k], func():
			if k == RIDDLE[i][2]:
				_clue_step(i + 1)
			else: # الفشل يرفع ضجيج المنطقة
				stealth.main.combat.alert.expose()
				stealth.progress.toast("فخ ميكانيكي", "راجع القرائن")])
	_ask(RIDDLE[i][0], opts)

func _dive() -> void:
	_air = 60.0 + 30.0 * tier()
	_order = 0
	stealth.main.pl.global_position = _sea + Vector3(0, 1.5, 0)
	stealth.main.pl.velocity = Vector3.ZERO
	for v in _valves:
		v.visible = true
	(posts["sea"] as Node3D).visible = false
	riding = false
	Comms.say("captain", "الصمامات بالترتيب: الثاني ثم الأول ثم الثالث. راقب الأكسجين.")

func _valve(i: int) -> void:
	if i != [1, 0, 2][_order]:
		_order = 0
		_air -= 10.0
		stealth.main.combat.alert.expose()
		stealth.progress.toast("عكارة وضجيج", "صمام خاطئ: أعد الترتيب")
		return
	_order += 1
	React.ring(self, _valves[i].position + Vector3.UP, 4.0, Color(0.3, 0.9, 1.0, 0.9), 0.5)
	if _order == 3:
		give("VALVE_HEX_PRESSURE")
		stealth.progress.earn("SCH_SEAL")
		_surface()

func _surface() -> void:
	_air = 0.0
	for v in _valves:
		v.visible = false
	(posts["sea"] as Node3D).visible = not parts().has("VALVE_HEX_PRESSURE")
	_summon(Vector3(_sea.x, BiomeWorld.WL, _sea.z))
	stealth.main.pl.global_position = Vector3(_sea.x, BiomeWorld.WL + 1.0, _sea.z)

func _summon(at: Vector3) -> void:
	var lock: bool = stealth.main.combat.alert.level >= 4 and not parts().has("SEAL_DOCK_OVERRIDE")
	if lock:
		stealth.progress.toast("الميناء محظور", "اكسر خط الرؤية أولًا")
		return
	var p: Vector3 = at + stealth.main._face() * 4.0
	if _boat != null:
		_boat.queue_free()
	_boat = Node3D.new()
	add_child(_boat)
	var hull := Combat._mat(Color(0.36, 0.25, 0.12), 0.7, 0.4)
	var brass := Combat._mat(Color(0.7, 0.52, 0.22), 0.9, 0.3)
	var size := 1.0 + 0.35 * tier()
	var body := CapsuleMesh.new()
	body.radius = 1.1 * size
	body.height = 5.0 * size
	stealth.mm(_boat, body, Vector3(0, -0.5, 0), hull, Vector3(PI / 2, 0, 0))
	for z: float in [-1.4, 1.4]:
		var t := TorusMesh.new()
		t.inner_radius = 1.05 * size
		t.outer_radius = 1.2 * size
		stealth.mm(_boat, t, Vector3(0, -0.5, z * size), brass, Vector3(PI / 2, 0, 0))
	if tier() > 0:
		stealth.mm(_boat, stealth.cyl(0.45, 0.6, 0.9, 12), Vector3(0, 0.6 * size, 0), brass)
		stealth.mm(_boat, stealth.cyl(0.07, 0.07, 1.2, 8), Vector3(0, 1.5 * size, 0), brass)
	_boat.position = Vector3(p.x, BiomeWorld.WL, p.z)
	stealth.main.pl.global_position = _boat.position + Vector3.UP * 0.8
	riding = true
	_cell = 0.0

func _physics_process(dt: float) -> void:
	if not riding or _boat == null:
		return
	var pl: CharacterBody3D = stealth.main.pl
	var me := pl.global_position
	if BiomeWorld.h_at(me.x, me.z) > BiomeWorld.WL - 0.4: # لامسنا اليابسة
		riding = false
		return
	# دفع إضافي فوق حركة اللاعب، وطفو؛ الغواصة تغوص بزر القفز لمدة محدودة
	pl.move_and_collide(Vector3(pl.velocity.x, 0, pl.velocity.z) * dt * (0.5 + 0.2 * tier()))
	if tier() > 0 and stealth.main.jump_held:
		_cell = 8.0 if parts().has("CELL_SILENT_BATTERY") else 4.0
	_cell -= dt
	var y := BiomeWorld.WL + 0.6
	if _cell > 0.0:
		y = maxf(BiomeWorld.h_at(me.x, me.z) + 1.0, BiomeWorld.WL - 4.0)
		stealth.main.combat.alert.sus = 0.0
	pl.global_position.y = lerpf(me.y, y, minf(1.0, dt * 4.0))
	pl.velocity.y = 0.0
	_boat.position = Vector3(me.x, pl.global_position.y - 0.6, me.z)
	_boat.rotation.y = atan2(stealth.main._face().x, stealth.main._face().z)

func _process(dt: float) -> void:
	var me: Vector3 = stealth.main.pl.global_position
	for id: String in _cool.keys():
		_cool[id] -= dt
		if _cool[id] <= 0.0:
			_cool.erase(id)
			(posts[id] as Node3D).visible = true
	if _boat != null and not riding:
		_boat.visible = false
	if _runner != null:
		_run_t -= dt
		var away := _runner.position - me
		away.y = 0.0
		var speed := 7.2 if away.length() < 18.0 else 4.0
		var np := _runner.position + away.normalized().rotated(Vector3.UP, sin(_run_t * 2.0) * 0.5) * speed * dt
		if BiomeWorld.h_at(np.x, np.z) > BiomeWorld.WL:
			_runner.position = Vector3(np.x, BiomeWorld.h_at(np.x, np.z), np.z)
		_runner.rotation.y = atan2(away.x, away.z)
		if _run_t <= 0.0 or away.length() > 60.0:
			_runner.queue_free()
			_runner = null
			stealth.progress.toast("هرب الهدف", "ثبّت موقعك لأقرب دورية")
			stealth.main.combat.alert.expose()
	for i in _followers.size():
		var f := _followers[i]
		var lead: Vector3 = me if i == 0 else _followers[i - 1].position
		var d := lead - f.position
		d.y = 0.0
		if d.length() > 2.0:
			var np := f.position + d.normalized() * minf(6.5 * dt, d.length() - 2.0)
			f.position = Vector3(np.x, BiomeWorld.h_at(np.x, np.z), np.z)
			f.rotation.y = atan2(d.x, d.z)
	if not _followers.is_empty() and me.distance_to(_escort_to) < 5.0 and _followers[-1].position.distance_to(_escort_to) < 10.0:
		for f in _followers:
			f.queue_free()
		_followers.clear()
		(posts["exit"] as Node3D).queue_free()
		posts.erase("exit")
		stealth.progress.flags["aid_done"] = true
		stealth.progress.trust_add(SITES["hostage"][0], 15)
		stealth.progress.earn("AID_SUPPLY", 2)
		_done("hostage")
	if _air > 0.0:
		_air -= dt
		Notify.ammo("الأكسجين %d" % int(_air))
		if _air <= 0.0:
			stealth.progress.toast("نفد الأكسجين", "صعدت اضطراريًا")
			_surface()
