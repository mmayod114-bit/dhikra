class_name Progress
extends CanvasLayer
## التقدم: الخبرة والمستويات والعملات والمناطق الست، مع إشعارات على طريقة Mirage. يُحفظ في user://progress.cfg

const SAVE := "user://progress.cfg"
# الاسم، مركز المنطقة (من مركز العالم)، شروط الفتح (مؤقتة حتى تُحدَّد المهام): آلات، أدلة، مستوى، ثمن
const REGIONS := [
	{"name": "المدينة", "at": Vector2(-200, -40), "kills": 0, "clues": 0, "level": 1, "price": 0},
	{"name": "مقر الرمال", "at": Vector2(170, -160), "kills": 5, "clues": 0, "level": 2, "price": 150},
	{"name": "مقر الغابة", "at": Vector2(-180, -240), "kills": 12, "clues": 1, "level": 3, "price": 300},
	{"name": "مقر الحديد", "at": Vector2(30, 280), "kills": 22, "clues": 2, "level": 5, "price": 500},
	{"name": "المرتفعات الخضراء", "at": Vector2(400, 60), "kills": 32, "clues": 3, "level": 7, "price": 750},
	{"name": "وادي الأعمدة", "at": Vector2(-420, 120), "kills": 45, "clues": 4, "level": 9, "price": 1100},
]
# جوائز المستويات (من وثيقة المهمات)
const BADGES := {1: "شريط الخبرة", 2: "كشّاف الأزقة", 3: "إشارات المراسي", 4: "حليف السوق", 5: "ختم المخطوط الأول", 6: "تدبير الذخيرة",
	7: "صدى النداء", 8: "مسالك القوافل", 9: "قارئ الظلال", 10: "ختم المخطوط الثاني", 11: "الهروب النظيف", 12: "تهدئة الشك",
	13: "أمين الديار", 14: "خفة الالتقاط", 15: "ختم المخطوط الثالث", 16: "تقدير المسافة", 17: "العبور الصامت", 18: "صاحب الكلمة",
	19: "التبديل التلقائي", 20: "ختم المخطوط الرابع", 21: "صمود الأزمات", 22: "أقواس النهر", 23: "حارس الأحياء", 24: "المخزون الاحتياطي",
	25: "ختم المخطوط الخامس", 26: "جلاء الضباب", 27: "سيد الظلال", 28: "الإنذار المبكر", 29: "الموازنة", 30: "ختم المخطوط الكامل"}
const KEYS := ["xp", "level", "coins", "kills", "clues", "open_regions", "trust", "picks", "found", "cases", "intro_seen", "wallet", "flags"]
# العملات: DRH هي coins، والمؤازرة المحلية هي trust لكل قطاع، وXP_PATH هي الخبرة (لا تُصرف)
const MONEY := {"DRH": "دراهم", "SCH_SEAL": "ختم علمي", "PROOF_DOC": "وثيقة شهادة", "HEX_VALVE": "صمام",
	"AID_SUPPLY": "إمداد", "SHADOW_THREAD": "خيط أسود"}
const GAIN := {"walker": [40, 25], "drone": [25, 15], "boss": [500, 300], "clue": [250, 90]} # خبرة، عملة

static var inst: Progress

var centre := Vector2.ZERO
var xp := 0 # داخل المستوى الحالي
var level := 1
var coins := 100
var kills := 0
var clues := 0
var open_regions: Array = [0]
var trust := [20, 0, 0, 0, 0, 0] # ثقة المنطقة 0..100
var picks: Array = [] # الاختيار التكتيكي لكل مستوى
var found: Array = [] # أدلة القضايا "c.k"
var cases := {} # قضية -> الخيار
var intro_seen := false
var wallet := {"SCH_SEAL": 0, "PROOF_DOC": 0, "HEX_VALVE": 0, "AID_SUPPLY": 0, "SHADOW_THREAD": 0}
var flags := {}
var _cards: Array = [] # إشعارات [عنوان، نص]
var _card_t := 0.0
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
		for k: String in KEYS:
			set(k, c.get_value("p", k, get(k)))
	_box = Control.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.draw.connect(_paint)
	add_child(_box)

func save() -> void:
	var c := ConfigFile.new()
	for k: String in KEYS:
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

# مزايا الاختيار التكتيكي: المعرّف → الوصف
const PERKS := {"shadow": "الظل: يبطؤ انكشافك 8%", "cool": "التبريد: أسلحتك تبرد أسرع 10%", "power": "البأس: ضرر أعلى 7%",
	"hide": "المخبأ: صبر أطول على التفتيش 20%", "mend": "الترميم: يتعافى الدرع أسرع 20%", "insight": "البصيرة: خبرة التخفي +15%"}

