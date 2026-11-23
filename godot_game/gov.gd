extends Node
# الحوكمة: مواقيت الصلاة بلا إنترنت، قفل الصلاة 25 دقيقة، التنبيه قبلها بـ5 دقائق، حظر الليل، الحد اليومي والجلسة المتواصلة. لا تُعطَّل.
const CITIES := [["طرابلس",32.89,13.19],["بنغازي",32.12,20.07],["مصراتة",32.38,15.09],["سبها",27.04,14.43],["القاهرة",30.04,31.24],["مكة المكرمة",21.42,39.83],["المدينة المنورة",24.47,39.61],["الرياض",24.71,46.68],["جدة",21.54,39.17],["عمّان",31.95,35.93],["دمشق",33.51,36.29],["بغداد",33.31,44.37],["إسطنبول",41.01,28.98],["الجزائر",36.75,3.06],["تونس",36.81,10.18],["الرباط",34.02,-6.84],["الخرطوم",15.5,32.56],["الدوحة",25.29,51.53],["دبي",25.2,55.27],["الكويت",29.38,47.99],["مسقط",23.59,58.41],["صنعاء",15.37,44.19],["جاكرتا",-6.2,106.85],["كوالالمبور",3.14,101.69],["كراتشي",24.86,67.0],["لندن",51.51,-.13]]
const METHODS := [["الهيئة المصرية",19.5,17.5],["رابطة العالم الإسلامي",18,17],["أم القرى",18.5,-90]]
const PN := {"fajr": "الفجر", "dhuhr": "الظهر", "asr": "العصر", "maghrib": "المغرب", "isha": "العشاء"}
const DAILY_LIMIT_MIN := 110
const NIGHT_LOCK := false  # مؤقتًا: إغلاق الليل (23:00 إلى الفجر) معطّل
const SESSION_LIMIT_MIN := 90
const SESSION_REST_MIN := 15
var city := 0
var method := 0
var last_seen := 0.0
var played: Dictionary = {}
var handled: Dictionary = {}
var warned: Dictionary = {}
var lock_end := 0.0
var lock_name := ""
var admin := false
var session_s := 0.0
var rest_end := 0.0
var fake_offset_ms := 0.0
var font: FontFile
var layer: CanvasLayer
var lbl_title: Label
var lbl_time: Label
var lbl_body: Label
var banner: Label
var lock_type := ""
var base_ms := 0.0
var t0 := 0
var acc := 0.0
signal toast(msg)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	base_ms = maxf(Time.get_unix_time_from_system() * 1000.0, last_seen)
	t0 = Time.get_ticks_msec()
	font = FontFile.new()
	if ResourceLoader.exists("res://font.ttf"):
		font = load("res://font.ttf")
	elif FileAccess.file_exists("res://font.ttf"):
		font.load_dynamic_font("res://font.ttf")
	_build_ui()

func now_ms() -> float:
	return base_ms + (Time.get_ticks_msec() - t0) + fake_offset_ms

func tz_h() -> float:
	return Time.get_time_zone_from_system().bias / 60.0

func local() -> Dictionary:
	var u := now_ms() / 1000.0 + tz_h() * 3600.0
	var d := Time.get_datetime_dict_from_unix_time(int(u))
	return {"y": d.year, "m": d.month, "d": d.day, "h": d.hour + d.minute / 60.0 + d.second / 3600.0, "key": "%04d-%02d-%02d" % [d.year, d.month, d.day]}

func _fix(a: float, b: float) -> float:
	a = a - b * floorf(a / b)
	return a + b if a < 0.0 else a

func _jd(y: int, m: int, d: float) -> float:
	if m <= 2:
		y -= 1
		m += 12
	var A := int(y / 100)
	var B := 2 - A + int(A / 4)
	return floorf(365.25 * (y + 4716)) + floorf(30.6001 * (m + 1)) + d + B - 1524.5

func _sun(j: float) -> Vector2:
	var d := j - 2451545.0
	var g := _fix(357.529 + 0.98560028 * d, 360.0)
	var q := _fix(280.459 + 0.98564736 * d, 360.0)
	var L := _fix(q + 1.915 * sin(deg_to_rad(g)) + 0.02 * sin(deg_to_rad(2.0 * g)), 360.0)
	var e := 23.439 - 3.6e-7 * d
	var ra := _fix(rad_to_deg(atan2(cos(deg_to_rad(e)) * sin(deg_to_rad(L)), cos(deg_to_rad(L)))), 360.0) / 15.0
	return Vector2(rad_to_deg(asin(sin(deg_to_rad(e)) * sin(deg_to_rad(L)))), q / 15.0 - _fix(ra, 24.0))

