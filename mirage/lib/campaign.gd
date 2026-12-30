class_name Campaign
extends Node3D
## حرب الجيوش: العمليات الثلاث، صمامات الخطر، الإسقاط الصامت لرؤساء الكتائب، الرتبة، وساعة الصفر.

# العملية: المنطقة، مكافأة، وصف الهدف
const OPS := [
	{"name": "كسر السندان", "sector": 3, "gain": {"HEX_VALVE": 2, "DRH": 80}, "target": "رافعة الصبّ"},
	{"name": "قطع العروق", "sector": 2, "gain": {"PROOF_DOC": 2, "AID_SUPPLY": 1}, "target": "منصة القذائف"},
	{"name": "سقوط الدخان", "sector": 0, "gain": {"SHADOW_THREAD": 2, "HEX_VALVE": 1}, "target": "برج المراقبة"},
]
const ORDERS := [["إغاثة", {"AID_SUPPLY": 1}, 8], ["استطلاع وكشف", {"PROOF_DOC": 1}, 5], ["تثبيت ممر آمن", {"HEX_VALVE": 1}, 3]]

var stealth: Stealth
var sites: Array = [] # {"n", "op"} أو {"n", "valve": base}
var _hit := {}
var _weak_t := [0.0, 0.0, 0.0]

func setup(s: Stealth) -> void:
	stealth = s
	for o in OPS.size():
		var home: Vector2 = s.centre + Progress.REGIONS[OPS[o]["sector"]]["at"]
		for k in 3:
			sites.append({"n": _post(s.free_spot(home + Vector2.from_angle(o * 2.0 + k * TAU / 3.0) * 36.0, Vector3(2, 4, 2)), false), "op": o, "k": k})
	for b in Combat.BASES.size():
		sites.append({"n": _post(s.free_spot(s.centre + Combat.BASES[b]["at"] + Vector2(14, 8), Vector3(1.6, 2, 1.6)), true), "valve": b})