func perk(id: String) -> int:
	return picks.count(id)

func xp_mult() -> float:
	return 1.0 + 0.15 * perk("insight")

func pending() -> int:
	return level - 1 - picks.size()

## خياران للمستوى التالي المنتظر
func offer() -> Array:
	var keys := PERKS.keys()
	var i := picks.size() * 2
	return [keys[i % keys.size()], keys[(i + 1 + picks.size() / 3) % keys.size()]]

func pick(id: String) -> void:
	if pending() > 0:
		picks.append(id)
		save()

func trust_of(i: int) -> int:
	return trust[i]

func have(cur: String) -> int:
	return coins if cur == "DRH" else int(wallet.get(cur, 0))

func earn(cur: String, n := 1) -> void:
	if cur == "DRH":
		coins += n
	else:
		wallet[cur] = have(cur) + n
	toast("+%d %s" % [n, MONEY[cur]], "رصيدك %d" % have(cur))
	save()

func can(cost: Dictionary) -> bool:
	return cost.keys().all(func(k): return have(k) >= int(cost[k]))

func pay(cost: Dictionary) -> bool:
	if not can(cost):
		return false
	for k: String in cost:
		if k == "DRH":
			coins -= int(cost[k])
		else:
			wallet[k] = have(k) - int(cost[k])
	save()
	return true

static func cost_text(cost: Dictionary) -> String:
	return " + ".join(cost.keys().map(func(k): return "%d %s" % [cost[k], MONEY[k]]))

## تراكم خيوط الاستخبارات بلا وثائق يثير شك الحلفاء
func suspect() -> bool:
	return have("SHADOW_THREAD") > have("PROOF_DOC") + 2

func wallet_line() -> String:
	return "  •  ".join(MONEY.keys().map(func(k): return "%s %d" % [MONEY[k], have(k)]))

func trust_add(i: int, v: int) -> void:
	if v > 0 and suspect() and Factions.LIST[i]["good"]:
		v = v / 2
		toast("شك الحلفاء", "وازن الخيوط السوداء بوثائق")
	trust[i] = clampi(int(trust[i]) + v, 0, 100)
	save()

func found_clue(c: int, k: int) -> bool:
	return found.has("%d.%d" % [c, k])

func add_clue(c: int, k: int) -> void:
	found.append("%d.%d" % [c, k])
	event("clue")
	earn("PROOF_DOC")

func toast(title: String, text: String) -> void:
	if _cards.size() < 4 and not _cards.any(func(c): return c[0] == title):
		_cards.append([title, text])

func event(kind: String) -> void:
	if kind == "clue":
		clues += 1
	else:
		kills += 1
	var g: Array = GAIN.get(kind, GAIN["walker"])
	add(g[0], g[1])

## ثقة المدينة تخصم من ثمن الفتح حتى 25%
func price(i: int) -> int:
	return int(REGIONS[i]["price"] * (1.0 - 0.0025 * trust[0]))

## ما ينقص لفتح المنطقة؛ فارغ = يمكن شراؤها
func missing(i: int) -> String:
	var r: Dictionary = REGIONS[i]
	if kills < r["kills"]:
		return "عطّل %d آلة (%d/%d)" % [r["kills"], kills, r["kills"]]
	if clues < r["clues"]:
		return "اجمع %d أدلة (%d/%d)" % [r["clues"], clues, r["clues"]]
	if level < r["level"]:
		return "بلوغ المستوى %d" % r["level"]
	if coins < price(i):
		return "تحتاج %d عملة" % price(i)
	return ""

func buy(i: int) -> bool:
	if open_regions.has(i) or missing(i) != "":
		return false
	coins -= price(i)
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
	if not _cards.is_empty():
		_card_t += dt
		if _card_t > 3.2:
			_cards.pop_front()
			_card_t = 0.0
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
	if not _cards.is_empty(): # بطاقة تنزلق من اليمين بحافة ذهبية
		var slide := ease(clampf(minf(_card_t * 4.0, (3.2 - _card_t) * 4.0), 0.0, 1.0), 0.4)
		var x := w - 320.0 * slide
		Hud.panel(_box, Rect2(x, 150, 300, 68), 0.95 * slide)
		_box.draw_rect(Rect2(x + 292, 158, 4, 52), Color(1.0, 0.78, 0.3, slide))
		Hud.text(_box, f, Vector2(x + 12, 178), _cards[0][0], 272, 19, Color(1.0, 0.85, 0.42, slide))
		Hud.text(_box, f, Vector2(x + 12, 204), _cards[0][1], 272, 14, Color(1, 0.95, 0.85, slide))