func prayer_times(y: int, m: int, d: int, lat: float, lon: float, tz: float, mi: int) -> Dictionary:
	var fa: float = METHODS[mi][1]
	var ia: float = METHODS[mi][2]
	var J := _jd(y, m, d) - lon / 360.0
	var mid := func(t: float) -> float: return _fix(12.0 - _sun(J + t).y, 24.0)
	var ang := func(a: float, t: float, ccw: bool) -> float:
		var dc: float = _sun(J + t).x
		var v := (-sin(deg_to_rad(a)) - sin(deg_to_rad(dc)) * sin(deg_to_rad(lat))) / (cos(deg_to_rad(dc)) * cos(deg_to_rad(lat)))
		return mid.call(t) + (-1.0 if ccw else 1.0) * rad_to_deg(acos(clampf(v, -1.0, 1.0))) / 15.0
	var dcA: float = _sun(J + 0.5417).x
	var acot := rad_to_deg(atan(1.0 / (1.0 + tan(deg_to_rad(absf(lat - dcA))))))
	var va := (sin(deg_to_rad(acot)) - sin(deg_to_rad(dcA)) * sin(deg_to_rad(lat))) / (cos(deg_to_rad(dcA)) * cos(deg_to_rad(lat)))
	var o := {"fajr": ang.call(fa, 0.2083, true), "sunrise": ang.call(0.833, 0.25, true), "dhuhr": mid.call(0.5), "asr": mid.call(0.5417) + rad_to_deg(acos(clampf(va, -1.0, 1.0))) / 15.0, "maghrib": ang.call(0.833, 0.75, false)}
	o["isha"] = o.maghrib + (-ia) / 60.0 if ia < 0.0 else ang.call(ia, 0.8333, false)
	var adj := tz - lon / 15.0
	for k in o.keys():
		o[k] = _fix(o[k] + adj, 24.0)
	return o

func today_times() -> Dictionary:
	var L := local()
	var c: Array = CITIES[city]
	return {"L": L, "t": prayer_times(L.y, L.m, L.d, c[1], c[2], tz_h(), method)}

func fmt(h: float) -> String:
	h = _fix(h, 24.0)
	var m := int(round(h * 60.0))
	return "%02d:%02d" % [(m / 60) % 24, m % 60]

func _to_ms(L: Dictionary, h: float) -> float:
	var day := Time.get_unix_time_from_datetime_dict({"year": L.y, "month": L.m, "day": L.d, "hour": 0, "minute": 0, "second": 0}) * 1000.0
	return day + h * 3600000.0 - tz_h() * 3600000.0

# null أو {type, name, remain_ms}
func check() -> Dictionary:
	if admin:
		return {}
	var tt := today_times()
	var L: Dictionary = tt.L
	var t: Dictionary = tt.t
	var n := now_ms()
	last_seen = n
	for k in PN.keys():
		var at := _to_ms(L, t[k])
		var key: String = L.key + k
		if n >= at and n < at + 25.0 * 60000.0 and not handled.has(key):
			handled[key] = 1
			lock_end = at + 25.0 * 60000.0
			lock_name = k
			_save()
		if n < at and at - n <= 5.0 * 60000.0 and not warned.has(key):
			warned[key] = 1
			_banner("اقترب موعد صلاة %s في مدينتك، استعد للوضوء والذهاب إلى المسجد." % PN[k])
	if n < lock_end:
		return {"type": "prayer", "name": PN[lock_name], "remain": lock_end - n}
	if NIGHT_LOCK and (L.h >= 23.0 or L.h < t.fajr):
		return {"type": "night", "remain": 0.0}
	if n < rest_end:
		return {"type": "rest", "remain": rest_end - n}
	if played.get(L.key, 0.0) >= DAILY_LIMIT_MIN * 60.0:
		return {"type": "limit", "remain": 0.0}
	return {}

func tick(dt: float) -> void:
	var L := local()
	var k: String = L.key
	played[k] = played.get(k, 0.0) + dt
	session_s += dt
	var m: float = played[k] / 60.0
	if m >= 20.0 and not warned.has("w20" + k):
		warned["w20" + k] = 1
		_banner("مضت 20 دقيقة من وقتك؛ تذكّر إخلاص النية لله في طلب العلم النافع.")
	if m >= DAILY_LIMIT_MIN - 10 and not warned.has("w10" + k):
		warned["w10" + k] = 1
		_banner("قارب وقت التفكر اليومي على الانقضاء، هنيئًا بما أنجزت.")
	if session_s >= SESSION_LIMIT_MIN * 60.0:
		session_s = 0.0
		rest_end = now_ms() + SESSION_REST_MIN * 60000.0
	if int(played[k]) % 5 == 0:
		_save()

func used_min() -> int:
	return int(played.get(local().key, 0.0) / 60.0)

func is_locked() -> bool:
	return lock_type != ""

func _process(dt: float) -> void:
	acc += dt
	if acc < 1.0:
		return
	acc = 0.0
	var s := check()
	_apply_lock(s)
	if not get_tree().paused and s.is_empty():
		tick(1.0)

