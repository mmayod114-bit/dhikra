extends Node3D
class_name Extra
# من ملفات المهمات: المعارك الطاحنة الثلاث (بموجات وأخطار حية) وتحرير الرفاق من الزنزانة. كلها آلات.

const SITES := [
	{"id": "bridge", "name": "معركة الجسور المشتعلة", "at": Vector2(95, -60), "waves": [[3, 1], [2, 3], [4, 2]], "hazard": "fire"},
	{"id": "foundry", "name": "معركة مسبك الضغط", "at": Vector2(40, 190), "waves": [[4, 0], [3, 2], [5, 2]], "hazard": "steam"},
	{"id": "market", "name": "كمين السوق المزدوج", "at": Vector2(-110, 55), "waves": [[3, 2], [4, 3]], "hazard": ""},
	{"id": "cell", "name": "زنزانة الرفاق", "at": Vector2(-60, -110), "waves": [[2, 3]], "hazard": ""},
]

var main: Node
var st: Stealth
var _marks := {}     # المعرف → العقدة
var _bars: Node3D
var _on := {}        # المعركة الجارية
var _wave := 0
var _mine: Array = []
var _hz_t := 0.0
var _scan := 0.0
var _bark := 45.0

# كلام السكان بحسب تقدير الحي
const BARKS := [[-100, ["أهل الحي يغلقون أبوابهم دونك.", "لا أحد هنا رأى شيئًا لك."]], [-14, ["مرّ من هنا كثيرون قبلك.", "السوق مزدحم اليوم."]],
	[20, ["سمعنا بما صنعت، الطريق الخلفي سالك.", "ورشتنا مفتوحة لك."]], [50, ["حامي الديار بيننا، أفسحوا له.", "إن طوردت فأبوابنا لك."]]]

func _build() -> void:
	for s: Dictionary in SITES:
		if st.progress.flags.has("bt_" + s["id"]):
			continue
		var p: Vector2 = st.centre + s["at"]
		var at := st.free_spot(p, Vector3(5, 3, 5))
		var n := Node3D.new()
		add_child(n)
		n.position = at
		var red := Combat._mat(Color(1.0, 0.3, 0.12), 0.1, 0.5, 2.0)
		var iron := Combat._mat(Color(0.18, 0.17, 0.16), 0.85, 0.4)
		st.mm(n, st.cyl(0.12, 0.16, 7.0, 8), Vector3(0, 3.5, 0), iron)
		st.mm(n, st.cyl(0.4, 0.4, 0.5, 8), Vector3(0, 7.2, 0), red)
		if s["id"] == "cell":
			_bars = Node3D.new()
			n.add_child(_bars)
			for k in 20:
				var a := k * TAU / 20.0
				st.mm(_bars, st.cyl(0.07, 0.07, 2.8, 6), Vector3(cos(a) * 2.4, 1.4, sin(a) * 2.4), iron)
			for k in 3: # الرفاق المحتجزون
				st.mm(n, st.cyl(0.25, 0.4, 1.1, 10), Vector3(cos(k * 2.1) * 1.1, 0.55, sin(k * 2.1) * 1.1), Combat._mat(Color(0.2, 0.7, 0.9), 0.6, 0.3, 0.6))
		_marks[s["id"]] = n

func _spawn() -> void:
	var w: Array = _on["waves"][_wave]
	var c: Vector3 = (_marks[_on["id"]] as Node3D).position
	var base: Dictionary = Combat.BASES[0]
	var total: int = w[0] + w[1]
	var before: int = main.combat.units.size()
	for i in total:
		# الكمين يطبق من جهتين، وغيره يحيط بالمكان
		var a := (PI * (i % 2) + i * 0.15) if _on["id"] == "market" else i * TAU / total
		var at := Vector2(c.x, c.z) + Vector2.from_angle(a) * 13.0
		var drone: bool = i >= w[0]
		main.combat._unit("drone" if drone else "walker", at, 30.0 if drone else 60.0, base)
	_mine = main.combat.units.slice(before)
	st.progress.toast(_on["name"], "الموجة %d من %d" % [_wave + 1, _on["waves"].size()])
	Sfx.play("clank", -4.0, 0.7)

func _hazard(c: Vector3) -> void:
	var at: Vector3 = main.pl.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	at.y = c.y
	var fire: bool = _on["hazard"] == "fire"
	var col := Color(1.0, 0.35, 0.05) if fire else Color(0.85, 0.9, 0.95)
	React.ring(main.combat, at + Vector3.UP * 0.1, 2.6, Color(col, 0.9), 1.1) # إنذار قبل الانفجار
	get_tree().create_timer(1.1).timeout.connect(func():
		if _on.is_empty():
			return
		React.hit(main.combat, at + Vector3.UP * 0.6, col, true)
		Sfx.play("boom", -9.0, 1.3, at)
		if main.pl.global_position.distance_to(at) < 2.8:
			main.combat._hurt(12.0, main.pl.global_position, at))

func _stop(won: bool) -> void:
	if won:
		var id: String = _on["id"]
		st.progress.flags["bt_" + id] = true
		st.progress.add(450, 260)
		st.progress.earn("HEX_VALVE")
		st.progress.trust_add(st.region(), 10)
		st.progress.save()
		var n := _marks[id] as Node3D
		if id == "cell":
			st.progress.earn("SHADOW_THREAD")
			create_tween().tween_property(_bars, "position:y", -2.9, 1.6)
			Sfx.play("clank", -2.0, 0.6)
			st.progress.toast("تحرّر الرفاق", "ثلاث وحدات عادت إلى الشبكة. ثقة المنطقة +10")
		else:
			st.progress.toast(_on["name"], "انتهت لصالحك. ثقة المنطقة +10")
			n.queue_free()
		_marks.erase(id)
	else:
		for u: Dictionary in _mine:
			if main.combat.units.has(u):
				main.combat.units.erase(u)
				(u["n"] as Node3D).queue_free()
		st.progress.toast(_on["name"], "ابتعدت. المعركة تنتظرك.")
	_on = {}
	_mine = []

func _process(dt: float) -> void:
	if main == null or st == null or main.combat == null or main.pl == null or not st._placed:
		return
	if _marks.is_empty() and _scan == 0.0:
		_scan = 1.0
		_build()
	if Stealth.talking:
		return
	var me: Vector3 = main.pl.global_position
	Crowd.fear = main.combat.alert.level >= 2
	_bark -= dt
	if _bark <= 0.0 and _on.is_empty() and not Crowd.fear:
		_bark = 75.0
		var trust := st.progress.trust_of(st.region())
		var lines: Array = BARKS[0][1]
		for tier: Array in BARKS:
			if trust >= int(tier[0]):
				lines = tier[1]
		Comms.say("salem", "يبلغني من الحي: " + lines.pick_random(), "bark", 60.0)
	if _on.is_empty():
		for s: Dictionary in SITES:
			var n := _marks.get(s["id"]) as Node3D
			if n != null and Vector2(me.x - n.position.x, me.z - n.position.z).length() < 9.0:
				_on = s
				_wave = 0
				_hz_t = 3.0
				_spawn()
				break
		return
	var c: Vector3 = (_marks[_on["id"]] as Node3D).position
	if me.distance_to(c) > 55.0:
		_stop(false)
		return
	if _on["hazard"] != "":
		_hz_t -= dt
		if _hz_t <= 0.0:
			_hz_t = 2.4
			_hazard(c)
	var left := 0
	for u: Dictionary in _mine:
		if main.combat.units.has(u):
			left += 1
	if left == 0:
		_wave += 1
		if _wave >= _on["waves"].size():
			_stop(true)
		else:
			_spawn()
