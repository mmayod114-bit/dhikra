extends Node
class_name Cutscene
# مشاهد مصوّرة داخل اللعب: كاميرا فوق الكتف، ترجمة، خيارات عائمة، بلا موسيقى.
# تُلغى فورًا عند الاستنفار، والنقر ينقل للقطة التالية.

const R := 3.6 # مسافة بدء المشهد

# s = المتحدث ، t = السطر ، k = اللقطة (wide / over / close / top / dive / side)
const SCENES := [
	{"id": "cold", "name": "الوصول إلى الميناء", "col": Color(1.0, 0.7, 0.3), "auto": true,
		"shots": [["wide", "", "مَحَكّ — Mahakk Studios"], ["side", "", "المُنَقِّب النَّقيب"], ["over", "", "القطاع الأول: الميناء. الأختام خرجت من هنا، ولم يُبلّغ أحد."]], "choices": []},
	{"id": "darwish", "name": "درويش على الرصيف", "col": Color(0.3, 0.9, 1.0),
		"shots": [["wide", "", "رصيف القوارب."], ["over", "درويش", "الختم الذي تبحث عنه لم يخرج من الميناء… خرج من دفاترهم."]],
		"choices": [["واجهه بالوثيقة", "PROOF_DOC", "سلّمك موضع المرساة السادسة."], ["اسأله عن حطام المرساة السادسة", "", "تحت الرصيف الجنوبي، حيث لا يصل الكشّاف."], ["اخرج دون إثارة ضجة", "", "إذن المشرف يكذب على رجاله أيضًا."]]},
	{"id": "informant", "name": "مخبر الرصيف", "col": Color(0.9, 0.75, 0.2),
		"shots": [["side", "", "مخبر يحصي صناديق مختومة ويخفي دفترًا صغيرًا."], ["over", "المخبر", "الدفتر لم يمر من هنا… ومن يسأل عنه يشتري لنفسه عداوة."], ["close", "المخبر", "إن سمعوا صرير القفل، فلن يمرّ أحد من هذا الرصيف."]],
		"choices": [["واجهه بالوثيقة", "PROOF_DOC", "أعطاك موقع المرساة الغارقة."], ["ساوم بختم عبور", "coins", "قبل المساومة وأسرَّ لك بالإحداثي."], ["راقبه بصمت", "", "رأيت أين أخفى الدفتر."]]},
	{"id": "archive", "name": "أمين الأرشيف", "col": Color(0.6, 0.5, 1.0),
		"shots": [["wide", "", "درج حديدي يُغلق قبل أن تلتفت."], ["over", "أمين الأرشيف", "بعض الأختام التي تطاردها تحمل توقيع من ظننتهم أصفى أهل المدينة."]],
		"choices": [["اطلب أصل السجل", "", "أصل السجل بين يديك: توقيعان متطابقان."], ["أغلِق الملف مؤقتًا", "", "هدأ القطاع… وبقيت الثغرة."], ["أبلِغ الكتائب الصالحة", "", "بدأ تحقيق داخل الصفوف."]]},
	{"id": "checkpoint", "name": "نقطة التفتيش", "col": Color(1.0, 0.25, 0.2),
		"shots": [["side", "", "ممر ضيق بين سوق مغلق وقناة."], ["over", "قائد السرية", "الميناء تحت الحظر. بلا ختم سارٍ، يُصادَر القارب هنا."]],
		"choices": [["أبرز ختم الإرساء", "coins", "مرّ القارب."], ["أشغله بسؤال عن القافلة", "", "انشغل عن القناة بما يكفي."], ["انسحب إلى الظل", "", "ممر الصرف مفتوح لك."]]},
	{"id": "proof", "name": "إسقاط الأدلة", "col": Color(1.0, 0.5, 0.1),
		"shots": [["wide", "", "ساحة التفتيش. تضع السجل على المنصة."], ["close", "", "الختم المكسور يطابق الصفحة."], ["over", "المشرف", "هذه أوراق ملفّقة… لا أحد هنا يجرؤ على تصديقها."]],
		"choices": [["اقرأ الختم أمام الشهود", "", "تراجع الحرس خطوة."], ["اعرض النسخة الثانية", "PROOF_DOC", "سقطت حصانة المشرف."], ["اتركه ينهار وحده", "", "انهار من تلقاء نفسه."]]},
	{"id": "abyss", "name": "غوص الأختام", "col": Color(0.2, 0.6, 1.0), "water": true,
		"shots": [["dive", "", "هبوط في العمود المائي. الكشّاف يقطع الطمي."], ["side", "", "المعدن يطقطق تحت الضغط."], ["close", "", "صمام الضغط السداسي… وكابلات متآكلة."]], "choices": []},
	{"id": "extract", "name": "إخلاء الممر", "col": Color(0.3, 1.0, 0.5),
		"shots": [["over", "", "عربات الإخلاء تعبر نحو الرصيف."], ["side", "", "راقب الزاوية الأخيرة."], ["wide", "", "أُغلق المزلاج. الممر آمن."]], "choices": []},
	{"id": "zero", "name": "ساعة الصفر", "col": Color(1.0, 0.15, 0.4),
		"shots": [["top", "", "مجمّع الطاقة السداسي. الماء يرتفع."], ["side", "", "أزيز الضغط في الأنابيب."], ["over", "قائد الكتائب", "أوقف كشف السجلات، ونفتح صمامات الأمان قبل أن يبتلع الماء الميناء."]],
		"choices": [["الهدنة الصامتة", "", "فُتح الصمام، وأُغلق الملف."], ["كشف كل الأختام", "PROOF_DOC", "انكشف الأرشيف كاملًا."], ["المسار البحري", "HEX_VALVE", "نزلت إلى الصمام السفلي وأحكمت إغلاقه."]]},
]

