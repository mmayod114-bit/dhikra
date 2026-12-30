class_name Cases
extends Node3D
## قضايا التحقيق في العالم: ثلاثة أدلة لكل قضية ثم قرار من ثلاثة خيارات.

var stealth: Stealth
var sites: Array = [] # لكل قضية: {"clues": [Node3D], "desk": Node3D}
var _hit := [-1, -1] # قضية، دليل (3 = منصة القرار)

func setup(s: Stealth) -> void:
	stealth = s
	for c in Factions.CASES.size():
		var home: Vector2 = s.centre + Progress.REGIONS[Factions.CASES[c]["sector"]]["at"]
		var nodes: Array = []
		for k in 3:
			var p := s.free_spot(home + Vector2.from_angle(c + k * TAU / 3.0) * 22.0, Vector3(1.4, 2.0, 1.4))
			var n := _stand(p, false)
			n.visible = not s.progress.found_clue(c, k)
			nodes.append(n)
		sites.append({"clues": nodes, "desk": _stand(s.free_spot(home + Vector2(6, -8), Vector3(2.4, 2.4, 2.4)), true)})

# حامل نحاسي عليه لفيفة متوهجة (ومنصة القرار أكبر بحلقتين)
func _stand(at: Vector3, desk: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	var brass := Combat._mat(Color(0.55, 0.4, 0.18), 0.9, 0.3)
	var glow := Combat._mat(Color(1.0, 0.78, 0.3) if not desk else Color(0.3, 0.9, 0.85), 0.0, 0.4, 2.2)
	stealth.mm(n, stealth.cyl(0.08, 0.32, 1.0, 10), Vector3(0, 0.5, 0), brass)
	stealth.mm(n, stealth.cyl(0.55, 0.45, 0.1, 6), Vector3(0, 1.05, 0), brass)
	stealth.mm(n, stealth.cyl(0.09, 0.09, 0.62, 12), Vector3(0, 1.2, 0), glow, Vector3(0, 0, PI / 2))
	for i in (2 if desk else 1):
		var t := TorusMesh.new()
		t.inner_radius = 0.72 + i * 0.28
		t.outer_radius = 0.76 + i * 0.28
		stealth.mm(n, t, Vector3(0, 0.06, 0), glow)
	return n

## نص الزر إن كان اللاعب قرب دليل أو منصة
func near(me: Vector3) -> String:
	for c in sites.size():
		for k in 3:
			var n: Node3D = sites[c]["clues"][k]
			if n.visible and me.distance_to(n.position) < 2.8:
				_hit = [c, k]
				return "افحص الدليل"
		if me.distance_to((sites[c]["desk"] as Node3D).position) < 3.0:
			_hit = [c, 3]
			return Factions.CASES[c]["name"]
	return ""

func use() -> void:
	var c: int = _hit[0]
	var k: int = _hit[1]
	var data: Dictionary = Factions.CASES[c]
	var progress := stealth.progress
	if stealth.main.combat.alert.level >= 3:
		stealth.dialog("القطاع مستنفر: لا تحقيق الآن. اختبئ حتى يهدأ.", [["أمضي", Callable()]])
		return
	if k < 3:
		var clue: Array = data["clues"][k]
		var item: Node3D = sites[c]["clues"][k]
		var home := item.position
		var pl: Node3D = stealth.main.pl
		React.ring(self, home + Vector3.UP * 0.2, 2.4, Color(1.0, 0.8, 0.35, 0.95), 0.5)
		var tw := item.create_tween() # يرتفع ويدور ثم يندفع إلى الآلة ويتقلص
		tw.tween_property(item, "position", home + Vector3.UP * 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float):
			item.position = (home + Vector3.UP).lerp(pl.global_position + Vector3.UP * 1.4, v)
			item.rotation.y = v * TAU * 1.5
			item.scale = Vector3.ONE * (1.0 - v * 0.9), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			item.visible = false
			item.position = home
			item.scale = Vector3.ONE
			React.hit(self, pl.global_position + Vector3.UP * 1.4, Color(1.0, 0.8, 0.35)))
		progress.add_clue(c, k)
		Comms.think("clue")
		stealth.dialog("%s\nالظاهر: %s\nبعد التدقيق: %s" % clue, [["أضفه إلى اللوحة", Callable()]])
		return
	if progress.cases.has(str(c)):
		stealth.dialog("%s أُغلقت: %s" % [data["name"], Factions.CHOICES[progress.cases[str(c)]][0]], [["أمضي", Callable()]])
		return
	var have := 0
	for i in 3:
		have += 1 if progress.found_clue(c, i) else 0
	if have < 3:
		stealth.dialog("%s: جمعت %d من 3 أدلة. الأدلة حول هذه المنصة." % [data["name"], have], [["أبحث", Callable()]])
		return
	var opts: Array = []
	for i in 3:
		var cost: Dictionary = Factions.COSTS[c][i]
		var tag: String = "" if cost.is_empty() else "  (%s)" % Progress.cost_text(cost)
		opts.append([Factions.CHOICES[i][0] + tag, func(): _decide(c, i)])
	if c == 0 and not progress.flags.has("scribe"):
		opts.append(["استجوب الناسخ", _scribe])
	stealth.dialog(str(data["witnesses"]), opts)