# برج هدف (أو صمام بخار بعجلة حمراء)
func _post(at: Vector3, valve: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	var iron := Combat._mat(Color(0.2, 0.18, 0.16), 0.85, 0.4)
	var glow := Combat._mat(Color(1.0, 0.3, 0.1), 0.2, 0.4, 1.6)
	if valve:
		stealth.mm(n, stealth.cyl(0.25, 0.3, 1.2, 10), Vector3(0, 0.6, 0), iron)
		var t := TorusMesh.new()
		t.inner_radius = 0.3
		t.outer_radius = 0.44
		stealth.mm(n, t, Vector3(0, 1.3, 0), glow)
	else:
		for x: float in [-0.6, 0.6]:
			for z: float in [-0.6, 0.6]:
				stealth.mm(n, stealth.cyl(0.07, 0.11, 3.2, 6), Vector3(x, 1.6, z), iron)
		stealth.mm(n, stealth.cyl(1.0, 1.0, 0.18, 8), Vector3(0, 3.2, 0), iron)
		stealth.mm(n, stealth.cyl(0.35, 0.45, 0.8, 8), Vector3(0, 3.7, 0), glow)
	return n

func _flags() -> Dictionary:
	return stealth.progress.flags

## رتبة: 1 سرية، 3 ضابط كتيبة، 5 قائد الجيش الأول
func rank() -> int:
	var p := stealth.progress
	if _flags().has("zero_won"):
		return 5
	var trusted := range(Progress.REGIONS.size()).any(func(i): return p.trust_of(i) >= 10)
	var proof: bool = p.cases.values().any(func(v): return int(v) == 0)
	return 3 if _flags().has("clean") and proof and _flags().has("aid_done") and trusted else 1

func rank_line() -> String:
	var r := rank()
	if r == 5:
		return "قائد الجيش الأول"
	if r == 3:
		return "ضابط كتيبة"
	var need: Array = []
	if not _flags().has("clean"):
		need.append("هروب نظيف")
	if not stealth.progress.cases.values().any(func(v): return int(v) == 0):
		need.append("قضية بالتحقيق العلني")
	if not _flags().has("aid_done"):
		need.append("إخراج قافلة (من المرسال)")
	return "فرد سرية — ينقصك: " + "، ".join(need)

func order(sector: int, i: int) -> void:
	var p := stealth.progress
	var alert: Alert = stealth.main.combat.alert
	if rank() < 3 or alert.level >= 3 or not p.pay(ORDERS[i][1]):
		p.toast("تعذّر الأمر", "تحتاج رتبة وموارد وهدوءًا")
		return
	p.trust_add(sector, ORDERS[i][2])
	if i == 2:
		alert.level = 0
		alert.sus = 0.0
		alert.found = false
	Comms.say("mansour", "السرية استلمت أمر «%s» في %s." % [ORDERS[i][0], Progress.REGIONS[sector]["name"]])

func _done(o: int) -> bool:
	return _flags().has("op%d" % o)

func ops_done() -> bool:
	return range(OPS.size()).all(func(o): return _done(o))

func near(me: Vector3) -> String:
	_hit = {}
	var combat: Combat = stealth.main.combat
	var u := _ruler(me)
	if not u.is_empty():
		_hit = {"takedown": u}
		return "إسقاط صامت"
	for s: Dictionary in sites:
		if (s["n"] as Node3D).visible and me.distance_to((s["n"] as Node3D).position) < 3.2:
			_hit = s
			return "افتح صمام البخار" if s.has("valve") else "عطّل %s" % OPS[s["op"]]["target"]
	return ""

# رئيس كتيبة يمكن إسقاطه: من خلفه، دون كشف، وبدليل مؤكد على اللوحة
func _ruler(me: Vector3) -> Dictionary:
	var combat: Combat = stealth.main.combat
	if combat.alert.found:
		return {}
	for u: Dictionary in combat.units:
		if u["kind"] != "boss" or u.get("guard", false):
			continue
		var n := u["n"] as Node3D
		var d := me - n.position
		if Vector2(d.x, d.z).length() > 7.0 or n.basis.z.dot(d.normalized()) > -0.3:
			continue
		var b := Combat.BASES.find(u["base"])
		if combat.board.known(b) or (b < 0 and stealth.progress.cases.size() == 3):
			return u
	return {}

func use() -> void:
	var combat: Combat = stealth.main.combat
	var p := stealth.progress
	if _hit.has("takedown"):
		var u: Dictionary = _hit["takedown"]
		p.toast("إسقاط صامت", "سُحب بوثائقه: لا إنذار ولا دعاية")
		p.earn("PROOF_DOC")
		p.add(300, 100)
		combat.finish(u, true)
		return
	if _hit.has("valve"):
		var b: int = _hit["valve"]
		for u: Dictionary in combat.units:
			if u["kind"] == "boss" and Combat.BASES.find(u["base"]) == b:
				u["weak"] = 1.7
				_weak_t[b] = 20.0
				React.ring(self, (u["n"] as Node3D).position + Vector3.UP, 9.0, Color(0.9, 0.95, 1.0, 0.9), 0.8)
				p.toast("بخار على الدروع", "ضرر أعلى 20 ثانية")
		return
	var o: int = _hit["op"]
	var n := _hit["n"] as Node3D
	n.visible = false
	React.hit(self, n.position + Vector3.UP * 2.5, Color(1.0, 0.55, 0.15), true)
	React.ring(self, n.position + Vector3.UP * 0.3, 6.0, Color(1.0, 0.45, 0.1, 0.9), 0.6)
	combat.alert.expose()
	var left := sites.filter(func(s): return s.get("op", -1) == o and (s["n"] as Node3D).visible).size()
	if left > 0:
		p.toast(OPS[o]["name"], "بقي %d" % left)
		return
	# سقف التكرار: مكافأة كاملة مرتين ثم دراهم محدودة
	var times := int(_flags().get("op%d" % o, 0)) + 1
	_flags()["op%d" % o] = times
	var gain: Dictionary = OPS[o]["gain"] if times <= 2 else {"DRH": 30}
	for k: String in gain:
		p.earn(k, gain[k])
	p.trust_add(OPS[o]["sector"], 8)
	p.save()
	Comms.say("captain", "عملية «%s» تمّت. انسحبوا قبل وصول الدورية." % OPS[o]["name"])
	get_tree().create_timer(240.0).timeout.connect(func(): # دورة قطاع جديدة
		for s: Dictionary in sites:
			if s.get("op", -1) == o:
				(s["n"] as Node3D).visible = true)

func _process(dt: float) -> void:
	for b in 3:
		if _weak_t[b] > 0.0:
			_weak_t[b] -= dt
			if _weak_t[b] <= 0.0:
				for u: Dictionary in stealth.main.combat.units:
					if u["kind"] == "boss" and Combat.BASES.find(u["base"]) == b:
						u.erase("weak")

## ساعة الصفر: توزيع السرايا
func zero_hour() -> void:
	var p := stealth.progress
	var opts: Array = []
	for o: Array in [["أمّنوا الأحياء (1 إمداد)", {"AID_SUPPLY": 1}, "حيّ آمن"], ["أغلقوا منافذ الصبّ (1 صمام)", {"HEX_VALVE": 1}, "إمداد مقطوع"], ["ابثّوا البيان (1 وثيقة)", {"PROOF_DOC": 1}, "رايات ساقطة"]]:
		if p.can(o[1]):
			opts.append([o[0], func():
				p.pay(o[1])
				_flags()["zero"] = o[2]
				p.save()
				Comms.say("captain", "%s. تقدّموا إلى قلب المجمّع." % o[2])])
	opts.append(["لاحقًا", Callable()])
	stealth.dialog("ساعة الصفر: أين تضع السرايا أولًا؟", opts)

## سقوط مهندس الإغلاق في ساعة الصفر
func victory() -> void:
	if not _flags().has("zero"):
		return
	_flags()["zero_won"] = true
	stealth.progress.save()
	stealth.dialog("عادت المياه والحرارة إلى الأحياء، وعُلّقت وثائق التزوير أمام المجالس.\nوعلى حافة «ختم تبريد رقم 6» أثر معدني لا ينتمي لأي كتيبة…", [["يتبع", Callable()]])