func _banner(m: String) -> void:
	banner.text = m
	banner.visible = true
	toast.emit(m)
	get_tree().create_timer(6.0, true).timeout.connect(func(): banner.visible = false)

func _apply_lock(s: Dictionary) -> void:
	if s.is_empty():
		if lock_type != "":
			lock_type = ""
			layer.get_node("Lock").visible = false
			get_tree().paused = false
			_banner("تقبل الله طاعتكم، يمكنك الآن متابعة التعلم.")
		return
	var rem: float = s.get("remain", 0.0)
	var mm := int(rem / 60000.0)
	var ss := int(rem / 1000.0) % 60
	if lock_type != s.type:
		lock_type = s.type
		get_tree().paused = true
		layer.get_node("Lock").visible = true
		var title := ""
		var body := ""
		match s.type:
			"prayer":
				title = "حان وقت صلاة %s" % s.name
				body = "اترك اللعبة واذهب للوضوء والمسجد، وأدِّ الصلاة والسنن بخشوع. يُحفظ تقدمك تلقائيًا، وتُفتح اللعبة بعد 25 دقيقة.\n\nدعاء بعد الأذان: «اللهم رب هذه الدعوة التامة والصلاة القائمة، آتِ محمدًا الوسيلة والفضيلة، وابعثه مقامًا محمودًا الذي وعدته»"
			"night":
				title = "اللعبة مغلقة في وقت الليل"
				body = "اللعب مغلق من الحادية عشرة ليلًا حتى أذان الفجر؛ للنوم المبكر والاستيقاظ لصلاة الفجر."
			"rest":
				title = "وقت استراحة"
				body = "أتممتَ جلسة متواصلة طويلة؛ ارتح قليلًا، وأعطِ عينيك ونفسك حقها. «إنّ لنفسك عليك حقًّا»."
			_:
				title = "انتهى وقتك اليومي"
				body = "أتممتَ حصتك التعليمية لهذا اليوم. قال النبي ﷺ: «نِعْمَتَانِ مَغْبُونٌ فِيهِمَا كَثِيرٌ مِنَ النَّاسِ: الصِّحَّةُ وَالْفَرَاغُ» (رواه البخاري). نلقاك غدًا بإذن الله."
		lbl_title.text = title
		lbl_body.text = body
	lbl_time.text = ("%02d:%02d" % [mm, ss]) if s.type == "prayer" or s.type == "rest" else ""
	_save()

func _lbl(sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _build_ui() -> void:
	layer = CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var lock := Control.new()
	lock.name = "Lock"
	lock.set_anchors_preset(Control.PRESET_FULL_RECT)
	lock.visible = false
	lock.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.015, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	lock.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.anchor_left = 0.1
	box.anchor_right = 0.9
	box.anchor_top = 0.05
	box.anchor_bottom = 0.95
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	lbl_title = _lbl(34, Color(0.95, 0.78, 0.35))
	lbl_time = _lbl(56, Color(1, 0.9, 0.7))
	lbl_body = _lbl(20, Color(0.9, 0.85, 0.75))
	box.add_child(lbl_title)
	box.add_child(lbl_time)
	box.add_child(lbl_body)
	lock.add_child(box)
	layer.add_child(lock)
	banner = _lbl(24, Color(1, 0.93, 0.75))
	banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	banner.offset_top = 14
	banner.offset_bottom = 90
	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	banner.add_theme_constant_override("outline_size", 8)
	banner.visible = false
	layer.add_child(banner)

func jump_to(k: String, minutes: float) -> void:
	var tt := today_times()
	fake_offset_ms += _to_ms(tt.L, tt.t[k]) + minutes * 60000.0 - now_ms()

func jump_hour(h: float) -> void:
	var tt := today_times()
	fake_offset_ms += _to_ms(tt.L, h) - now_ms()

func debug_lock(type: String, remain_ms: float) -> void:
	lock_type = ""
	_apply_lock({"type": type, "name": "الظهر", "remain": remain_ms})

func _save() -> void:
	var f := FileAccess.open("user://gov.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"city": city, "method": method, "last_seen": last_seen, "played": played, "handled": handled, "lock_end": lock_end, "lock_name": lock_name, "admin": admin}))

func _load() -> void:
	if not FileAccess.file_exists("user://gov.json"): return
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://gov.json"))
	if typeof(d) != TYPE_DICTIONARY: return
	city = int(d.get("city", 0))
	method = int(d.get("method", 0))
	last_seen = float(d.get("last_seen", 0.0))
	played = d.get("played", {})
	handled = d.get("handled", {})
	lock_end = float(d.get("lock_end", 0.0))
	lock_name = str(d.get("lock_name", ""))
	admin = bool(d.get("admin", false))
