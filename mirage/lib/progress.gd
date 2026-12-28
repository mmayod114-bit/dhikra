class_name Progress
extends CanvasLayer
## التقدم: الخبرة والمستويات والعملات والمناطق الست، مع إشعارات على طريقة Mirage. يُحفظ في user://progress.cfg

const SAVE := "user://progress.cfg"
# الاسم، مركز المنطقة (من مركز العالم)، شروط الفتح (مؤقتة حتى تُحدَّد المهام): آلات، أدلة، مستوى، ثمن
const REGIONS := [
	{"name": "المدينة", "at": Vector2(-200, -40), "kills": 0, "clues": 0, "level": 1, "price": 0},
	{"name": "رمال الشرق", "at": Vector2(220, -130), "kills": 5, "clues": 0, "level": 2, "price": 150},
	{"name": "غابة الشمال", "at": Vector2(-190, -300), "kills": 12, "clues": 1, "level": 3, "price": 300},
	{"name": "حصن الحديد", "at": Vector2(40, 280), "kills": 22, "clues": 2, "level": 5, "price": 500},
	{"name": "الغرب العالي", "at": Vector2(-360, 190), "kills": 32, "clues": 3, "level": 7, "price": 750},
	{"name": "تخوم المجمّع", "at": Vector2(180, -420), "kills": 45, "clues": 4, "level": 9, "price": 1100},
]
# جوائز المستويات (من وثيقة المهمات)
const BADGES := {1: "شريط الخبرة", 2: "كشّاف الأزقة", 3: "إشارات المراسي", 4: "حليف السوق", 5: "ختم المخطوط الأول", 6: "تدبير الذخيرة",
	7: "صدى النداء", 8: "مسالك القوافل", 9: "قارئ الظلال", 10: "ختم المخطوط الثاني", 11: "الهروب النظيف", 12: "تهدئة الشك",
	13: "أمين الديار", 14: "خفة الالتقاط", 15: "ختم المخطوط الثالث", 16: "تقدير المسافة", 17: "العبور الصامت", 18: "صاحب الكلمة",
	19: "التبديل التلقائي", 20: "ختم المخطوط الرابع", 21: "صمود الأزمات", 22: "أقواس النهر", 23: "حارس الأحياء", 24: "المخزون الاحتياطي",
	25: "ختم المخطوط الخامس", 26: "جلاء الضباب", 27: "سيد الظلال", 28: "الإنذار المبكر", 29: "الموازنة", 30: "ختم المخطوط الكامل"}
const GAIN := {"walker": [40, 25], "drone": [25, 15], "boss": [500, 300], "clue": [250, 90]} # خبرة، عملة

static var inst: Progress

var xp := 0 # داخل المستوى الحالي
var level := 1
var coins := 100
var kills := 0
var clues := 0
var open_regions: Array = [0]
var _box: Control
var _xp_show := 0
var _xp_t := 0.0
var _banner := ""
var _banner_t := 0.0

func _ready() -> void:
	inst = self
	layer = 30 # تحت الخريطة كي لا تزاحمها الإشعارات
	var c := ConfigFile.new()
	if c.load(SAVE) == OK:
		for k: String in ["xp", "level", "coins", "kills", "clues", "open_regions"]:
			set(k, c.get_value("p", k, get(k)))
	_box = Control.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.draw.connect(_paint)
	add_child(_box)

func save() -> void:
	var c := ConfigFile.new()
	for k: String in ["xp", "level", "coins", "kills", "clues", "open_regions"]:
		c.set_value("p", k, get(k))
	c.save(SAVE)

static func need(l: int) -> int:
	return 100 + l * 60

func add(x: int, money: int) -> void:
	coins += money
	xp += x
	_xp_show = (_xp_show if _xp_t > 0.0 else 0) + x # تجميع بدل تكديس الإشعارات
	_xp_t = 2.0
	var ups := 0
	while level < 30 and xp >= need(level):
		xp -= need(level)
		level += 1
		ups += 1
	if ups > 0:
		_banner = "المستوى %d — %s  (+%d نقطة قدرة)" % [level, BADGES[level], ups]
		_banner_t = 4.0
	save()

func event(kind: String) -> void:
	if kind == "clue":
		clues += 1
	else:
		kills += 1
	var g: Array = GAIN.get(kind, GAIN["walker"])
	add(g[0], g[1])

## ما ينقص لفتح المنطقة؛ فارغ = يمكن شراؤها
func missing(i: int) -> String:
	var r: Dictionary = REGIONS[i]
	if kills < r["kills"]:
		return "عطّل %d آلة (%d/%d)" % [r["kills"], kills, r["kills"]]
	if clues < r["clues"]:
		return "اجمع %d أدلة (%d/%d)" % [r["clues"], clues, r["clues"]]
	if level < r["level"]:
		return "بلوغ المستوى %d" % r["level"]
	if coins < r["price"]:
		return "تحتاج %d عملة" % r["price"]
	return ""

func buy(i: int) -> bool:
	if open_regions.has(i) or missing(i) != "":
		return false
	coins -= REGIONS[i]["price"]
	open_regions.append(i)
	add(150, 0)
	return true

static func region_of(p: Vector2) -> int:
	var best := 0
	for i in REGIONS.size():
		if p.distance_squared_to(REGIONS[i]["at"]) < p.distance_squared_to(REGIONS[best]["at"]):
			best = i
	return best

func _process(dt: float) -> void:
	_xp_t -= dt
	_banner_t -= dt
	_box.queue_redraw()

func _paint() -> void:
	var f: Font = load("res://font.ttf")
	var w := _box.size.x
	if _xp_t > 0.0:
		var a := clampf(_xp_t * 2.0, 0.0, 1.0)
		Hud.text(_box, f, Vector2(w - 330, 124 - (2.0 - _xp_t) * 10.0), "+%d XP" % _xp_show, 300, 22, Color(1.0, 0.82, 0.35, a))
		_box.draw_rect(Rect2(w - 230, 132, 200, 4), Color(0, 0, 0, 0.5 * a))
		_box.draw_rect(Rect2(w - 230, 132, 200.0 * xp / need(level), 4), Color(1.0, 0.78, 0.3, a))
	if _banner_t > 0.0:
		var a := minf(1.0, minf((4.0 - _banner_t) * 3.0, _banner_t * 2.0))
		var bw := 520.0 * ease(minf(1.0, (4.0 - _banner_t) * 2.0), 0.3)
		Hud.panel(_box, Rect2(w * 0.5 - bw * 0.5, 74, bw, 54), 0.95 * a)
		Hud.text(_box, f, Vector2(w * 0.5 - 260, 108), _banner, 520, 20, Color(1.0, 0.9, 0.6, a), HORIZONTAL_ALIGNMENT_CENTER)
		for k in 26: # غبار ذهبي
			var t := fmod((4.0 - _banner_t) * 0.6 + k * 0.137, 1.0)
			_box.draw_circle(Vector2(w * 0.5 + (fmod(k * 0.618, 1.0) - 0.5) * bw, 128 + t * 40.0), 2.0, Color(1.0, 0.8, 0.35, a * (1.0 - t)))