var main: Node
var st: Stealth
var _i := -1          # المشهد الجاهز التالي
var _stage: Node3D
var _cam: Camera3D
var _ui: CanvasLayer
var _sub: Label
var _tint: ColorRect
var _shot := -1
var _t := 0.0
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _look := Vector3.ZERO
var _me := Vector3.ZERO
var _dir := Vector3.FORWARD
var _playing := false
var _asking := false
var _hidden: Array = []

func _ready() -> void:
	_cam = Camera3D.new()
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	_ui = CanvasLayer.new()
	_ui.layer = 4 # تحت خيارات الحوار
	_ui.visible = false
	add_child(_ui)
	_tint = ColorRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_tint)
	_tint.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and _t > 0.4:
			_next())
	for top: bool in [true, false]: # شريطا السينما
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 54
		else:
			bar.offset_top = -54
		_ui.add_child(bar)
	_sub = Label.new()
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Stealth._anchor(_sub, 0.15, 0.7, 0.85, 0.96)
	Stealth._float_text(_sub, load("res://font.ttf"), 20, Color(0.97, 0.95, 0.9))
	_ui.add_child(_sub)

func _done(id: String) -> bool:
	return st.progress.flags.has("sc_" + id)

# مشهد واحد جاهز في كل مرة؛ يظهر ممثله (آلة) وعمود ضوء يدل عليه
func _arm() -> void:
	_i = -1
	for k in SCENES.size():
		if not _done(SCENES[k]["id"]):
			_i = k
			break
	if _i < 0:
		return
	var s: Dictionary = SCENES[_i]
	var p: Vector2 = st.centre + Stealth.HUBS[0] + Vector2.from_angle(_i * 1.9) * (14.0 + _i * 5.0)
	var at := st.free_spot(p, Vector3(5.0, 3.0, 5.0))
	if s.has("auto"):
		at = main.pl.global_position + Vector3(0, 0, -5.0)
	_stage = st._machine(at, s["col"])
	var beam := CylinderMesh.new()
	beam.top_radius = 0.06
	beam.bottom_radius = 0.25
	beam.height = 14.0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(s["col"], 0.22)
	st.mm(_stage, beam, Vector3(0, 9.5, 0), glow)
	if s["id"] != "cold":
		st.progress.toast("مشهد جديد", s["name"] + " — اتبع عمود الضوء.")

func _process(dt: float) -> void:
	if main == null or st == null or main.pl == null or main.combat == null or not st._placed:
		return
	if not _playing:
		if _stage == null:
			_arm()
		elif main.combat.alert.level < 2 and not Stealth.talking and (main.mapui == null or not main.mapui.open):
			var d: Vector3 = _stage.global_position - main.pl.global_position
			if SCENES[_i].has("auto") or Vector2(d.x, d.z).length() < R:
				_start()
		return
	if main.combat.alert.level >= 3:
		_end(false)
		return
	main.iframe = 1.0
	_t += dt
	var w := smoothstep(0.0, 1.0, minf(1.0, _t / 6.0))
	_cam.global_position = _a.lerp(_b, w)
	_cam.look_at(_look)
	if not _asking and _t > 4.5:
		_next()

func _start() -> void:
	_playing = true
	_asking = false
	_shot = -1
	_me = main.pl.global_position
	var d: Vector3 = _stage.global_position - _me
	d.y = 0.0
	_dir = d.normalized() if d.length() > 0.2 else Vector3.FORWARD
	main.pl.velocity = Vector3.ZERO
	main.set_physics_process(false)
	main.set_process_input(false)
	var water: bool = SCENES[_i].has("water")
	_tint.color = Color(0.0, 0.12, 0.25, 0.45) if water else Color(0, 0, 0, 0.0)
	_ui.visible = true
	_hidden.clear() # أزرار اللمس والعدادات تختفي أثناء المشهد
	for n in main.get_parent().find_children("*", "CanvasLayer", true, false):
		var l := n as CanvasLayer
		if l.visible and l != _ui and l != st._talk.get_parent():
			l.visible = false
			_hidden.append(l)
	st._ui.visible = false # أزرار المهام
	Stealth.talking = true
	_cam.fov = 55.0
	_cam.make_current()
	_next()