# استجواب بمؤقت خفي: ثلاثة خيارات لا أكثر
func _scribe() -> void:
	var p := stealth.progress
	var end := func(flag: String, trust: int, line: String):
		p.flags["scribe"] = flag
		p.trust_add(5, trust)
		p.save()
		Comms.sub("آلة النسخ", line)
	var opts: Array = [["[تحقيق] ختمك قديم والحبر لم يجفّ", func():
		p.earn("PROOF_DOC")
		end.call("confession", 8, "الإذن جاءني من قالب السندان.")]]
	if p.trust_of(5) >= 10:
		opts.append(["[هدوء] افتح الأرشيف ونُنهي الأمر", func(): end.call("calm", 12, "اللفائف تحت الدرج الثاني.")])
	opts.append(["[مجازفة] السوق سيقرأ هذا السجل", func():
		stealth.main.combat.alert.expose()
		stealth.main.combat.alert.level = mini(3, stealth.main.combat.alert.level + 2)
		end.call("panic", 0, "لا شأن لي… اسأل الوسيط.")])
	stealth.dialog("الناسخ المتوتر: المعلم هو من أمر بإدخال هذه السطور.", opts, 12.0)

func _decide(c: int, i: int) -> void:
	var progress := stealth.progress
	var ch: Array = Factions.CHOICES[i]
	var good: int = Factions.CASES[c]["good"]
	if not progress.pay(Factions.COSTS[c][i]):
		stealth.dialog("لا يكفي: " + Progress.cost_text(Factions.COSTS[c][i]), [["أمضي", Callable()]])
		return
	progress.cases[str(c)] = i
	match i:
		0:
			progress.earn("SCH_SEAL")
		1:
			progress.earn("AID_SUPPLY")
		_:
			progress.earn("SHADOW_THREAD")
	progress.trust_add(good, ch[1])
	progress.add(ch[3], 120)
	var alert: Alert = stealth.main.combat.alert
	if ch[2] > 0:
		alert.expose()
		alert.level = maxi(alert.level, int(ch[2]))
	progress.toast("بُرّئت " + str(Factions.LIST[good]["name"]), "ثقة قطاعها +%d" % ch[1])
	if progress.cases.size() == 3:
		progress.toast("ختم تبريد رقم 6", "انفتحت عقدته في لوحة التحقيق")
		Comms.say("captain", "ثلاثة مسارات والختم واحد. عُد إلى المرسال: نداء المدينة القديمة بدأ.")