# إن حجب جدار الرؤية جُرّبت الجهة المقابلة ثم زاوية أعلى، ولا تُقرَّب الكاميرا إلا اضطرارًا
func _clear(look: Vector3, at: Vector3) -> Vector3:
	var off := at - look
	var side := _dir.cross(Vector3.UP)
	var best := look
	for o: Vector3 in [off, off - side * 2.0 * off.dot(side), off * 0.8 + Vector3.UP * 4.0]:
		var q := PhysicsRayQueryParameters3D.create(look, look + o, 1)
		var hit := st.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return look + o
		var p := (hit["position"] as Vector3).move_toward(look, 0.3)
		if p.distance_to(look) > best.distance_to(look):
			best = p
	return best if best.distance_to(look) > 3.0 else look + Vector3(0, 5.0, 0) - _dir * 2.5

func _next() -> void:
	if not _playing or _asking:
		return
	var s: Dictionary = SCENES[_i]
	_shot += 1
	if _shot >= s["shots"].size():
		_ask()
		return
	var sh: Array = s["shots"][_shot]
	_t = 0.0
	_sub.text = (str(sh[1]) + ": «" + str(sh[2]) + "»") if sh[1] != "" else str(sh[2])
	var f := _dir
	var r := f.cross(Vector3.UP)
	var who: Vector3 = _stage.global_position
	var mid := (_me + who) * 0.5
	var up := Vector3.UP
	match str(sh[0]):
		"wide":
			_look = mid + up * 1.4
			_a = _me - f * 5.0 - r * 3.5 + up * 3.6
			_b = _me - f * 3.5 - r * 2.5 + up * 3.0
		"side":
			_look = mid + up * 1.5
			_a = mid + r * 5.0 - f * 1.5 + up * 2.0
			_b = mid + r * 5.0 + f * 1.5 + up * 2.0
		"close":
			_look = who + up * 2.0
			_a = who - f * 2.4 + r * 0.9 + up * 2.3
			_b = who - f * 1.7 + r * 0.6 + up * 2.2
		"top":
			_look = who
			_a = who - f * 2.0 + up * 14.0
			_b = who - f * 5.0 + up * 6.0
		"dive":
			_look = who + up * 1.0
			_a = who - f * 4.0 + up * 11.0
			_b = who - f * 4.0 + up * 1.8
		_: # فوق الكتف: المتحدث في ثلث الشاشة
			_look = who + up * 1.9 - r * 0.8
			_a = _me - f * 4.4 + r * 3.0 + up * 3.1
			_b = _me - f * 3.7 + r * 2.7 + up * 2.9
	_a = _clear(_look, _a)
	_b = _clear(_look, _b)
	_cam.global_position = _a
	_cam.look_at(_look)

func _ask() -> void:
	var s: Dictionary = SCENES[_i]
	var opts: Array = []
	for c: Array in s["choices"]:
		var need: String = c[1]
		if need == "coins" and st.progress.coins < 30:
			continue
		if need != "" and need != "coins" and st.progress.have(need) < 1:
			continue
		opts.append([c[0], func(): _pick(c)])
	if opts.is_empty():
		_end(true)
		return
	_asking = true
	var last: Array = s["shots"].back()
	var line := _sub.text if last[1] != "" else str(s["name"])
	_sub.text = ""
	st.dialog(line, opts)

func _pick(c: Array) -> void:
	if not _playing:
		return
	if c[1] == "coins":
		st.progress.coins -= 30
	Sfx.play("paper", -8.0)
	st.progress.toast(SCENES[_i]["name"], c[2])
	_end(true)

func _end(finished: bool) -> void:
	_playing = false
	_asking = false
	_ui.visible = false
	st._ui.visible = true
	for l in _hidden:
		if is_instance_valid(l):
			l.visible = true
	Stealth.talking = st._talk.visible and finished
	if not finished:
		st._talk.visible = false
		Stealth.talking = false
	main.set_physics_process(true)
	main.set_process_input(true)
	main.cam.make_current()
	if finished:
		st.progress.flags["sc_" + SCENES[_i]["id"]] = true
		st.progress.add(120, 40)
		st.progress.save()
		_stage.queue_free()
		_stage = null
	else:
		_stage.queue_free() # يُعاد تسليحه لاحقًا
		_stage = null
		set_process(false)
		get_tree().create_timer(20.0).timeout.connect(func(): set_process(true))
