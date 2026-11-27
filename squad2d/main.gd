extends Node2D
# فرقة التفكيك: مركبات مدرّعة فقط (بلا كائنات حيّة). حملة من 12 مرحلة وزعماء، وتعاون عبر Hotspot.
const W := 1600.0
const H := 900.0
const WEAP := {
	"carbine": {"n": "مدفع خفيف", "d": 18.0, "r": 0.12, "s": 0.05, "m": 30, "rl": 1.3, "c": 0, "b": 1},
	"smg": {"n": "رشاش", "d": 11.0, "r": 0.065, "s": 0.12, "m": 40, "rl": 1.2, "c": 400, "b": 2},
	"rifle": {"n": "مدفع بعيد", "d": 75.0, "r": 0.85, "s": 0.008, "m": 5, "rl": 1.9, "c": 700, "b": 3},
	"shotgun": {"n": "شوزن", "d": 14.0, "r": 0.7, "s": 0.03, "m": 8, "rl": 1.6, "c": 500, "b": 2},
	"rocket": {"n": "صاروخ", "d": 80.0, "r": 1.2, "s": 0.02, "m": 4, "rl": 2.2, "c": 900, "b": 3},
	"cannon": {"n": "مدفع ثقيل", "d": 90.0, "r": 1.1, "s": 0.03, "m": 999, "rl": 0.1, "c": 0, "b": 1},
	"flame": {"n": "قاذف لهب", "d": 6.0, "r": 0.05, "s": 0.18, "m": 60, "rl": 1.8, "c": 800, "b": 4, "v": 520.0, "life": 0.35, "snd": "flame", "col": Color(1.0, 0.55, 0.15)},
	"minigun": {"n": "رشاش دوّار", "d": 9.0, "r": 0.04, "s": 0.09, "m": 120, "rl": 2.4, "c": 1100, "b": 5, "snd": "mini"},
	"laser": {"n": "ليزر", "d": 30.0, "r": 0.3, "s": 0.0, "m": 14, "rl": 1.6, "c": 1300, "b": 6, "v": 1700.0, "snd": "laser", "col": Color(0.4, 1.0, 0.9)},
	"rail": {"n": "مدفع مغناطيسي", "d": 160.0, "r": 1.6, "s": 0.0, "m": 3, "rl": 2.6, "c": 1800, "b": 7, "v": 2200.0, "life": 1.0, "snd": "rail", "col": Color(0.8, 0.6, 1.0)},
	"mortar": {"n": "هاون", "d": 100.0, "r": 1.5, "s": 0.04, "m": 4, "rl": 2.4, "c": 1500, "b": 8, "v": 420.0, "life": 1.1, "x": 130.0, "snd": "mortar", "col": Color(1.0, 0.8, 0.3)}}
const TP := {"blue": [306, 110, 170], "green": [276, 133, 170], "sand": [275, 117, 170], "red": [276, 123, 170], "dark": [292, 117, 170], "grey": [280, 120, 170], "twin": [217, 149, 170], "gold": [209, 130, 170]}
const WL := ["carbine", "smg", "shotgun", "rifle", "rocket", "flame", "minigun", "laser", "rail", "mortar"]
const WSK := [["الأصلي", Color(0.4, 0.9, 1.0), Color(1.0, 0.85, 0.3), 0], ["الذهبي", Color(1.0, 0.85, 0.3), Color(1.0, 0.8, 0.2), 300], ["الناري", Color(1.0, 0.5, 0.15), Color(1.0, 0.35, 0.1), 400], ["الزمردي", Color(0.4, 1.0, 0.55), Color(0.2, 0.9, 0.45), 400], ["البنفسجي", Color(0.8, 0.5, 1.0), Color(0.7, 0.35, 1.0), 500], ["الجليدي", Color(0.8, 0.95, 1.0), Color(0.6, 0.9, 1.0), 500]]
const RANKS := ["جندي", "رقيب", "ملازم", "نقيب", "رائد", "عقيد", "عميد", "قائد أعلى"]
const NA := ["نمر", "صقر", "ذئب", "أسد", "فهد", "عقاب", "نسر", "رعد", "درع", "حصن"]
const NB := ["الصحراء", "الفولاذ", "الرعد", "الغبار", "الشمال", "الجنوب", "الحديد", "العاصفة", "الواحة", "الليل"]
const TIPS := ["الألغام تحمي ظهرك", "حالف القرى في الاستكشاف", "طوّر سلاحك من الترسانة", "الدخان يخفيك عن الأعداء", "اجمع الصناديق لعملات إضافية", "الزعيم يستدعي تعزيزات"]
const SITES := [Vector2(1330, 170), Vector2(1330, 730)]
const MAPS := [
	{"n": "الواحة", "t": ["tileSand1", "tileSand2"], "tint": Color(1.0, 0.98, 0.9), "wall": Color(0.55, 0.42, 0.30),
	 "w": [[300, 200, 20, 300], [300, 620, 300, 20], [700, 120, 20, 330], [700, 560, 20, 220], [1000, 260, 300, 20], [1180, 260, 20, 280], [1000, 640, 300, 20], [480, 400, 120, 20], [880, 420, 100, 20], [1450, 420, 20, 60], [520, 300, 56, 56], [900, 640, 56, 56], [1100, 440, 56, 56]]},
	{"n": "المستودع", "t": ["tileSand1", "tileSand2"], "tint": Color(0.72, 0.78, 0.85), "wall": Color(0.32, 0.36, 0.40),
	 "w": [[250, 150, 200, 20], [250, 730, 200, 20], [550, 200, 20, 200], [550, 500, 20, 200], [850, 300, 20, 300], [850, 120, 250, 20], [850, 760, 250, 20], [1100, 350, 20, 200], [1100, 300, 140, 20], [1100, 580, 140, 20], [380, 430, 100, 40], [700, 430, 80, 40], [620, 420, 56, 56], [1250, 440, 56, 56]]},
	{"n": "الحيّ", "t": ["tileGrass1", "tileGrass2"], "tint": Color(0.95, 0.9, 0.8), "wall": Color(0.45, 0.30, 0.24),
	 "w": [[200, 300, 350, 20], [200, 580, 350, 20], [650, 100, 20, 250], [650, 550, 20, 250], [650, 420, 200, 20], [950, 200, 20, 220], [950, 500, 20, 220], [1100, 420, 250, 20], [1200, 100, 20, 160], [1200, 640, 20, 160], [400, 430, 40, 40], [800, 600, 56, 56], [1050, 300, 56, 56]]}]
# نوع المهمة: plant زرع، destroy تدمير، survive صمود، boss زعيم
const LEVELS := [
	{"n": "أول الدرب", "map": 0, "type": "plant", "en": ["patrol", "patrol", "patrol"], "boss": -1, "t": 80, "m": 0.9},
	{"n": "مواقع المدفعية", "map": 1, "type": "destroy", "en": ["turret", "turret", "turret", "patrol", "drone"], "boss": -1, "t": 90, "m": 1.0},
	{"n": "الصمود الأول", "map": 2, "type": "survive", "en": ["patrol", "flank"], "boss": -1, "t": 60, "m": 1.0},
	{"n": "الزعيم: حارس الواحة", "map": 0, "type": "boss", "en": ["patrol", "patrol"], "boss": 0, "t": 120, "m": 1.0},
	{"n": "اقتحام المستودع", "dark": true, "map": 1, "type": "plant", "en": ["patrol", "sniper", "heavy"], "boss": -1, "t": 80, "m": 1.1},
	{"n": "خط الدفاع", "map": 2, "type": "destroy", "en": ["turret", "turret", "heavy", "sniper"], "boss": -1, "t": 90, "m": 1.15},
	{"n": "الصمود الثاني", "map": 0, "type": "survive", "en": ["flank", "heavy", "orb", "drone"], "boss": -1, "t": 75, "m": 1.2},
	{"n": "الزعيم: المدمّرة", "map": 1, "type": "boss", "en": ["sniper", "flank"], "boss": 1, "t": 130, "m": 1.2},
	{"n": "عملية الحيّ", "dark": true, "map": 2, "type": "plant", "en": ["heavy", "sniper", "flank", "patrol", "hexer"], "boss": -1, "t": 85, "m": 1.3},
	{"n": "قلعة الأبراج", "map": 1, "type": "destroy", "en": ["turret", "turret", "turret", "turret", "heavy", "flank", "hexer", "drone"], "boss": -1, "t": 100, "m": 1.35},
	{"n": "الصمود الأخير", "map": 0, "type": "survive", "en": ["heavy", "sniper", "flank", "orb", "hexer"], "boss": -1, "t": 90, "m": 1.4},
	{"n": "الزعيم: الحارس الأكبر", "map": 2, "type": "boss", "en": ["heavy", "heavy", "turret"], "boss": 2, "t": 150, "m": 1.5},
	{"n": "خريطتي", "map": 0, "type": "destroy", "en": [], "boss": -1, "t": 150, "m": 1.0},
	{"n": "بقاء لا نهائي", "map": 2, "type": "survive", "en": ["patrol", "flank"], "boss": -1, "t": 99999, "m": 1.0},
	{"n": "المغامرة الكبرى", "map": 0, "type": "explore", "en": [], "boss": -1, "t": 99999, "m": 1.0}]
const BOSS := [{"n": "حارس الواحة", "hp": 700.0, "c": "red"}, {"n": "المدمّرة", "hp": 800.0, "c": "dark"}, {"n": "الحارس الأكبر", "hp": 1500.0, "c": "green"}]
const MIS_N := {"plant": "ازرع القنبلة", "destroy": "دمّر كل الأهداف", "survive": "اصمد حتى النهاية", "boss": "اهزم الزعيم", "explore": "استكشف عالمًا لا ينتهي"}
const GC := 40.0
const SK_C := ["blue", "green", "sand", "red", "dark", "grey", "twin", "gold"]
const SK_N := ["الأزرق", "الأخضر", "الرملي", "الأحمر", "الداكن", "الرمادي", "التوأم", "الذهبي"]
# [صحة, سرعة, ضرر, تلقيم, سعر, وصف]
const TK := [[1.0, 1.0, 1.0, 1.0, 0, "متوازنة"], [1.15, 0.95, 1.0, 1.0, 150, "متينة"], [0.9, 1.18, 1.0, 1.0, 150, "سريعة"], [1.0, 1.0, 1.2, 1.0, 250, "ضرر عالٍ"], [1.3, 0.9, 1.0, 1.0, 350, "درع ثقيل"], [1.0, 1.06, 1.1, 0.85, 500, "تلقيم سريع"], [1.3, 0.88, 1.3, 1.0, 800, "مدفع مزدوج"], [1.5, 1.0, 1.35, 0.85, 1500, "الأسطورة"]]
const VB := [["المصنع", "دخل أعلى"], ["المخزن", "سعة التخزين"], ["الثكنة", "روبوتات حليفة"], ["المولّد", "تبريد أسرع"], ["الورشة", "درع إضافي"]]
const UV := {"op": [0.5, 1], "patrol": [0.52, 1], "flank": [0.45, 2], "sniper": [0.52, 3], "heavy": [0.72, 1], "turret": [0.6, 1], "boss": [1.5, 1], "drone": [0.4, 1], "orb": [0.4, 1], "hexer": [0.7, 1]}
const SPD := {"op": 190.0, "patrol": 180.0, "flank": 250.0, "sniper": 165.0, "heavy": 130.0, "turret": 0.0, "boss": 85.0, "drone": 230.0, "orb": 150.0, "hexer": 95.0}
const EC := {"patrol": "red", "flank": "sand", "sniper": "dark", "heavy": "green", "turret": "dark"}
const PORT := 7777
const DF_N := ["سهل", "عادي", "صعب", "كابوس"]
const DF_HP := [0.7, 1.0, 1.4, 2.0]
const DF_D := [0.6, 1.0, 1.3, 1.7]
const DF_CD := [1.4, 1.0, 0.8, 0.62]
const DF_R := [0.8, 1.0, 1.5, 2.5]
var diff := 1
var tut_t := 0.0
var tut_i := 0
const TUT := [[1.5, "اسحب بإصبعك الأيسر للتحرك"], [7.0, "اسحب باليمين للتصويب وإطلاق النار"], [14.0, "اذهب للدائرة الصفراء واضغط «زرع/فك» مطولًا"], [26.0, "زر «ركوب» يركّب الدبابة الكبيرة القريبة"], [38.0, "القدرات على اليمين: إصلاح، درع، EMP، ترجيع"]]
var dnums: Array = []
var tracks: Array = []
var streak := 0
var streak_t := 0.0
var ab_cd := [0.0, 0.0, 0.0, 0.0]
var hist: Array = []
var hist_t := 0.0
var pulse := -1.0
var pulse_cd := 1.0
var rewind_fx := 0.0
var shield_t := 0.0
var repair_t := 0.0
var emp_fx := 0.0
var ch := {}
const AB_N := ["إصلاح", "درع", "EMP", "ترجيع"]
const AB_CD := [15.0, 20.0, 25.0, 30.0]
var up := [0, 0, 0]
var tk_owned := [0]
var vil := [0, 0, 0, 0, 0]
var vil_t := 0.0
var mines: Array = []
var dusts: Array = []
var best_end := 0
var best_ring := 0
var ram_cd := 0.0
var inf := false
var chunks := {}
var ck_cur := Vector2i(99999, 99999)
var ex_seed := 0
var ex_ring := 0
var ev_t := 40.0
var storm_t := 0.0
const CS := 900.0
const BIO := ["صحراء", "خرائب", "ليل", "جليد", "نيون", "بازلت"]
const BTINT := [Color(1, 1, 1), Color(1, 1, 1), Color(1, 1, 1), Color(0.7, 0.9, 1.3), Color(1.2, 0.6, 1.3), Color(0.6, 0.5, 0.55)]
var endless_t := 0.0
const UP_N := ["المحرك (سرعة)", "الدرع (+20 صحة)", "التلقيم (سرعة نار)"]
const SALT := "sq2#k9x"

var walls: Array = []
var mp := 0
var lv := 0
var ltype := "plant"
var blocked := {}
var ents: Array = []
var bullets: Array = []
var smokes: Array = []
var flashes: Array = []
var blasts: Array = []
var planes: Array = []
var vehs: Array = []
var bomb = null
var pickups: Array = []
var player: Dictionary = {}
var state := "title"
const NL := 12
var ed_walls := {}
var ed_en := {}
var ed_tool := "wall"
var st_t := 0.0
var round_t := 0.0
var credits := 600
var owned := ["carbine"]
var gad := {"flash": 2, "smoke": 1, "air": 0, "mine": 1}
var armor := false
var dmg_up := false
var skin := 0
var unlocked := 1
var stars := []
var ui_scale := 1.0
var msg := ""
var msg_t := 0.0
var font: Font
var ui: Control
var cam: Camera2D
var snd := {}
var tex := {}
var sbx := {}
var joy_id := -1
var joy_o := Vector2.ZERO
var mv := Vector2.ZERO
var aim_id := -1
var aim_o := Vector2.ZERO
var aim_v := Vector2.ZERO
var fire_held := false
var fire_id := -1
var held_act := false
var act_id := -1
var btns := {}
var menu_rects := []
var shop_rects := []
var settings_open := false
var pname := ""
var wup := {}
var wsel := "carbine"
var wsk := 0
var wsk_own := [0]
var vol := 1.0
var vib := true
var aimline := true
var typing := false
var eng_t := 0.0
var tt := 0.0
var shake := 0.0
var last_v := 0.0
var spawn_t := 0.0
var summon_t := 0.0
var testing := false
var test_level := 0
var net := 0
var net_wait := ""
var remote_c := {"mv": Vector2.ZERO, "aim": Vector2.ZERO, "fire": false, "act": false}
var remote_on := false
var snap_t := 0.0
var send_t := 0.0
var udp: PacketPeerUDP
var bc_t := 0.0
var join_t := 0.0
var join_ip := ""
var joined := false
var net_log := 0
var args := []

func _ready() -> void:
	args = OS.get_cmdline_user_args()
	testing = "--test" in args
	font = load("res://font.ttf")
	for n in ["t_blue","t_red","t_sand","t_green","t_dark","t_grey","t_twin","t_gold","coin","health","ammo","rock","rock2","palm","bunker"]:
		art[n] = load("res://art/%s.webp" % n)
	for n in ["blue","green","sand","red","dark","grey","twin","gold"]:
		art["h_" + n] = load("res://art/h_%s.webp" % n)
		art["u_" + n] = load("res://art/u_%s.webp" % n)
	for n in ["menu_bg","map0","map1","map2"]:
		art[n] = load("res://art/%s.jpg" % n)
	for c in ["blue", "green", "red", "yellow", "grey"]:
		var col: Color = {"blue": Color(0.16, 0.36, 0.7), "green": Color(0.14, 0.55, 0.3), "red": Color(0.7, 0.18, 0.18), "yellow": Color(0.78, 0.6, 0.12), "grey": Color(0.35, 0.38, 0.43)}[c]
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = col.lightened(0.35)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(14)
		sb.shadow_size = 5
		sb.shadow_color = Color(0, 0, 0, 0.4)
		sb.shadow_offset = Vector2(0, 3)
		sbx[c] = sb
	for k in ["shot", "beep", "boom", "hit", "ok", "click"]:
		snd[k] = _wav({"shot": 160, "beep": 1400, "boom": 55, "hit": 500, "ok": 900, "click": 700}[k], {"shot": 0.1, "beep": 0.07, "boom": 0.9, "hit": 0.08, "ok": 0.25, "click": 0.04}[k], {"shot": 0.85, "beep": 0.0, "boom": 0.7, "hit": 0.4, "ok": 0.0, "click": 0.3}[k])
	snd["shot"] = _sw(520, 70, 0.16, 0.55)
	snd["hit"] = _sw(300, 110, 0.1, 0.5)
	snd["ok"] = _sw(520, 1040, 0.28, 0.0)
	snd["click"] = _sw(1100, 800, 0.04, 0.0)
	snd["emp"] = _sw(200, 1400, 0.45, 0.15)
	snd["rewind"] = _sw(1200, 150, 0.5, 0.1)
	snd["shield"] = _sw(400, 800, 0.35, 0.0)
	snd["repair"] = _sw(600, 900, 0.3, 0.0)
	snd["pick"] = _sw(700, 1100, 0.12, 0.0)
	snd["streak"] = _sw(800, 1300, 0.25, 0.0)
	snd["smg"] = _mixw([[900, 300, 0, 0.06, 0.5, 0.8, 0.0], [200, 120, 0, 0.05, 0.2, 0.5, 0.0]], 0.07)
	snd["rifle"] = _mixw([[2200, 200, 0, 0.05, 0.7, 0.9, 0.0], [140, 60, 0, 0.3, 0.1, 0.8, 0.0], [0, 0, 0.02, 0.4, 1.0, 0.35, 0.08]], 0.42)
	snd["shotgun"] = _mixw([[0, 0, 0, 0.25, 1.0, 0.9, 0.25], [90, 40, 0, 0.2, 0.0, 0.8, 0.0]], 0.28)
	snd["rocket"] = _mixw([[0, 0, 0, 0.6, 1.0, 0.6, 0.12], [300, 90, 0, 0.5, 0.1, 0.5, 0.0]], 0.6)
	snd["cannon"] = _mixw([[110, 35, 0, 0.5, 0.2, 1.0, 0.0], [0, 0, 0, 0.35, 1.0, 0.6, 0.1]], 0.52)
	snd["flame"] = _mixw([[0, 0, 0, 0.22, 1.0, 0.7, 0.35]], 0.22)
	snd["mini"] = _mixw([[700, 250, 0, 0.04, 0.6, 0.8, 0.0], [120, 80, 0, 0.04, 0.2, 0.6, 0.0]], 0.05)
	snd["laser"] = _mixw([[2400, 500, 0, 0.22, 0.0, 0.7, 0.0], [1200, 250, 0, 0.22, 0.1, 0.4, 0.0]], 0.22)
	snd["rail"] = _mixw([[90, 30, 0, 0.45, 0.0, 1.0, 0.0], [3000, 800, 0, 0.15, 0.3, 0.5, 0.0], [0, 0, 0, 0.3, 1.0, 0.5, 0.2]], 0.48)
	snd["mortar"] = _mixw([[70, 28, 0, 0.4, 0.2, 1.0, 0.0], [0, 0, 0, 0.2, 1.0, 0.5, 0.06]], 0.42)
	snd["boom"] = _mixw([[60, 22, 0, 0.9, 0.3, 1.0, 0.0], [0, 0, 0, 0.8, 1.0, 0.8, 0.05]], 0.9)
	snd["reload"] = _mixw([[1800, 1200, 0, 0.03, 0.4, 0.7, 0.0], [900, 700, 0.18, 0.22, 0.4, 0.7, 0.0]], 0.25)
	snd["empty"] = _mixw([[600, 400, 0, 0.03, 0.5, 0.6, 0.0]], 0.04)
	snd["engine"] = _mixw([[55, 48, 0, 0.3, 0.3, 0.7, 0.0], [0, 0, 0, 0.3, 1.0, 0.3, 0.03]], 0.3)
	snd["coin"] = _mixw([[1500, 1900, 0, 0.1, 0.0, 0.6, 0.0], [2300, 2300, 0.07, 0.2, 0.0, 0.5, 0.0]], 0.2)
	snd["crate"] = _mixw([[120, 60, 0, 0.12, 0.3, 0.9, 0.0], [0, 0, 0.05, 0.2, 1.0, 0.4, 0.3]], 0.22)
	snd["ally"] = _mixw([[400, 900, 0, 0.4, 0.0, 0.7, 0.0], [800, 1800, 0.1, 0.4, 0.0, 0.3, 0.0]], 0.42)
	snd["warn"] = _mixw([[900, 900, 0, 0.12, 0.0, 0.6, 0.0], [900, 900, 0.2, 0.32, 0.0, 0.6, 0.0]], 0.35)
	snd["wind"] = _mixw([[0, 0, 0, 1.2, 1.0, 0.5, 0.04]], 1.2)
	snd["thud"] = _mixw([[100, 45, 0, 0.15, 0.3, 1.0, 0.0], [0, 0, 0, 0.1, 1.0, 0.4, 0.2]], 0.18)
	snd["buy"] = _mixw([[900, 1400, 0, 0.12, 0.0, 0.6, 0.0], [1400, 1800, 0.1, 0.25, 0.0, 0.5, 0.0]], 0.26)
	snd["err"] = _mixw([[220, 160, 0, 0.18, 0.1, 0.7, 0.0]], 0.2)
	snd["upg"] = _mixw([[500, 1500, 0, 0.35, 0.0, 0.6, 0.0], [0, 0, 0.25, 0.4, 1.0, 0.2, 0.5]], 0.4)
	snd["open"] = _mixw([[300, 600, 0, 0.1, 0.1, 0.5, 0.0]], 0.1)
	bg = Node2D.new()
	bg.show_behind_parent = true
	bg.draw.connect(func(): _ground_static(bg, bg_i))
	add_child(bg)
	cam = Camera2D.new()
	cam.zoom = Vector2(1.1, 1.1)
	add_child(cam)
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_ui_draw)
	cl.add_child(ui)
	stars.resize(LEVELS.size())
	stars.fill(0)
	_load_cfg()
	if pname == "":
		pname = NA[randi() % NA.size()] + " " + NB[randi() % NB.size()]
	_apply_vol()
	_ed_load()
	multiplayer.peer_connected.connect(_peer_in)
	multiplayer.peer_disconnected.connect(_peer_out)
	multiplayer.connected_to_server.connect(func(): joined = true; say("اتصلت بالمضيف", 2.0))
	var li := args.find("--level")
	if li >= 0:
		test_level = int(args[li + 1])
	if "--host" in args:
		_host()
	var ji := args.find("--join")
	if ji >= 0:
		join_ip = args[ji + 1]
	if "--seed" in args:
		ed_walls = {Vector2i(10, 8): 1, Vector2i(10, 9): 1, Vector2i(12, 8): 2}
		ed_en = {Vector2i(30, 10): "patrol", Vector2i(28, 5): "turret", Vector2i(32, 15): "heavy", Vector2i(14, 10): "drone", Vector2i(16, 14): "orb", Vector2i(18, 6): "hexer"}
	var sti := args.find("--state")
	if sti >= 0:
		state = args[sti + 1]
		_load_map()
		return
	if testing and net == 0:
		credits = 900
		_start_level(test_level)
	_load_map()
	if join_ip != "":
		await get_tree().create_timer(0.5).timeout
		_join(join_ip)

func _load_cfg() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://sq2.cfg") != OK:
		return
	ui_scale = cf.get_value("s", "scale", 1.0)
	unlocked = cf.get_value("s", "unlocked", 1)
	stars = cf.get_value("s", "stars", stars)
	credits = cf.get_value("s", "credits", 600)
	owned = cf.get_value("s", "owned", ["carbine"])
	skin = cf.get_value("s", "skin", 0)
	dmg_up = cf.get_value("s", "dmg", false)
	diff = cf.get_value("s", "diff", 1)
	up = cf.get_value("s", "up", [0, 0, 0])
	tk_owned = cf.get_value("s", "tk", [0])
	vil = cf.get_value("s", "vil", [0, 0, 0, 0, 0])
	vil_t = cf.get_value("s", "vilt", 0.0)
	best_end = cf.get_value("s", "best", 0)
	best_ring = cf.get_value("s", "bring", 0)
	pname = cf.get_value("s", "pname", "")
	wup = cf.get_value("s", "wup", {})
	wsel = cf.get_value("s", "wsel", "carbine")
	wsk = cf.get_value("s", "wsk", 0)
	wsk_own = cf.get_value("s", "wskown", [0])
	vol = cf.get_value("s", "vol", 1.0)
	vib = cf.get_value("s", "vib", true)
	aimline = cf.get_value("s", "aim", true)
	if cf.get_value("s", "sig", "") != _sig():
		credits = 600
		unlocked = 1
		owned = ["carbine"]
		up = [0, 0, 0]
		tk_owned = [0]
		wup = {}
		wsk_own = [0]
		wsk = 0
		vil = [0, 0, 0, 0, 0]
		vil_t = Time.get_unix_time_from_system()
		skin = 0
		best_end = 0
		stars.fill(0)
		dmg_up = false
		armor = false
		say("تم رصد تعديل على ملف الحفظ — أُعيد الضبط", 4.0)
	armor = cf.get_value("s", "armor", false)

func _sig() -> String:
	return (str(credits) + "|" + str(unlocked) + "|" + str(owned) + "|" + str(up) + "|" + str(tk_owned) + str(vil) + str(vil_t) + "|" + str(best_end) + "|" + str(stars) + (str(wup) + str(wsk_own) if (wup.size() > 0 or wsk_own.size() > 1) else "") + SALT).sha256_text()

func _save_cfg() -> void:
	if testing:
		return
	var cf := ConfigFile.new()
	cf.set_value("s", "scale", ui_scale)
	cf.set_value("s", "unlocked", unlocked)
	cf.set_value("s", "stars", stars)
	cf.set_value("s", "credits", credits)
	cf.set_value("s", "owned", owned)
	cf.set_value("s", "skin", skin)
	cf.set_value("s", "dmg", dmg_up)
	cf.set_value("s", "diff", diff)
	cf.set_value("s", "up", up)
	cf.set_value("s", "bring", best_ring)
	cf.set_value("s", "pname", pname)
	cf.set_value("s", "wup", wup)
	cf.set_value("s", "wsel", wsel)
	cf.set_value("s", "wsk", wsk)
	cf.set_value("s", "wskown", wsk_own)
	cf.set_value("s", "vol", vol)
	cf.set_value("s", "vib", vib)
	cf.set_value("s", "aim", aimline)
	cf.set_value("s", "tk", tk_owned)
	cf.set_value("s", "vil", vil)
	cf.set_value("s", "vilt", vil_t)
	cf.set_value("s", "best", best_end)
	cf.set_value("s", "sig", _sig())
	cf.set_value("s", "armor", armor)
	cf.save("user://sq2.cfg")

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
	if testing or net == 2 and k == "shot":
		return
	var a := AudioStreamPlayer.new()
	a.stream = snd[k]
	a.pitch_scale = randf_range(0.93, 1.07)
	if p != Vector2.ZERO and not player.is_empty():
		a.volume_db = -3.0 - clampf(p.distance_to(player.pos) / 120.0, 0.0, 18.0)
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func buzz(ms: int) -> void:
	if not testing and vib:
		Input.vibrate_handheld(ms)

func say(t: String, d := 2.5) -> void:
	msg = t
	msg_t = d

# ---------- المراحل ----------
func _load_map() -> void:
	if lv == 14:
		walls = []
		blocked = {}
		return
	walls = [Rect2(0, 0, W, 20), Rect2(0, H - 20, W, 20), Rect2(0, 0, 20, H), Rect2(W - 20, 0, 20, H)]
	for r in MAPS[mp]["w"]:
		walls.append(Rect2(r[0], r[1], r[2], r[3]))
	if lv == 12:
		for k in ed_walls:
			walls.append(Rect2(k.x * 40.0, k.y * 40.0, 40, 40) if ed_walls[k] == 1 else Rect2(k.x * 40.0 - 8.0, k.y * 40.0 - 8.0, 56, 56))
	_rebuild()

func _rebuild() -> void:
	blocked = {}
	for gx in int(W / GC):
		for gy in int(H / GC):
			var c := Vector2(gx + 0.5, gy + 0.5) * GC
			for w in walls:
				if (w as Rect2).grow(20.0).has_point(c):
					blocked[Vector2i(gx, gy)] = true
					break

func _mk(team: int, pos: Vector2, type: String, ai: bool, mult := 1.0) -> Dictionary:
	var hp: float = {"op": 100.0, "patrol": 100.0, "flank": 70.0, "sniper": 80.0, "heavy": 220.0, "turret": 150.0, "boss": 700.0, "drone": 45.0, "orb": 60.0, "hexer": 260.0}[type]
	if team == 1:
		hp *= mult * DF_HP[diff]
	var wp := "carbine"
	if team == 1:
		wp = {"patrol": "carbine", "flank": "smg", "sniper": "rifle", "heavy": "carbine", "turret": "smg", "boss": "cannon", "drone": "smg", "orb": "carbine", "hexer": "smg"}[type]
	return {"team": team, "pos": pos, "type": type, "hp": hp, "max": hp, "alive": true, "ang": 0.0 if team == 0 else PI, "wp": wp, "ammo": WEAP[wp].m, "cd": 0.0, "rl": 0.0, "path": [], "goal_t": 0.0, "think": randf() * 0.3, "tgt": null, "react": 0.0, "blind": 0.0, "act": 0.0, "ai": ai, "role": randi() % 2, "hurt": 0.0, "kills": 0, "veh": null, "stash": "carbine", "bang": 0.0 if team == 0 else PI}

func _spawn_enemy(type: String, pos: Vector2) -> Dictionary:
	var L = LEVELS[lv]
	var e := _mk(1, pos, type, true, L.m)
	if type == "turret":
		e.ang = PI
	ents.append(e)
	return e

func _start_level(i: int) -> void:
	lv = i
	inf = i == 14
	var L = LEVELS[lv]
	mp = L.map
	ltype = L.type
	_load_map()
	ents = []
	bullets = []
	smokes = []
	flashes = []
	blasts = []
	planes = []
	bomb = null
	pickups = []
	tut_t = 0.0
	tut_i = 0
	dnums = []
	tracks = []
	ch = {}
	streak = 0
	ab_cd = [0.0, 0.0, 0.0, 0.0]
	hist = []
	pulse = -1.0
	pulse_cd = 1.0
	shield_t = 0.0
	repair_t = 0.0
	spawn_t = 7.0
	summon_t = 9.0
	var p := _mk(0, Vector2(120, 450), "op", testing)
	var wp := wsel if wsel in owned else ("rifle" if "rifle" in owned else ("smg" if "smg" in owned else "carbine"))
	p.wp = wp
	p.ammo = WEAP[wp].m
	if armor:
		p.hp = 150.0
		p.max = 150.0
	p.hp = p.hp * TK[skin][0] + up[1] * 20.0 + vil[4] * 15.0
	p.max = p.hp
	endless_t = 0.0
	player = p
	ents.append(p)
	ents.append(_mk(0, Vector2(120, 380), "flank", true))
	ents.append(_mk(0, Vector2(120, 520), "op", true))
	for k in vil[2]:
		var bot := _mk(0, Vector2(170, 330 + k * 60), "drone", true)
		bot.wp = "smg"
		bot.ammo = WEAP["smg"].m
		ents.append(bot)
	mines = []
	dusts = []
	for i4 in 4:
		ab_cd[i4] = 0.0
	var n := 0
	for t in L.en:
		var pos := Vector2(1480, 300 + (n % 5) * 80)
		if t == "turret":
			pos = Vector2([1180, 1000, 800, 1300, 1450][n % 5], [160, 740, 450, 450, 300][n % 5])
		_spawn_enemy(t, pos)
		n += 1
	if i == 12:
		for k in ed_en:
			_spawn_enemy(ed_en[k], (Vector2(k) + Vector2(0.5, 0.5)) * 40.0)
	if inf:
		ex_seed = randi()
		chunks = {}
		ck_cur = Vector2i(99999, 99999)
		ex_ring = 0
		ev_t = 35.0
		storm_t = 0.0
		for e0 in ents:
			e0.pos.x += 330.0
		if "--tp" in args:
			for e0 in ents:
				e0.pos.x += 4500.0
		_ex_update()
	cam.zoom = Vector2(1.1, 1.1)
	if L.boss >= 0:
		var b := _spawn_enemy("boss", Vector2(1420, 450))
		b.hp = BOSS[L.boss].hp * L.m
		b.max = b.hp
	vehs = [{"kind": "tank", "pos": Vector2(540 if inf else 210, 450), "hp": 400.0, "alive": true, "ang": 0.0}, {"kind": "car", "pos": Vector2(540 if inf else 210, 560), "hp": 160.0, "alive": true, "ang": 0.0}]
	state = "shop"
	st_t = 3.0 if testing else 12.0
	round_t = float(L.t)
	say("المرحلة %d: %s — %s" % [lv + 1, L.n, MIS_N[ltype]], 3.5)

func _end_level(win: bool, why: String) -> void:
	if state == "end":
		return
	state = "end"
	st_t = 1.0 if testing else 4.0
	if win:
		credits += int((300 + min(lv, 11) * 100) * DF_R[diff])
		var pct: float = clampf(player.hp / player.max, 0.0, 1.0)
		var st := 3 if pct > 0.7 else (2 if pct > 0.35 else 1)
		stars[lv] = max(stars[lv], st)
		unlocked = max(unlocked, min(lv + 2, NL))
		say("نجحت! %s — %d نجوم +%d" % [why, st, int((300 + lv * 100) * DF_R[diff])], 4.0)
	else:
		credits += 100
		if lv == 14:
			best_ring = max(best_ring, ex_ring)
			credits += ex_ring * 60
			say("وصلت الحلقة %d — الأفضل %d  +%d" % [ex_ring, best_ring, ex_ring * 60 + 100], 4.0)
		elif lv == 13:
			var sc: int = player.kills if not player.is_empty() else 0
			best_end = max(best_end, int(endless_t))
			credits += int(endless_t) * 2
			say("صمدت %d ثانية — الأفضل %d" % [int(endless_t), best_end], 4.0)
		else:
			say("فشلت: " + why, 4.0)
	play("ok")
	_save_cfg()
	if testing:
		print("LEVEL ", lv + 1, " ", "WIN" if win else "LOSE", " ", why)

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
			if pos.x < rc.position.x - r or pos.x > rc.end.x + r or pos.y < rc.position.y - r or pos.y > rc.end.y + r:
				continue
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
	var mnx := minf(a.x, b.x)
	var mxx := maxf(a.x, b.x)
	var mny := minf(a.y, b.y)
	var mxy := maxf(a.y, b.y)
	for w in walls:
		var rc: Rect2 = w
		if rc.end.x < mnx or rc.position.x > mxx or rc.end.y < mny or rc.position.y > mxy:
			continue
		var ps := [rc.position, Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.position.x, rc.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(a, b, ps[i], ps[(i + 1) % 4]) != null:
				return false
	for s in smokes:
		if Geometry2D.get_closest_point_to_segment(s.pos, a, b).distance_to(s.pos) < 70.0:
			return false
	return true

func find_path(a: Vector2, b: Vector2) -> Array:
	if inf:
		return [b] if a.distance_to(b) < 1100.0 else []
	var s := _free(Vector2i(int(a.x / GC), int(a.y / GC)))
	var t := _free(Vector2i(int(b.x / GC), int(b.y / GC)))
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

# ---------- قتال ----------
func fire(e: Dictionary) -> void:
	var w = WEAP[e.wp]
	if e.cd > 0.0 or e.rl > 0.0 or e.ammo <= 0:
		if e.ammo <= 0 and e.rl <= 0.0:
			e.rl = w.rl
			if e == player:
				play("reload")
		elif e == player and e.ammo <= 0:
			pass
		return
	e.cd = w.r * ((1.0 - 0.06 * up[2]) * (1.0 - 0.05 * (wup.get(e.wp, 0) if e == player else 0)) * (TK[skin][3] if e == player else 1.0) * (1.0 - min(streak, 8) * 0.04) if e.team == 0 else DF_CD[diff])
	e.ammo -= 1
	var sp: float = w.s * (1.0 if not e.ai else 1.5)
	var cn: bool = e.wp == "cannon" or e.wp == "rocket" or w.has("x")
	var d: float = w.d
	if e.team == 0 and dmg_up:
		d *= 1.25
	if e == player:
		d *= TK[skin][2] * (1.0 + 0.15 * wup.get(e.wp, 0))
	if e.team == 1:
		d *= DF_D[diff]
	var offs := [0.0]
	if e.type == "hexer":
		offs = [-0.35, 0.0, 0.35]
	if e.wp == "shotgun":
		offs = [-0.3, -0.15, 0.0, 0.15, 0.3]
	if e.type == "boss":
		var f: float = e.hp / e.max
		offs = [-0.25, 0.0, 0.25]
		if f < 0.66:
			offs = [-0.4, -0.2, 0.0, 0.2, 0.4]
		if f < 0.33:
			e.cd = 0.7
	for o in offs:
		var a: float = e.ang + o + randf_range(-sp, sp)
		var bspd: float = w.get("v", 650.0 if cn else 900.0)
		var spl: float = w.get("x", (90.0 if e.wp == "rocket" else 75.0) if cn else 0.0)
		var bcol := Color(1.0, 0.45, 0.3)
		if e.team == 0:
			bcol = w.get("col", Color(0.4, 0.9, 1.0))
			if e == player and wsk > 0:
				bcol = WSK[wsk][1]
		bullets.append({"p": e.pos + Vector2.from_angle(e.ang) * (44.0 if cn else 22.0), "v": Vector2.from_angle(a) * bspd, "d": d, "team": e.team, "src": e, "t": w.get("life", 1.6), "sp": spl, "c": bcol, "mo": e.wp == "mortar", "fl": e.wp == "flame"})
	play(w.get("snd", "shot"), e.pos)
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
		say("دُمّرت المركبة!", 1.5)

func hurt(e: Dictionary, d: float, src) -> void:
	if not e.alive:
		return
	if e.veh != null:
		e.veh.hp -= d
		e.hurt = 0.1
		if e.veh.hp <= 0.0:
			_exit_veh(e, true)
		return
	if e == player and shield_t > 0.0:
		d *= 0.2
	e.hp -= d
	e.hurt = 0.15
	dnums.append({"p": e.pos + Vector2(randf_range(-10, 10), -30), "t": 0.8, "s": str(int(d)), "c": Color(1, 0.9, 0.3) if e.team == 1 else Color(1, 0.4, 0.4)})
	if e == player:
		streak = 0
	if e == player or (net == 1 and e == _remote_ent()):
		play("hit")
		if e == player:
			buzz(40)
	if e.hp <= 0.0:
		e.alive = false
		_blast_small(e.pos)
		if e.team == 1 and randf() < 0.3:
			pickups.append({"pos": e.pos, "k": "hp" if randf() < 0.5 else "ammo"})
		if src != null:
			src.kills += 1
			if src.team == 0:
				credits += 100
				streak += 1
				streak_t = 10.0
				if streak >= 3 and streak % 3 == 0:
					play("streak")
		if state == "live":
			_check_end()

func _blast_small(p: Vector2) -> void:
	blasts.append({"pos": p, "t": 0.35, "r": 38.0})
	play("boom", p)

func _check_end() -> void:
	if state != "live":
		return
	if inf:
		if not player.alive:
			_end_level(false, "تحطّمت دبابتك")
		return
	if ltype != "survive" and _alive(1) == 0:
		_end_level(true, "دُمّر كل الأعداء")
	elif _alive(0) == 0 and bomb == null:
		_end_level(false, "دُمّر فريقك")

func plant(e: Dictionary) -> void:
	if bomb != null or state != "live" or ltype != "plant":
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
	if ltype != "plant":
		return false
	for s in SITES:
		if p.distance_to(s) < 75.0:
			return true
	return false

# ---------- ذكاء ----------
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
		if best == null and e.type != "turret":
			_goals(e)
	var dir := Vector2.ZERO
	if e.type == "drone":
		var o = _nearest_enemy(e)
		if o != null and e.blind <= 0.0:
			var to2: Vector2 = o.pos - e.pos
			e.ang = lerp_angle(e.ang, to2.angle(), 0.2)
			dir = to2.normalized() * (0.8 if to2.length() > 240.0 else 0.0) + to2.orthogonal().normalized() * sin(tt * 2.0 + e.role * 3.0) * 0.8
			if to2.length() < 520.0 and e.react <= 0.0:
				fire(e)
			e.react -= dt
		return dir
	if e.tgt != null and e.tgt.alive and e.blind <= 0.0:
		var to: Vector2 = e.tgt.pos - e.pos
		if e.type == "orb":
			e.ang = to.angle()
			if to.length() < 34.0:
				e.alive = false
				_blast(e.pos, 75.0, 45.0, 1, e)
				if state == "live":
					_check_end()
				return Vector2.ZERO
			return to.normalized()
		e.ang = lerp_angle(e.ang, to.angle(), 0.25)
		e.react -= dt
		if e.react <= 0.0:
			fire(e)
		if e.type == "flank":
			dir = to.orthogonal().normalized() * sin(tt * 1.3 + e.role)
		elif e.type in ["patrol", "heavy", "boss"] and to.length() > 300.0:
			dir = to.normalized() * 0.6
		e.act = 0.0
	elif e.blind > 0.0:
		e.ang += dt * 6.0
		fire(e)
	elif e.type != "turret":
		while e.path.size() > 0 and (e.path[0] as Vector2).distance_to(e.pos) < 22.0:
			e.path.pop_front()
		if e.path.size() > 0:
			dir = ((e.path[0] as Vector2) - e.pos).normalized()
			e.ang = lerp_angle(e.ang, dir.angle(), 0.2)
		else:
			_act_here(e, dt)
	return dir

func _nearest_enemy(e: Dictionary):
	var best = null
	var bd := 1e9
	for o in ents:
		if o.alive and o.team != e.team:
			var d: float = o.pos.distance_to(e.pos)
			if d < bd:
				bd = d
				best = o
	return best

func _goals(e: Dictionary) -> void:
	e.goal_t -= 0.25
	if e.goal_t > 0.0 and e.path.size() > 0:
		return
	var tgt := Vector2.ZERO
	if ltype == "plant":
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
	else:
		var o = _nearest_enemy(e)
		if o == null:
			return
		tgt = o.pos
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
		if e.act >= 5.0:
			bomb = null
			_end_level(false, "فكّ الخصم القنبلة")
	else:
		e.act = 0.0

# ---------- الحلقة ----------
func _remote_ent():
	if ents.size() > 1:
		return ents[1]
	return null

func _physics_process(dt: float) -> void:
	tt += dt
	if Engine.get_physics_frames() % 120 == 0 and "--perf" in OS.get_cmdline_user_args():
		print("PERF phys=%.2f proc=%.2f ents=%d bullets=%d walls=%d draws=%d prims=%d" % [Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, ents.size(), bullets.size(), walls.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	msg_t -= dt
	shake = max(0.0, shake - dt * 20.0)
	_net_tick(dt)
	if net == 2:
		_client_tick(dt)
		_redraw()
		return
	if testing:
		_test(dt)
	if state == "edit":
		var vv := get_viewport().get_visible_rect().size
		var z: float = min(vv.x / W, (vv.y - 90.0) / H)
		cam.zoom = Vector2(z, z)
		cam.position = Vector2(W / 2.0, H / 2.0 + 45.0 / z)
	if settings_open or state in ["menu", "title", "garage", "upg", "edit", "village", "arms"]:
		_redraw()
		return
	if state == "shop":
		st_t -= dt
		if st_t <= 0.0:
			state = "live"
			say(MIS_N[ltype], 2.0)
		_redraw()
		_snap_tick(dt)
		return
	if state == "end":
		st_t -= dt
		if st_t <= 0.0:
			if msg.begins_with("نجحت"):
				state = "menu"
			else:
				_start_level(lv)
		_redraw()
		_snap_tick(dt)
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
			_end_level(true, "انفجرت القنبلة في موقعها")
	elif round_t <= 0.0:
		if ltype == "survive":
			_end_level(true, "صمدت حتى النهاية")
		else:
			_end_level(false, "انتهى الوقت")
	if inf and state == "live":
		_ex_update(dt)
	if ltype == "survive" and state == "live":
		spawn_t -= dt
		endless_t += dt
		var capn := 7
		if lv == 13:
			capn = 6 + int(endless_t / 40.0)
		if spawn_t <= 0.0 and _alive(1) < capn:
			spawn_t = 6.0 if lv != 13 else max(1.8, 5.0 - endless_t / 45.0)
			var L = LEVELS[lv]
			var pool: Array = L.en.duplicate()
			if lv == 13 and endless_t > 25.0:
				pool += ["drone", "orb"]
			if lv == 13 and endless_t > 80.0:
				pool += ["hexer"]
			if lv == 13 and endless_t > 50.0:
				pool += ["sniper", "heavy"]
			if lv == 13 and endless_t > 120.0:
				pool += ["turret", "heavy"]
			var ne := _spawn_enemy(pool.pick_random(), Vector2(1480, randf_range(120, 780)))
			if lv == 13:
				ne.hp *= 1.0 + endless_t / 240.0
				ne.max = ne.hp
	if ltype == "boss" and state == "live":
		summon_t -= dt
		if summon_t <= 0.0 and _alive(1) < 5:
			summon_t = 10.0
			for e in ents:
				if e.type == "boss" and e.alive:
					_spawn_enemy("flank", e.pos + Vector2(-60, 0))
					say("استدعى الزعيم تعزيزات!", 1.5)
	if lv == 0 and stars[0] == 0 and tut_i < TUT.size():
		tut_t += dt
		if tut_t >= TUT[tut_i][0]:
			say(TUT[tut_i][1], 4.5)
			tut_i += 1
	hist_t -= dt
	if hist_t <= 0.0 and player.alive:
		hist_t = 0.05
		hist.append([player.pos, player.hp])
		if hist.size() > 60:
			hist.pop_front()
	rewind_fx = max(0.0, rewind_fx - dt)
	if LEVELS[lv].get("dark", false):
		if pulse < 0.0:
			pulse_cd -= dt
			if pulse_cd <= 0.0:
				pulse = 0.0
		else:
			pulse += dt * 650.0
			for e in ents:
				if e.alive and e.team == 1 and abs(e.pos.distance_to(player.pos) - pulse) < 45.0:
					e["rev"] = 1.6
			if pulse > 900.0:
				pulse = -1.0
				pulse_cd = 1.2
		for e in ents:
			if e.get("rev", 0.0) > 0.0:
				e.rev -= dt
	streak_t -= dt
	if streak_t <= 0.0:
		streak = 0
	for i in 4:
		ab_cd[i] = max(0.0, ab_cd[i] - dt)
	shield_t = max(0.0, shield_t - dt)
	emp_fx = max(0.0, emp_fx - dt)
	if repair_t > 0.0:
		repair_t -= dt
		if player.alive:
			player.hp = min(player.max, player.hp + dt * player.max * 0.1)
	for dn in dnums:
		dn.t -= dt
		dn.p.y -= dt * 28.0
	dnums = dnums.filter(func(d): return d.t > 0.0)
	for tr in tracks:
		tr.a -= dt * 0.3
	tracks = tracks.filter(func(t): return t.a > 0.0)
	for e in ents:
		if not e.alive:
			continue
		if inf and e != player and (e.team == 1 or e.type == "turret") and e.pos.distance_to(player.pos) > 1500.0:
			continue
		if e.get("stun", 0.0) > 0.0:
			e.stun -= dt
			e.cd -= dt
			continue
		e.cd -= dt
		e.blind -= dt
		e.hurt -= dt
		if e.rl > 0.0:
			e.rl -= dt
			if e.rl <= 0.0:
				e.ammo = WEAP[e.wp].m
		var v := Vector2.ZERO
		var sp: float = SPD[e.type]
		var pr := 15.0
		if e.type == "heavy":
			pr = 18.0
		elif e.type == "boss":
			pr = 30.0
		if e.veh != null:
			if e.veh.kind == "tank":
				sp = 120.0
				pr = 26.0
			else:
				sp = 270.0
				pr = 20.0
		if e == player:
			sp *= (1.0 + 0.08 * up[0]) * TK[skin][1]
		if _is_ai(e):
			v = _ai(e, dt) * sp
		else:
			var c: Dictionary
			if e == player:
				c = _local_c()
			else:
				c = remote_c
			v = _ctl(e, dt, c) * sp
		if e.type == "drone" and not inf:
			e.pos = (e.pos + v * dt).clamp(Vector2(30, 30), Vector2(W - 30, H - 30))
		else:
			var wish: Vector2 = e.pos + v * dt
			e.pos = _push(wish, pr)
			ram_cd -= dt * 0.1
			eng_t -= dt
			if e == player and eng_t <= 0.0 and v.length() > 40.0:
				eng_t = 0.28
				play("engine")
			if e == player and ram_cd <= 0.0 and v.length() > 120.0 and e.pos.distance_to(wish) > 1.5:
				ram_cd = 0.5
				shake = maxf(shake, 2.5)
				play("thud")
				for j in 4:
					dusts.append({"p": e.pos + v.normalized() * 24.0 + Vector2(randf_range(-10, 10), randf_range(-10, 10)), "t": 0.5})
			if v.length() > 60.0 and randf() < 0.35 and e.get("veh") == null:
				dusts.append({"p": e.pos - v.normalized() * 24.0, "t": 0.5})
		if v.length() > 40.0 and randf() < 0.35 and tracks.size() < 260:
			tracks.append({"p": e.pos, "a": 1.0})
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
		if b.get("mo", false) and b.t <= 0.0:
			_blast(np, b.sp, b.d, b.team, b.src)
		if not b.get("mo", false) and not los(b.p, np):
			for wi in walls.size():
				var rc2: Rect2 = walls[wi]
				if rc2.size == Vector2(56, 56) and rc2.grow(18.0).has_point(np):
					var key := str(rc2.position)
					ch[key] = ch.get(key, 120.0) - b.d
					if ch[key] <= 0.0:
						walls.remove_at(wi)
						if inf:
							_ck_drop(rc2)
						_rebuild()
						blasts.append({"pos": rc2.get_center(), "t": 0.35, "r": 30.0})
						play("boom", rc2.get_center())
					break
			b.t = 0.0
			if b.sp > 0.0:
				_blast(b.p, b.sp, b.d * 0.5, b.team, b.src)
		else:
			for e in ents:
				var rr := 17.0
				if e.type == "boss":
					rr = 38.0
				elif e.type == "heavy":
					rr = 21.0
				if e.veh != null:
					rr = 30.0 if e.veh.kind == "tank" else 22.0
				if e.alive and e.team != b.team and e.pos.distance_to(np) < rr:
					hurt(e, b.d, b.src)
					if b.sp > 0.0:
						_blast(np, b.sp, b.d * 0.5, b.team, b.src)
					b.t = 0.0
					break
		b.p = np
	bullets = bullets.filter(func(b): return b.t > 0.0)
	for pk in pickups:
		for e in ents:
			if e.alive and e.team == 0 and e.veh == null and e.pos.distance_to(pk.pos) < 30.0:
				if pk.k == "coin":
					if e != player:
						continue
					credits += pk.v
					play("coin")
					say("+%d عملة" % pk.v, 1.0)
				elif pk.k == "hp":
					e.hp = min(e.max, e.hp + 40.0)
				else:
					e.ammo = WEAP[e.wp].m
				pk["done"] = true
				play("pick")
				break
	pickups = pickups.filter(func(p): return not p.has("done"))
	for pl in planes:
		pl.t += dt
		pl.x = pl.tgt.x - 520.0 + pl.t * 900.0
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
	for d in dusts:
		d.t -= dt
	dusts = dusts.filter(func(d): return d.t > 0.0)
	if state == "live" and net != 2:
		for m in mines:
			m.t += dt
			for e in ents:
				if e.alive and e.team == 1 and e.pos.distance_to(m.p) < 42.0 and m.t > 0.8:
					m["boom"] = true
					break
			if m.has("boom"):
				_blast(m.p, 95.0, 140.0, 0, player)
				shake = maxf(shake, 5.0)
		mines = mines.filter(func(m): return not m.has("boom"))
	if state == "live":
		_check_end()
	var look: float = 70.0
	cam.position = cam.position.lerp(player.pos + Vector2.from_angle(player.ang) * look, 0.18) + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	_redraw()
	_snap_tick(dt)

func _is_ai(e: Dictionary) -> bool:
	if e == player:
		return testing
	if e == _remote_ent() and remote_on:
		return false
	return e.ai

func _redraw() -> void:
	queue_redraw()
	ui.queue_redraw()

func _local_c() -> Dictionary:
	var m := mv
	if Input.is_key_pressed(KEY_A): m.x -= 1
	if Input.is_key_pressed(KEY_D): m.x += 1
	if Input.is_key_pressed(KEY_W): m.y -= 1
	if Input.is_key_pressed(KEY_S): m.y += 1
	var fr: bool = fire_held
	var av := aim_v
	if not DisplayServer.is_touchscreen_available() and aim_v.length() < 0.2:
		av = (get_global_mouse_position() - player.pos).normalized() * 0.5
		fr = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if Input.is_key_pressed(KEY_E):
		held_act = true
	if Input.is_key_pressed(KEY_V) and tt - last_v > 0.6:
		_toggle_veh(player)
	if Input.is_key_pressed(KEY_Q):
		_gadget("flash", player)
	if Input.is_key_pressed(KEY_F):
		_gadget("smoke", player)
	if Input.is_key_pressed(KEY_G):
		_gadget("air", player)
	return {"mv": m.limit_length(1.0), "aim": av, "fire": fr, "act": held_act}

func _ctl(e: Dictionary, dt: float, c: Dictionary) -> Vector2:
	var m: Vector2 = c.mv
	var fire_on: bool = c.fire
	var av: Vector2 = c.aim
	if av.length() > 0.2:
		e.ang = lerp_angle(e.ang, av.angle(), 0.5)
		if av.length() > 0.92:
			fire_on = true
	elif m.length() > 0.3 and not fire_on:
		e.ang = lerp_angle(e.ang, m.angle(), 0.15)
	if fire_on:
		_assist(e)
		fire(e)
	if e.ammo <= 0 and e.rl <= 0.0:
		e.rl = WEAP[e.wp].rl
	var can: bool = (bomb == null and _near_site(e.pos)) or (bomb != null and e.pos.distance_to(bomb.pos) < 60.0)
	if c.act and can:
		e.act += dt
		if bomb == null and e.act >= 3.0:
			e.act = 0.0
			plant(e)
		elif bomb != null and e.act >= 5.0:
			bomb = null
			_end_level(false, "فككت القنبلة بنفسك!")
		m *= 0.2
	else:
		e.act = 0.0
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

func _toggle_veh(who: Dictionary) -> void:
	last_v = tt
	if net == 2:
		rpc_id(1, "rbtn", "veh")
		return
	if not who.alive or state != "live":
		return
	if who.veh != null:
		_exit_veh(who, false)
		return
	for v in vehs:
		if v.alive and who.pos.distance_to(v.pos) < 80.0:
			who.stash = who.wp
			who.veh = v
			if v.kind == "tank":
				who.wp = "cannon"
				who.ammo = 999
			who.pos = v.pos
			say("ركبت " + ("الدبابة الكبيرة" if v.kind == "tank" else "السيارة"), 1.2)
			return

func _gadget(k: String, who: Dictionary) -> void:
	if net == 2:
		rpc_id(1, "rbtn", k)
		return
	if gad[k] <= 0 or state != "live" or not who.alive:
		return
	gad[k] -= 1
	if k == "mine":
		mines.append({"p": who.pos, "t": 0.0})
		play("click")
		say("لُغم مزروع", 1.0)
		return
	if k == "air":
		var tg: Vector2 = who.pos + Vector2.from_angle(who.ang) * 320.0
		planes.append({"tgt": Vector2(clampf(tg.x, 100, W - 100), clampf(tg.y, 60, H - 60)), "t": 0.0, "x": 0.0, "drop": 0})
		say("القصف الجوي في الطريق", 1.5)
		return
	var p: Vector2 = who.pos + Vector2.from_angle(who.ang) * 220.0
	if k == "flash":
		flashes.append({"p": p, "t": 0.3})
		for e in ents:
			if e.team != who.team and e.alive and e.pos.distance_to(p) < 260.0 and los(p, e.pos):
				e.blind = 3.0
	else:
		smokes.append({"pos": p, "t": 8.0})
	play("click")

# ---------- الشبكة (Hotspot) ----------
func _local_ip() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			return a
	return "؟"

func _host() -> void:
	var pe := ENetMultiplayerPeer.new()
	if pe.create_server(PORT, 2) != OK:
		say("تعذّر إنشاء الغرفة", 3.0)
		return
	multiplayer.multiplayer_peer = pe
	net = 1
	udp = PacketPeerUDP.new()
	udp.set_broadcast_enabled(true)
	udp.set_dest_address("255.255.255.255", PORT + 1)
	net_wait = "الغرفة جاهزة. عنوانك: " + _local_ip() + " — بانتظار اللاعب الثاني"

func _join(ip: String) -> void:
	var pe := ENetMultiplayerPeer.new()
	if pe.create_client(ip, PORT) != OK:
		say("تعذّر الاتصال", 3.0)
		return
	multiplayer.multiplayer_peer = pe
	net = 2
	state = "menu"
	net_wait = "جارٍ الاتصال بـ" + ip

func _listen() -> void:
	if net != 0 or udp != null:
		return
	udp = PacketPeerUDP.new()
	if udp.bind(PORT + 1) != OK:
		udp = null
		say("تعذّر البحث عن غرفة", 3.0)
		return
	join_t = 0.0
	net_wait = "أبحث عن غرفة قريبة… (فعّل Hotspot على هاتف المضيف)"

func _net_tick(dt: float) -> void:
	if net == 1 and udp != null and not remote_on:
		bc_t -= dt
		if bc_t <= 0.0:
			bc_t = 1.0
			udp.put_packet("SQUAD2".to_utf8_buffer())
	elif net == 0 and udp != null:
		join_t += dt
		while udp.get_available_packet_count() > 0:
			var pk := udp.get_packet().get_string_from_utf8()
			var ip := udp.get_packet_ip()
			if pk == "SQUAD2":
				udp.close()
				udp = null
				_join(ip)
				return
		if join_t > 5.0 and join_t < 5.2:
			udp.close()
			udp = null
			_join("192.168.43.1")

func _peer_in(id: int) -> void:
	if net == 1:
		remote_on = true
		net_wait = "اللاعب الثاني متصل ✓"
		say("انضم اللاعب الثاني", 2.0)

func _peer_out(id: int) -> void:
	if net == 1:
		remote_on = false
		net_wait = "انقطع اللاعب الثاني"
	elif net == 2:
		multiplayer.multiplayer_peer = null
		net = 0
		state = "menu"
		net_wait = "انقطع الاتصال"

@rpc("any_peer", "unreliable")
func ri(c: Dictionary) -> void:
	if net == 1:
		remote_c = c

@rpc("any_peer", "reliable")
func rbtn(n: String) -> void:
	if net != 1:
		return
	var e = _remote_ent()
	if e == null:
		return
	if n == "veh":
		_toggle_veh(e)
	else:
		_gadget(n, e)

func _snap_tick(dt: float) -> void:
	if net != 1 or not remote_on:
		return
	snap_t -= dt
	if snap_t > 0.0:
		return
	snap_t = 0.05
	var es := []
	for e in ents:
		es.append([e.pos, e.ang, e.bang, e.hp, e.max, e.alive, e.type, e.team, e.wp, e.rl, e.blind, e.hurt, e.act, e.veh.kind if e.veh != null else "", e.cd, e.ammo])
	var bs := []
	for b in bullets:
		bs.append([b.p, b.v, b.team])
	var sm := []
	for s in smokes:
		sm.append([s.pos, s.t])
	var bl := []
	for b in blasts:
		bl.append([b.pos, b.t, b.r])
	var pl := []
	for p in planes:
		pl.append([p.x, p.tgt, p.t])
	var vh := []
	for v in vehs:
		vh.append([v.kind, v.pos, v.ang, v.hp, v.alive])
	rpc("rs", {"st": state, "rt": round_t, "bt": bomb.t if bomb != null else -1.0, "bp": bomb.pos if bomb != null else Vector2.ZERO, "lv": lv, "mp": mp, "e": es, "b": bs, "sm": sm, "bl": bl, "pl": pl, "vh": vh, "msg": msg, "mt": msg_t, "cr": credits, "gad": gad, "stt": st_t})

@rpc("authority", "unreliable")
func rs(d: Dictionary) -> void:
	if net != 2:
		return
	state = d.st
	round_t = d.rt
	if d.lv != lv or d.mp != mp or walls.is_empty():
		lv = d.lv
		mp = d.mp
		ltype = LEVELS[lv].type
		_load_map()
	ents = []
	for a in d.e:
		ents.append({"pos": a[0], "ang": a[1], "bang": a[2], "hp": a[3], "max": a[4], "alive": a[5], "type": a[6], "team": a[7], "wp": a[8], "rl": a[9], "blind": a[10], "hurt": a[11], "act": a[12], "veh": {"kind": a[13]} if a[13] != "" else null, "cd": a[14], "ammo": a[15], "ai": true})
	if ents.size() > 1:
		player = ents[1]
	bullets = []
	for b in d.b:
		bullets.append({"p": b[0], "v": b[1], "team": b[2]})
	smokes = []
	for s in d.sm:
		smokes.append({"pos": s[0], "t": s[1]})
	blasts = []
	for b in d.bl:
		blasts.append({"pos": b[0], "t": b[1], "r": b[2]})
	planes = []
	for p in d.pl:
		planes.append({"x": p[0], "tgt": p[1], "t": p[2]})
	vehs = []
	for v in d.vh:
		vehs.append({"kind": v[0], "pos": v[1], "ang": v[2], "hp": v[3], "alive": v[4]})
	bomb = {"t": d.bt, "pos": d.bp} if d.bt >= 0.0 else null
	msg = d.msg
	msg_t = d.mt
	credits = d.cr
	gad = d.gad
	st_t = d.stt
	net_log += 1

func _client_tick(dt: float) -> void:
	send_t -= dt
	if send_t <= 0.0 and joined and not player.is_empty():
		send_t = 0.05
		rpc_id(1, "ri", _local_c())
	if not player.is_empty():
		cam.position = cam.position.lerp(player.pos + Vector2.from_angle(player.ang) * 70.0, 0.18)
	if testing:
		_test(dt)

# ---------- الإدخال ----------
func _rect_btn(pos: Vector2) -> String:
	for k in btns:
		if (btns[k] as Rect2).has_point(pos):
			return k
	return ""

func _input(ev: InputEvent) -> void:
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
		elif state == "edit":
			_edit_at(d.position)
		elif d.index == aim_id:
			aim_v = ((d.position - aim_o) / 80.0).limit_length(1.0)
	elif ev is InputEventMouseButton and not DisplayServer.is_touchscreen_available():
		var m := ev as InputEventMouseButton
		if m.pressed:
			_press(m.position, 99)
		else:
			_release(99)

func _press(p: Vector2, idx: int) -> void:
	if typing:
		return
	var b := _rect_btn(p)
	if b == "set":
		settings_open = not settings_open
		_save_cfg()
		return
	if settings_open:
		if b == "sm":
			ui_scale = max(0.6, ui_scale - 0.1)
		elif b == "sp":
			ui_scale = min(1.6, ui_scale + 0.1)
		elif b == "vm":
			vol = maxf(0.0, vol - 0.1)
			_apply_vol()
			play("click")
		elif b == "vp":
			vol = minf(1.0, vol + 0.1)
			_apply_vol()
			play("shot")
		elif b == "tv":
			vib = not vib
			buzz(40)
		elif b == "ta":
			aimline = not aimline
		elif b == "nr":
			pname = NA[randi() % NA.size()] + " " + NB[randi() % NB.size()]
			play("ok")
		elif b == "nm":
			_name_edit()
		elif b == "sx":
			settings_open = false
			if net == 0 and state != "menu":
				state = "title"
		_save_cfg()
		return
	if state in ["menu", "title", "garage", "upg", "village", "arms"]:
		for r in menu_rects:
			if (r[0] as Rect2).has_point(p):
				var k: String = r[1]
				if k.begins_with("T_") or k.begins_with("G") or k.begins_with("U") or k.begins_with("V") or k.begins_with("W") or k == "back":
					_nav(k)
					return
				if k.begins_with("D"):
					diff = int(k.substr(1))
					_save_cfg()
				elif k == "host":
					if net == 0:
						_host()
				elif k == "join":
					_listen()
				elif k.begins_with("L"):
					var i := int(k.substr(1))
					if net == 2:
						return
					if i < unlocked:
						_start_level(i)
				return
		return
	if state == "edit":
		if b.begins_with("e_"):
			_edit_btn(b)
		else:
			_edit_at(p)
		return
	if state == "shop" and net != 2:
		for r in shop_rects:
			if (r[0] as Rect2).has_point(p):
				_buy(r[1])
				return
	if b == "act":
		held_act = true
		act_id = idx
		return
	if b == "fire":
		fire_held = true
		fire_id = idx
		return
	if b.begins_with("ab"):
		_ability(int(b.substr(2)))
		return
	if b == "flash" or b == "smoke" or b == "air" or b == "mine":
		_gadget(b, player)
		return
	if b == "veh":
		_toggle_veh(player)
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
	elif k == "mine":
		if credits >= 120:
			credits -= 120
			gad.mine += 1
			play("ok")
	elif k == "air":
		if credits >= 250:
			credits -= 250
			gad.air += 1
			play("ok")
	elif k == "skin":
		skin = (skin + 1) % SK_C.size()
		play("click")
	elif k == "dmg" and not dmg_up and credits >= 500:
		credits -= 500
		dmg_up = true
		play("ok")
	elif k == "armor" and not armor and credits >= 300:
		credits -= 300
		armor = true
		player.hp = 150.0
		player.max = 150.0
		play("ok")
	_save_cfg()

# ---------- اختبار ----------
func _test(dt: float) -> void:
	if net == 0:
		Engine.time_scale = 3.0
	if state == "shop" and net != 2:
		_buy("smg")
		_buy("shotgun")
		_buy("air")
	if state == "menu" and net == 1 and remote_on:
		_start_level(test_level)
	if state == "live" and net != 2 and player.veh == null and int(tt) % 13 == 4:
		player.pos = vehs[0].pos + Vector2(30, 0)
		_toggle_veh(player)
	if state == "live" and net != 2 and int(tt * 2) % 7 == 0:
		_ability(int(tt) % 3)
	if state == "live" and net != 2 and int(tt * 3) % 25 == 0:
		_gadget("air", player)
	if net == 2 and not player.is_empty():
		remote_c = {"mv": Vector2(1, 0), "aim": Vector2.ZERO, "fire": true, "act": false}
	if net == 0:
		if (tt > 5.5 and tt < 5.55) or (tt > 20.0 and tt < 20.05):
			get_viewport().get_texture().get_image().save_png("/tmp/sq3_%d.png" % int(tt))
		if "--state" in args and tt > 4.0:
			get_viewport().get_texture().get_image().save_png("/tmp/sq4_%s.png" % args[args.find("--state") + 1])
			get_tree().quit()
		if tt > 70.0:
			print("DONE")
			get_tree().quit()
	else:
		if tt > 9.0 and tt < 9.05:
			get_viewport().get_texture().get_image().save_png("/tmp/sq3_net%d.png" % net)
			print("NET", net, " snaps=", net_log, " ents=", ents.size(), " state=", state, " remote_on=", remote_on)
		if tt > 12.0:
			get_tree().quit()

# ---------- الرسم ----------
func _tank(p: Vector2, bang: float, tang: float, c: String, bn: int, sc: float, tint := Color.WHITE, wc := Color(0, 0, 0, 0), only_tur := false) -> void:
	_tank_on(self, p, bang, tang, c, bn, sc, tint, wc, only_tur)

func _unit_color(e: Dictionary) -> String:
	if e.team == 0:
		return SK_C[skin] if e == player else "blue"
	if e.type == "boss":
		var bi: int = clampi(LEVELS[lv].boss, 0, 2)
		return BOSS[bi].c
	return EC.get(e.type, "red")

var art := {}
var bg: Node2D
var bg_i := -1

func _bg_set(idx: int) -> void:
	if bg_i != idx:
		bg_i = idx
		bg.queue_redraw()

func _draw() -> void:
	bg.visible = not (state in ["title", "menu", "garage", "upg", "village"])
	if state == "edit":
		_draw_edit()
		return
	if state in ["title", "menu", "garage", "upg", "village"]:
		return
	var m = MAPS[mp]
	if inf:
		bg.visible = false
		_ex_ground()
	else:
		_bg_set(mp)
		_ground_dyn()
	if ltype == "plant":
		for i in 2:
			draw_circle(SITES[i], 75.0, Color(0.95, 0.8, 0.2, 0.25))
			draw_arc(SITES[i], 75.0, 0, TAU, 40, Color(0.95, 0.8, 0.2, 0.8), 3.0)
			draw_string(font, SITES[i] + Vector2(-12, 14), ["A", "B"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(0.5, 0.35, 0.0, 0.9))
	var view := Rect2(cam.position - Vector2(1150, 750), Vector2(2300, 1500))
	for w in walls:
		var rc: Rect2 = w
		if inf and not view.intersects(rc):
			continue
		draw_rect(Rect2(rc.position + Vector2(5, 7), rc.size), Color(0, 0, 0, 0.25))
		if rc.size.x == 56.0 and rc.size.y == 56.0:
			_crate(rc, int(rc.position.x) % 2 == 0)
		else:
			if rc.size.x <= 30.0:
				continue
			draw_rect(rc, m.wall.darkened(0.25))
			draw_rect(rc.grow(-3), m.wall)
			draw_rect(Rect2(rc.position + Vector2(3, 3), Vector2(rc.size.x - 6, 4)), m.wall.lightened(0.3))
			var jx := rc.position.x + 22.0
			while jx < rc.end.x - 6.0 and rc.size.x < 400.0:
				draw_line(Vector2(jx, rc.position.y + 6), Vector2(jx, rc.end.y - 3), m.wall.darkened(0.3), 1.5)
				jx += 22.0
	if bomb != null:
		var on: bool = fmod(bomb.t, 1.0) > 0.5
		draw_rect(Rect2(bomb.pos - Vector2(12, 8), Vector2(24, 16)), Color(0.85, 0.1, 0.1) if on else Color(0.4, 0.05, 0.05))
		draw_arc(bomb.pos, 110.0 * (1.0 - bomb.t / 25.0) + 10.0, 0, TAU, 30, Color(1, 0.2, 0.1, 0.5), 2.0)
	if player.is_empty():
		return
	var dark: bool = LEVELS[lv].get("dark", false)
	for tr in tracks:
		draw_circle(tr.p, 3.0, Color(0, 0, 0, 0.22 * tr.a))
	for v in vehs:
		if v.alive and player.veh != v:
			if v.kind == "tank":
				_tank(v.pos, v.ang, v.ang, SK_C[skin], 1, 0.85)
			else:
				_car(v.pos, v.ang)
			draw_arc(v.pos, 38.0, 0, TAU, 24, Color(0.4, 1, 0.5, 0.8), 2.0)
	for e in ents:
		if inf and e != player and not view.has_point(e.pos):
			continue
		if not e.alive:
			if e.pos.distance_to(player.pos) < 700.0:
				draw_circle(e.pos, 13.0, Color(0.15, 0.15, 0.15, 0.55))
				draw_line(e.pos + Vector2(-8, -8), e.pos + Vector2(8, 8), Color(0.4, 0.4, 0.4), 3.0)
				draw_line(e.pos + Vector2(-8, 8), e.pos + Vector2(8, -8), Color(0.4, 0.4, 0.4), 3.0)
			continue
		if e.team != 0 and not los(player.pos, e.pos) and player.alive:
			continue
		if dark and e.team == 1 and e.pos.distance_to(player.pos) > 130.0:
			continue
		var tint := Color.WHITE
		if e.hurt > 0.0:
			tint = Color(2, 2, 2)
		if e.veh != null and e.veh.kind == "car":
			_car(e.pos, e.bang)
			if e == player:
				draw_arc(e.pos, 34.0, 0, TAU, 24, Color.WHITE, 2.0)
			continue
		var uv = UV[e.type]
		var sc: float = uv[0]
		var bn: int = uv[1]
		if e.veh != null:
			sc = 0.85
			bn = 1
		elif e.team == 0 or e.type != "sniper":
			bn = WEAP[e.wp].b
		if e.type in ["drone", "orb", "hexer"]:
			_machine(e, tint)
			if e.team == 1:
				var f2: float = clampf(e.hp / e.max, 0.0, 1.0)
				draw_rect(Rect2(e.pos + Vector2(-16, -34), Vector2(32, 4)), Color(0, 0, 0, 0.6))
				draw_rect(Rect2(e.pos + Vector2(-16, -34), Vector2(32 * f2, 4)), Color(0.9, 0.3, 0.25))
			continue
		if e.type == "turret":
			draw_circle(e.pos, 26.0, Color(0.2, 0.2, 0.22))
			draw_arc(e.pos, 26.0, 0, TAU, 20, Color(0.5, 0.5, 0.55), 3.0)
		_tank(e.pos, e.bang if e.type != "turret" else 0.0, e.ang, _unit_color(e), bn, sc, tint, WSK[wsk][2] if (e == player and wsk > 0) else Color(0, 0, 0, 0), e.type == "turret")
		if e.hp < e.max * 0.3:
			for j in 3:
				var u3: float = fposmod(tt * 0.9 + j * 0.33, 1.0)
				draw_circle(e.pos + Vector2(sin(tt * 3.0 + j) * 6.0, -u3 * 40.0), 6.0 + u3 * 8.0, Color(0.2, 0.2, 0.22, 0.45 * (1.0 - u3)))
		if e == player and shield_t > 0.0:
			draw_arc(e.pos, 44.0, 0, TAU, 32, Color(0.4, 0.8, 1.0, 0.5 + 0.3 * sin(tt * 8.0)), 4.0)
		if e == player and repair_t > 0.0:
			for j in 4:
				var u4: float = fposmod(tt * 1.4 + j * 0.25, 1.0)
				draw_circle(e.pos + Vector2((j - 1.5) * 12.0, 10.0 - u4 * 38.0), 2.5, Color(0.5, 1, 0.6, 1.0 - u4))
		if e.cd > WEAP[e.wp].r - 0.05 and e.wp != "cannon":
			draw_set_transform(e.pos + Vector2.from_angle(e.ang) * (36.0 * sc * 2.0), e.ang, Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([Vector2(-4, 0), Vector2(6, -9), Vector2(26, 0), Vector2(6, 9)]), Color(1, 0.85, 0.3, 0.95))
			draw_circle(Vector2(6, 0), 5.0, Color(1, 1, 0.9))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if e == player:
			draw_arc(e.pos, 26.0, 0, TAU, 24, Color.WHITE, 2.0)
			if aimline:
				draw_line(e.pos + Vector2.from_angle(e.ang) * 34.0, e.pos + Vector2.from_angle(e.ang) * 220.0, Color(1, 1, 1, 0.12), 2.0)
			draw_string(font, e.pos + Vector2(-79, -53), pname, HORIZONTAL_ALIGNMENT_CENTER, 160, 18, Color(0, 0, 0, 0.8))
			draw_string(font, e.pos + Vector2(-80, -54), pname, HORIZONTAL_ALIGNMENT_CENTER, 160, 18, Color(1, 0.92, 0.55))
		if e.team == 1 and e.type != "boss":
			var f: float = clampf(e.hp / e.max, 0.0, 1.0)
			draw_rect(Rect2(e.pos + Vector2(-16, -34 * sc * 1.6 - 6), Vector2(32, 4)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(e.pos + Vector2(-16, -34 * sc * 1.6 - 6), Vector2(32 * f, 4)), Color(0.9, 0.3, 0.25))
		if e.blind > 0.0:
			draw_string(font, e.pos + Vector2(-8, -30), "؟", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		if e.act > 0.0 and e == player:
			draw_arc(e.pos, 34.0, -PI / 2, -PI / 2 + TAU * e.act / (3.0 if bomb == null else 5.0), 24, Color(1, 0.9, 0.2), 5.0)
	for pk in pickups:
		_pickup(pk.pos, pk.k)
	for bl in blasts:
		var u: float = clampf(1.0 - bl.t / 0.35, 0.0, 1.0)
		var br: float = bl.r * (0.7 + 1.5 * u)
		draw_circle(bl.pos, br, Color(0.25, 0.2, 0.18, 0.35 * u))
		draw_circle(bl.pos, br * 0.85 * (1.0 - u * 0.5), Color(1, 0.5, 0.1, 0.85 * (1.0 - u)))
		draw_circle(bl.pos, br * 0.5 * (1.0 - u), Color(1, 0.95, 0.5, 0.95 * (1.0 - u)))
		draw_arc(bl.pos, br * 1.1, 0, TAU, 28, Color(1, 0.8, 0.4, 0.6 * (1.0 - u)), 3.0)
	for dd in dusts:
		var u2: float = dd.t / 0.5
		draw_circle(dd.p, 6.0 + (1.0 - u2) * 10.0, Color(0.8, 0.72, 0.55, 0.28 * u2))
	for mn in mines:
		draw_circle(mn.p, 11.0, Color(0.12, 0.12, 0.14))
		draw_arc(mn.p, 11.0, 0, TAU, 16, Color(0.5, 0.5, 0.55), 2.0)
		if fmod(mn.t, 0.8) < 0.3:
			draw_circle(mn.p, 4.0, Color(1, 0.2, 0.15))
	for b in bullets:
		var dirb: Vector2 = b.v.normalized()
		var bc: Color = b.get("c", Color(0.4, 0.9, 1.0) if b.team == 0 else Color(1.0, 0.45, 0.3))
		if b.get("fl", false):
			draw_circle(b.p, 13.0, Color(bc.r, bc.g, bc.b, 0.3))
			draw_circle(b.p, 7.0, Color(1, 0.9, 0.4, 0.6))
			continue
		if b.get("mo", false):
			draw_circle(b.p, 7.0, Color(0.2, 0.2, 0.22))
			draw_circle(b.p, 4.0, bc)
			continue
		draw_line(b.p - dirb * 20.0, b.p, Color(bc.r, bc.g, bc.b, 0.35), 6.0)
		draw_line(b.p - dirb * 12.0, b.p + dirb * 2.0, Color(1, 1, 1, 0.95), 2.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in smokes:
		var al: float = clampf(s.t, 0.0, 1.5) / 1.5
		for j in 7:
			var off := Vector2.from_angle(j * 0.9 + s.pos.x) * (50.0 + j % 3 * 14.0)
			draw_circle(s.pos + off, 55.0 + j % 3 * 10.0, Color(0.8, 0.82, 0.85, 0.5 * al))
		draw_circle(s.pos, 80.0, Color(0.85, 0.87, 0.9, 0.75 * al))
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
	if dark:
		draw_rect(Rect2(0, 0, W, H), Color(0, 0.02, 0.05, 0.78))
		if pulse >= 0.0:
			draw_arc(player.pos, pulse, 0, TAU, 64, Color(0.2, 1, 0.5, 0.7), 3.0)
		for e in ents:
			if e.alive and e.team == 1 and e.get("rev", 0.0) > 0.0:
				var ra: float = clampf(e.rev / 1.6, 0.0, 1.0)
				draw_circle(e.pos, 14.0, Color(1, 0.25, 0.2, 0.8 * ra))
				draw_arc(e.pos, 22.0, 0, TAU, 20, Color(0.3, 1, 0.5, ra), 2.0)
	if rewind_fx > 0.0:
		draw_circle(player.pos, 90.0 * rewind_fx * 2.0, Color(0.6, 0.4, 1, rewind_fx))
	for dn in dnums:
		draw_string(font, dn.p, dn.s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(dn.c.r, dn.c.g, dn.c.b, clampf(dn.t * 2.0, 0.0, 1.0)))
	if shield_t > 0.0 and player.alive:
		draw_arc(player.pos, 32.0 + sin(tt * 8.0) * 2.0, 0, TAU, 32, Color(0.3, 0.9, 1, 0.8), 4.0)
		draw_circle(player.pos, 30.0, Color(0.3, 0.9, 1, 0.12))
	if emp_fx > 0.0:
		draw_arc(player.pos, 280.0 * (1.0 - emp_fx / 0.6), 0, TAU, 40, Color(1, 0.95, 0.3, emp_fx / 0.6), 5.0)
	if mp == 2 and state != "title":
		for i in 110:
			var rx: float = fposmod(i * 53.0 + tt * 70.0, W)
			var ry: float = fposmod(i * 97.0 + tt * 520.0, H)
			draw_line(Vector2(rx, ry), Vector2(rx - 3, ry + 11), Color(0.75, 0.85, 1, 0.35), 1.5)
		draw_rect(Rect2(0, 0, W, H), Color(0.1, 0.15, 0.25, 0.12))

func _car(p: Vector2, ang: float) -> void:
	draw_set_transform(p + Vector2(4, 6), ang, Vector2.ONE)
	draw_rect(Rect2(-32, -15, 66, 30), Color(0, 0, 0, 0.25))
	draw_set_transform(p, ang, Vector2.ONE)
	for wx in [-20.0, 18.0]:
		draw_rect(Rect2(wx - 8, -18, 16, 6), Color(0.08, 0.08, 0.09))
		draw_rect(Rect2(wx - 8, 12, 16, 6), Color(0.08, 0.08, 0.09))
	draw_colored_polygon(PackedVector2Array([Vector2(-30, -13), Vector2(22, -13), Vector2(33, -6), Vector2(33, 6), Vector2(22, 13), Vector2(-30, 13)]), Color(0.35, 0.42, 0.22))
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -10), Vector2(14, -10), Vector2(20, -5), Vector2(20, 5), Vector2(14, 10), Vector2(-6, 10)]), Color(0.2, 0.26, 0.14))
	draw_rect(Rect2(8, -8, 9, 16), Color(0.55, 0.75, 0.85, 0.85))
	draw_rect(Rect2(30, -9, 3, 4), Color(1, 0.95, 0.5))
	draw_rect(Rect2(30, 5, 3, 4), Color(1, 0.95, 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _txt(t: String, p: Vector2, sz: int, col := Color.WHITE, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	ui.draw_string(font, p + Vector2(2, 2), t, al, w, sz, Color(0, 0, 0, 0.7))
	ui.draw_string(font, p, t, al, w, sz, col)

func _btn(k: String, r: Rect2, t: String, c: String) -> void:
	btns[k] = r
	ui.draw_style_box(sbx[c], r)
	_txt(t, r.position + Vector2(0, r.size.y * 0.62), int(24 * clampf(ui_scale, 0.8, 1.3)), Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _br(ox: float, oy: float, w: float, h: float) -> Rect2:
	var vw := ui.get_viewport_rect().size
	var s := ui_scale
	return Rect2(vw.x - ox * s, vw.y - oy * s, w * s, h * s)

func _ui_draw() -> void:
	var vw := ui.get_viewport_rect().size
	btns = {}
	menu_rects = []
	shop_rects = []
	if state == "title":
		_title_draw(vw)
	elif state == "garage":
		_garage_draw(vw)
	elif state == "village":
		_village_draw(vw)
	elif state == "upg":
		_upg_draw(vw)
	elif state == "arms":
		_arms_draw(vw)
	elif state == "edit":
		_edit_ui(vw)
	elif state == "menu":
		_menu_draw(vw)
	elif not player.is_empty():
		_hud_draw(vw)
	_btn("set", Rect2(vw.x - 70, 8, 60, 52), "⚙", "grey")
	if settings_open:
		ui.draw_rect(Rect2(0, 0, vw.x, vw.y), Color(0, 0, 0, 0.75))
		_txt("الإعدادات", Vector2(0, 84), 38, Color(1, 0.9, 0.5), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
		var cx := vw.x / 2.0
		_txt("حجم الأزرار: %d%%" % int(ui_scale * 100.0), Vector2(0, 148), 28, Color.WHITE, vw.x, HORIZONTAL_ALIGNMENT_CENTER)
		_btn("sm", Rect2(cx - 300, 112, 110, 56), "−", "red")
		_btn("sp", Rect2(cx + 190, 112, 110, 56), "+", "green")
		_txt("مستوى الصوت: %d%%" % int(vol * 100.0), Vector2(0, 224), 28, Color.WHITE, vw.x, HORIZONTAL_ALIGNMENT_CENTER)
		_btn("vm", Rect2(cx - 300, 188, 110, 56), "−", "red")
		_btn("vp", Rect2(cx + 190, 188, 110, 56), "+", "green")
		_btn("tv", Rect2(cx - 290, 262, 270, 56), "الاهتزاز: " + ("يعمل" if vib else "متوقف"), "blue" if vib else "grey")
		_btn("ta", Rect2(cx + 20, 262, 270, 56), "خط التصويب: " + ("يعمل" if aimline else "متوقف"), "blue" if aimline else "grey")
		_txt("اسمك: %s   ·   الرتبة: %s" % [pname, _rank()], Vector2(0, 372), 28, Color(1, 0.92, 0.55), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
		_btn("nm", Rect2(cx - 290, 392, 270, 56), "اكتب اسمك", "yellow")
		_btn("nr", Rect2(cx + 20, 392, 270, 56), "اسم عشوائي", "green")
		_btn("sx", Rect2(cx - 130, 470, 260, 70), "إغلاق" if state == "menu" else "للقائمة", "blue")
		_btn("set", Rect2(vw.x - 70, 8, 60, 52), "✕", "grey")

func _menu_draw(vw: Vector2) -> void:
	ui.draw_rect(Rect2(0, 0, vw.x, vw.y), Color(0.06, 0.08, 0.12))
	for i in 8:
		var y: float = vw.y * i / 8.0
		ui.draw_rect(Rect2(0, y, vw.x, vw.y / 8.0 + 1), Color(0.08 + i * 0.012, 0.11 + i * 0.012, 0.16 + i * 0.01))
	for i in 5:
		var tx: float = fposmod(tt * (30.0 + i * 12.0) + i * 300.0, vw.x + 200.0) - 100.0
		_tank_on(ui, Vector2(tx, vw.y - 40 - (i % 2) * 14), 0.0, 0.0, SK_C[i], 1, 0.7, Color(1, 1, 1, 0.4))
	ui.draw_rect(Rect2(vw.x * 0.5 - 220, 8, 440, 58), Color(0, 0, 0, 0.45))
	_txt("فرقة التفكيك", Vector2(0, 54), 46, Color(1, 0.88, 0.45), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	_txt("رصيد %d" % credits, Vector2(24, 40), 24, Color(0.8, 0.9, 1.0))
	var tot := 0
	for st in stars:
		tot += st
	_txt("★ %d/%d" % [tot, NL * 3], Vector2(24, 68), 20, Color(1, 0.85, 0.2))
	_txt("الصعوبة:", Vector2(vw.x * 0.07, 112), 22, Color.WHITE)
	for i in 4:
		var r := Rect2(vw.x * 0.07 + 110 + i * 130, 84, 120, 40)
		ui.draw_style_box(sbx[["green", "blue", "yellow", "red"][i] if i == diff else "grey"], r)
		_txt(DF_N[i], r.position + Vector2(0, 29), 22, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([r, "D%d" % i])
	var cw: float = vw.x * 0.86 / 6.0
	for i in NL:
		var r := Rect2(vw.x * 0.07 + (i % 6) * cw, 140 + (i / 6) * 150, cw - 12, 138)
		var lock: bool = i >= unlocked
		var col := "grey" if lock else ("red" if LEVELS[i].boss >= 0 else "blue")
		ui.draw_style_box(sbx[col], r)
		_txt(str(i + 1), r.position + Vector2(0, 46), 38, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(LEVELS[i].n if not lock else "مقفلة", r.position + Vector2(0, 76), 16, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(MIS_N[LEVELS[i].type] if not lock else "", r.position + Vector2(0, 98), 14, Color(0.85, 0.95, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("★".repeat(stars[i]) + "☆".repeat(3 - stars[i]), r.position + Vector2(0, 126), 22, Color(1, 0.85, 0.2), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([r, "L%d" % i])
	var rh := Rect2(vw.x * 0.07, vw.y - 120, 240, 70)
	var rj := Rect2(vw.x * 0.07 + 260, vw.y - 120, 240, 70)
	ui.draw_style_box(sbx["green"], rh)
	_txt("تعاون: استضافة", rh.position + Vector2(0, 45), 24, Color.WHITE, rh.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	ui.draw_style_box(sbx["yellow"], rj)
	_txt("تعاون: انضمام", rj.position + Vector2(0, 45), 24, Color.WHITE, rj.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rh, "host"])
	menu_rects.append([rj, "join"])
	var rb := Rect2(vw.x - 170, vw.y - 120, 150, 70)
	ui.draw_style_box(sbx["grey"], rb)
	_txt("رجوع", rb.position + Vector2(0, 46), 24, Color.WHITE, rb.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rb, "back"])
	_txt(net_wait, Vector2(vw.x * 0.07 + 520, vw.y - 72), 20, Color(0.8, 1, 0.8))
	if net == 2:
		_txt("أنت اللاعب الثاني — المضيف يختار المرحلة", Vector2(0, vw.y - 20), 22, Color(1, 0.9, 0.5), vw.x, HORIZONTAL_ALIGNMENT_CENTER)

func _hud_draw(vw: Vector2) -> void:
	var L = LEVELS[lv]
	_txt("%s   ⏱ %d   ⚔ %d" % [L.n, int(endless_t) if lv == 13 else int(max(0.0, round_t if bomb == null else bomb.t)), _alive(1)], Vector2(0, 38), 28, Color.WHITE, vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	for e in ents:
		if e.type == "boss" and e.alive:
			var f: float = clampf(e.hp / e.max, 0.0, 1.0)
			ui.draw_rect(Rect2(vw.x * 0.25, 52, vw.x * 0.5, 16), Color(0, 0, 0, 0.6))
			ui.draw_rect(Rect2(vw.x * 0.25, 52, vw.x * 0.5 * f, 16), Color(0.9, 0.25, 0.2))
	var hpw: float = 220.0 * clampf(player.hp / player.max, 0.0, 1.0)
	ui.draw_rect(Rect2(20, vw.y - 50, 220, 18), Color(0, 0, 0, 0.5))
	ui.draw_rect(Rect2(20, vw.y - 50, hpw, 18), Color(0.3, 0.8, 0.4))
	_txt("%s  %d/%d" % [WEAP[player.wp].n, player.ammo, WEAP[player.wp].m] + ("  ⟳" if player.rl > 0.0 else ""), Vector2(20, vw.y - 62), 24)
	_txt("رصيد %d   وميض %d   دخان %d   قصف %d" % [credits, gad.flash, gad.smoke, gad.air], Vector2(20, 70), 22)
	if inf:
		_ex_hud(vw)
	else:
		_minimap(vw)
	if msg_t > 0.0:
		_txt(msg, Vector2(0, vw.y * 0.3), 32, Color(1, 0.95, 0.6), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	var fr := _br(190, 190, 160, 160)
	btns["fire"] = fr
	var fc := fr.get_center()
	ui.draw_circle(fc, fr.size.x * 0.5, Color(0.55, 0.08, 0.08, 0.9))
	ui.draw_circle(fc, fr.size.x * 0.45, Color(0.9, 0.2, 0.18, 0.9))
	ui.draw_arc(fc, fr.size.x * 0.45, 0, TAU, 32, Color(1, 0.7, 0.6, 0.8), 3.0)
	_txt("أطلق", fr.position + Vector2(0, fr.size.y * 0.58), 30, Color.WHITE, fr.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if ltype == "plant":
		_btn("act", _br(350, 140, 140, 100), "زرع/فكّ", "yellow")
	_btn("veh", _br(350, 250, 140, 90), "ركوب" if player.veh == null else "انزل", "green")
	_btn("reload", _br(190, 270, 160, 70), "تلقيم", "blue")
	_btn("flash", _br(500, 110, 110, 80), "وميض", "grey")
	_btn("smoke", _br(500, 200, 110, 80), "دخان", "grey")
	_btn("air", _br(500, 290, 110, 80), "قصف", "red")
	_btn("mine", _br(500, 380, 110, 80), "لغم %d" % gad.mine, "yellow")
	for i in 4:
		var abr := Rect2(vw.x - 120.0 * ui_scale, (76.0 + i * 58.0) * ui_scale, 100.0 * ui_scale, 50.0 * ui_scale)
		_btn("ab%d" % i, abr, AB_N[i] if ab_cd[i] <= 0.0 else str(int(ab_cd[i]) + 1), "green" if ab_cd[i] <= 0.0 else "grey")
	if streak >= 2:
		_txt("سلسلة ×%d" % streak, Vector2(vw.x * 0.5 - 90, 100), 26, Color(1, 0.7, 0.2))
	if joy_id != -1:
		ui.draw_arc(joy_o, 80.0, 0, TAU, 32, Color(1, 1, 1, 0.4), 3.0)
		ui.draw_circle(joy_o + mv * 80.0, 26.0, Color(1, 1, 1, 0.5))
	if aim_id != -1:
		ui.draw_arc(aim_o, 80.0, 0, TAU, 32, Color(1, 0.5, 0.4, 0.4), 3.0)
		ui.draw_circle(aim_o + aim_v * 80.0, 26.0, Color(1, 0.5, 0.4, 0.6))
	if state == "shop":
		ui.draw_rect(Rect2(vw.x * 0.1, 90, vw.x * 0.8, vw.y - 150), Color(0, 0, 0, 0.72))
		_txt("المتجر — يبدأ بعد %d ث" % int(st_t), Vector2(0, 135), 34, Color(1, 0.9, 0.5), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
		if net == 2:
			_txt("المضيف يجهّز المتجر…", Vector2(0, 260), 28, Color.WHITE, vw.x, HORIZONTAL_ALIGNMENT_CENTER)
			return
		var items := [["smg", "رشاش 400"], ["rifle", "مدفع بعيد 700"], ["shotgun", "شوزن 500"], ["rocket", "صاروخ 900"], ["flame", "لهب 800"], ["minigun", "دوّار 1100"], ["laser", "ليزر 1300"], ["rail", "مغناطيسي 1800"], ["mortar", "هاون 1500"], ["flash", "وميض 150"], ["smoke", "دخان 150"], ["armor", "درع 300"], ["air", "قصف 250"], ["mine", "لغم 120"], ["dmg", "قوة +25% 500"], ["start", "ابدأ الآن"]]
		for i in items.size():
			var r := Rect2(vw.x * 0.1 + 20 + (i % 4) * (vw.x * 0.8 - 40) / 4.0, 140 + (i / 4) * 62, (vw.x * 0.8 - 70) / 4.0, 54)
			var owned_it: bool = items[i][0] in owned or (items[i][0] == "armor" and armor) or (items[i][0] == "dmg" and dmg_up)
			ui.draw_style_box(sbx["green" if owned_it else "blue"], r)
			_txt(items[i][1] + (" ✓" if owned_it else ""), r.position + Vector2(0, 36), 20, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			shop_rects.append([r, items[i][0]])

func _minimap(vw: Vector2) -> void:
	var o := Vector2(12, 96)
	var k := 0.09
	ui.draw_rect(Rect2(o, Vector2(W, H) * k), Color(0, 0, 0, 0.5))
	for w in walls:
		var rc: Rect2 = w
		ui.draw_rect(Rect2(o + rc.position * k, rc.size * k), Color(0.6, 0.6, 0.6, 0.8))
	for e in ents:
		if e.alive:
			ui.draw_circle(o + e.pos * k, 3.0 if e.type != "boss" else 5.0, Color(0.3, 0.6, 1) if e.team == 0 else Color(1, 0.3, 0.25))
	if bomb != null:
		ui.draw_circle(o + bomb.pos * k, 3.0, Color(1, 0.9, 0.1))

func _hero(ci: CanvasItem, p: Vector2, sk: String, w: float, rot: float, mh := 1000.0) -> void:
	var t: Texture2D = art["t_" + sk]
	var sz := t.get_size()
	var k: float = minf(w / sz.x, mh / sz.y)
	ci.draw_set_transform(p, rot, Vector2(k, k))
	ci.draw_texture(t, -sz / 2.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _bgfill(vw: Vector2) -> void:
	var t: Texture2D = art["menu_bg"]
	var sz := t.get_size()
	var k: float = maxf(vw.x / sz.x, vw.y / sz.y)
	ui.draw_texture_rect(t, Rect2((vw - sz * k) / 2.0, sz * k), false)
	ui.draw_rect(Rect2(Vector2.ZERO, vw), Color(0, 0, 0, 0.35))
	ui.draw_rect(Rect2(0, 0, vw.x, 70), Color(0, 0, 0, 0.45))
	for i in 24:
		ui.draw_circle(Vector2(fposmod(i * 83.0 + tt * (20.0 + i % 4 * 9.0), vw.x), fposmod(i * 57.0 - tt * (12.0 + i % 3 * 6.0), vw.y)), 1.5 + i % 3, Color(1, 0.9, 0.6, 0.2))

func _title_draw(vw: Vector2) -> void:
	_bgfill(vw)
	var gold := Color(1, 0.82, 0.3)
	ui.draw_texture_rect(art["coin"], Rect2(20, 14, 40, 40), false)
	_txt("%d" % credits, Vector2(68, 44), 26, gold)
	_txt("★ %d" % stars.reduce(func(a, b): return a + b, 0), Vector2(200, 44), 24, Color(1, 0.95, 0.6))
	_txt("فرقة التفكيك", Vector2(0, 50), 38 + int(sin(tt * 2.0) * 2.0), gold, vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	ui.draw_rect(Rect2(vw.x * 0.5 - 150, 60, 300, 2), Color(1, 0.8, 0.3, 0.6))
	var c := Vector2(vw.x * 0.5, vw.y * 0.52)
	ui.draw_rect(Rect2(c.x - 150, c.y + 96, 300, 54), Color(0, 0, 0, 0.5))
	_txt(pname, Vector2(0, c.y + 122), 26, Color(1, 0.92, 0.55), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	_txt("الرتبة: " + _rank(), Vector2(0, c.y + 144), 18, Color(0.8, 0.9, 1), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	_txt(TIPS[int(tt / 5.0) % TIPS.size()], Vector2(0, vw.y - 14), 18, Color(1, 1, 1, 0.75), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	ui.draw_circle(c + Vector2(0, 60), 190.0, Color(1, 0.75, 0.25, 0.10))
	ui.draw_rect(Rect2(c.x - 230, c.y + 78, 460, 6), Color(1, 0.8, 0.3, 0.5))
	for j in 26:
		var u5: float = fposmod(tt * (0.05 + (j % 5) * 0.012) + j * 0.137, 1.0)
		ui.draw_circle(Vector2(fposmod(j * 97.0 + sin(tt + j) * 30.0, vw.x), vw.y - u5 * vw.y), 1.5 + (j % 3), Color(1, 0.7 + (j % 3) * 0.1, 0.3, 0.55 * sin(u5 * PI)))
	_hero(ui, c + Vector2(0, sin(tt * 1.6) * 5.0), SK_C[skin], 420.0, sin(tt * 0.7) * 0.05, 260.0)
	var side := [["T_garage", "المتجر", "yellow"], ["T_village", "القرية", "green"], ["T_upg", "ترقية", "grey"], ["T_mymap", "خريطتي", "grey"], ["T_edit", "المحرر", "grey"], ["T_coop", "تعاون", "blue"], ["T_arms", "الترسانة", "red"]]
	for i in side.size():
		var r := Rect2(18, 70 + i * 62, 168, 55)
		ui.draw_style_box(sbx[side[i][2]], r)
		_txt(side[i][1], r.position + Vector2(0, 37), 25, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([r, side[i][0]])
	var rp := Rect2(vw.x - 290, vw.y - 170, 262, 100)
	ui.draw_style_box(sbx["yellow"], rp)
	_txt("ابدأ المعركة", rp.position + Vector2(0, 64), 36, Color(0.15, 0.1, 0.0), rp.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rp, "T_campaign"])
	var re := Rect2(vw.x - 290, vw.y - 282, 262, 80)
	ui.draw_style_box(sbx["red"], re)
	_txt("بقاء لا نهائي", re.position + Vector2(0, 52), 28, Color.WHITE, re.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([re, "T_endless"])
	var rx := Rect2(vw.x - 290, vw.y - 394, 262, 80)
	ui.draw_style_box(sbx["green"], rx)
	_txt("المغامرة الكبرى", rx.position + Vector2(0, 52), 26, Color.WHITE, rx.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rx, "T_explore"])
	var rq := Rect2(vw.x - 200, 14, 90, 46)
	ui.draw_style_box(sbx["grey"], rq)
	_txt("خروج", rq.position + Vector2(0, 33), 22, Color.WHITE, rq.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rq, "T_quit"])

func _garage_draw(vw: Vector2) -> void:
	_bgfill(vw)
	_txt("المتجر والكراج", Vector2(0, 50), 34, Color(1, 0.88, 0.45), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	ui.draw_texture_rect(art["coin"], Rect2(20, 14, 40, 40), false)
	_txt("%d" % credits, Vector2(68, 44), 26, Color(1, 0.82, 0.3))
	for i in 8:
		var r := Rect2(vw.x * 0.03 + (i % 4) * vw.x * 0.24, 70 + (i / 4) * 204, vw.x * 0.225, 196)
		ui.draw_style_box(sbx["green" if i == skin else ("blue" if i in tk_owned else "grey")], r)
		_hero(ui, r.position + Vector2(r.size.x / 2.0, 58), SK_C[i], r.size.x - 30.0, sin(tt + i) * 0.05, 84.0)
		_txt(SK_N[i] + " — " + TK[i][5], r.position + Vector2(0, 118), 22, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("❤%d%%  ⚡%d%%  ✸%d%%" % [TK[i][0] * 100, TK[i][1] * 100, TK[i][2] * 100], r.position + Vector2(0, 148), 18, Color(0.85, 0.95, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var st := "مستخدمة" if i == skin else ("اضغط للاستخدام" if i in tk_owned else "شراء %d" % TK[i][4])
		_txt(st, r.position + Vector2(0, 180), 20, Color(1, 0.9, 0.5), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([r, "G%d" % i])
	var rb := Rect2(vw.x - 150, vw.y - 62, 130, 48)
	ui.draw_style_box(sbx["blue"], rb)
	_txt("رجوع", rb.position + Vector2(0, 34), 24, Color.WHITE, rb.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rb, "back"])

func _rank() -> String:
	var sc: int = stars.reduce(func(a, b): return a + b, 0) + best_ring * 2 + int(best_end / 30)
	return RANKS[clampi(int(sc / 8), 0, RANKS.size() - 1)]

func _arms_draw(vw: Vector2) -> void:
	_bgfill(vw)
	_txt("الترسانة", Vector2(0, 46), 36, Color(1, 0.88, 0.45), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	ui.draw_texture_rect(art["coin"], Rect2(20, 10, 38, 38), false)
	_txt("%d" % credits, Vector2(64, 40), 26, Color(1, 0.82, 0.3))
	for i in WL.size():
		var k: String = WL[i]
		var w = WEAP[k]
		var r := Rect2(vw.x * 0.02 + (i % 5) * vw.x * 0.196, 62 + (i / 5) * 178, vw.x * 0.186, 170)
		var eq: bool = k == wsel
		ui.draw_style_box(sbx["green" if eq else ("blue" if k in owned else "grey")], r)
		_tank_on(ui, r.position + Vector2(r.size.x * 0.4, 38), 0.0, 0.0, SK_C[skin], int(w.b), 0.6, Color.WHITE, WSK[wsk][2])
		_txt(w.n, r.position + Vector2(0, 86), 20, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var lvl: int = wup.get(k, 0)
		_txt("ضرر %d · %.1f/ث" % [int(w.d * (1.0 + 0.15 * lvl)), 1.0 / maxf(0.03, w.r)], r.position + Vector2(0, 108), 15, Color(0.85, 0.95, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("مستخدم" if eq else ("اضغط للاستخدام" if k in owned else "شراء %d" % w.c), r.position + Vector2(0, 130), 17, Color(1, 0.9, 0.5), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([Rect2(r.position, Vector2(r.size.x, 134)), "WB%d" % i])
		var ru := Rect2(r.position + Vector2(8, 138), Vector2(r.size.x - 16, 26))
		ui.draw_style_box(sbx["yellow"] if (k in owned and lvl < 5) else sbx["grey"], ru)
		_txt(("تطوير %d/5 · %d" % [lvl, 250 * (lvl + 1)]) if lvl < 5 else "أقصى تطوير", ru.position + Vector2(0, 20), 16, Color(0.15, 0.1, 0.0) if (k in owned and lvl < 5) else Color.WHITE, ru.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([ru, "WU%d" % i])
	_txt("سكنات السلاح (لون الفوهة والرصاص)", Vector2(0, 432), 20, Color(1, 0.9, 0.6), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	for j in WSK.size():
		var rs := Rect2(vw.x * 0.03 + j * vw.x * 0.16, 442, vw.x * 0.15, 58)
		ui.draw_style_box(sbx["green" if j == wsk else ("blue" if j in wsk_own else "grey")], rs)
		ui.draw_circle(rs.position + Vector2(18, 20), 8.0, WSK[j][1])
		_txt(WSK[j][0], rs.position + Vector2(14, 24), 18, Color.WHITE, rs.size.x - 20, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("مستخدم" if j == wsk else ("اضغط" if j in wsk_own else "%d" % WSK[j][3]), rs.position + Vector2(0, 49), 15, Color(1, 0.9, 0.5), rs.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([rs, "WS%d" % j])
	var rb := Rect2(vw.x - 150, vw.y - 62, 130, 48)
	ui.draw_style_box(sbx["blue"], rb)
	_txt("رجوع", rb.position + Vector2(0, 34), 24, Color.WHITE, rb.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rb, "back"])

func _name_edit() -> void:
	if typing:
		return
	typing = true
	var cl := CanvasLayer.new()
	cl.layer = 60
	add_child(cl)
	var le := LineEdit.new()
	le.text = pname
	le.max_length = 16
	le.position = Vector2(340, 200)
	le.size = Vector2(600, 80)
	le.add_theme_font_size_override("font_size", 36)
	cl.add_child(le)
	var done := func(t: String):
		if not typing:
			return
		typing = false
		var nt := t.strip_edges()
		if nt != "":
			pname = nt
			_save_cfg()
		cl.queue_free()
	le.text_submitted.connect(done)
	le.focus_exited.connect(func(): done.call(le.text))
	le.grab_focus()

func _vil_rate() -> float:
	return 30.0 + 40.0 * vil[0]

func _vil_cap() -> float:
	return 2.0 + 2.0 * vil[1]

func _vil_tick() -> void:
	var now := Time.get_unix_time_from_system()
	if vil_t <= 0.0 or vil_t > now:
		vil_t = now
		_save_cfg()

func _vil_pending() -> int:
	var now := Time.get_unix_time_from_system()
	var h: float = clampf((now - vil_t) / 3600.0, 0.0, _vil_cap())
	return int(h * _vil_rate())

func _vil_collect() -> void:
	var g := _vil_pending()
	if g > 0:
		credits += g
		vil_t = Time.get_unix_time_from_system()
		play("ok")
		say("حصلت على %d" % g, 1.5)
		_save_cfg()

func _village_draw(vw: Vector2) -> void:
	_bgfill(vw)
	_txt("القرية", Vector2(0, 50), 36, Color(1, 0.88, 0.45), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	ui.draw_texture_rect(art["coin"], Rect2(20, 14, 40, 40), false)
	_txt("%d" % credits, Vector2(68, 44), 26, Color(1, 0.82, 0.3))
	var rc := Rect2(vw.x * 0.5 - 190, 70, 380, 70)
	ui.draw_style_box(sbx["yellow"], rc)
	_txt("اجمع الدخل: %d  (%d/س، سعة %d س)" % [_vil_pending(), int(_vil_rate()), int(_vil_cap())], rc.position + Vector2(0, 44), 22, Color(0.15, 0.1, 0), rc.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rc, "VC"])
	for i in 5:
		var r := Rect2(vw.x * 0.03 + i * vw.x * 0.19, 160, vw.x * 0.18, 250)
		ui.draw_style_box(sbx["blue" if vil[i] > 0 else "grey"], r)
		_txt(VB[i][0], r.position + Vector2(0, 40), 28, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(VB[i][1], r.position + Vector2(0, 76), 20, Color(0.85, 0.95, 1), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("●".repeat(vil[i]) + "○".repeat(5 - vil[i]), r.position + Vector2(0, 130), 30, Color(1, 0.85, 0.2), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("المستوى %d/5" % vil[i], r.position + Vector2(0, 170), 20, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("ترقية %d" % (150 * (vil[i] + 1) * (vil[i] + 1)) if vil[i] < 5 else "أقصى مستوى", r.position + Vector2(0, 220), 22, Color(0.9, 1, 0.9), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([r, "V%d" % i])
	var rb := Rect2(vw.x - 150, vw.y - 62, 130, 48)
	ui.draw_style_box(sbx["blue"], rb)
	_txt("رجوع", rb.position + Vector2(0, 34), 24, Color.WHITE, rb.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rb, "back"])

func _nav(k: String) -> void:
	play("click")
	if k == "T_campaign" or k == "T_coop":
		state = "menu"
	elif k == "T_mymap":
		if ed_en.is_empty():
			say("ابنِ خريطة فيها عدو أولًا من المحرر", 2.5)
		else:
			_start_level(12)
	elif k == "T_edit":
		state = "edit"
	elif k == "T_garage":
		state = "garage"
	elif k == "T_endless":
		_start_level(13)
	elif k == "T_explore":
		_start_level(14)
	elif k == "T_upg":
		state = "upg"
	elif k.begins_with("U"):
		var ui_i := int(k.substr(1))
		var cost: int = 300 * (up[ui_i] + 1)
		if up[ui_i] < 5 and credits >= cost:
			credits -= cost
			up[ui_i] += 1
			play("ok")
			_save_cfg()
	elif k == "T_arms":
		state = "arms"
		play("open")
	elif k.begins_with("WB"):
		var wk: String = WL[int(k.substr(2))]
		if wk in owned:
			wsel = wk
			play("ok")
		elif credits >= WEAP[wk].c:
			credits -= WEAP[wk].c
			owned.append(wk)
			wsel = wk
			play("buy")
		else:
			say("رصيدك لا يكفي", 1.5)
		_save_cfg()
	elif k.begins_with("WU"):
		var wk2: String = WL[int(k.substr(2))]
		var lv2: int = wup.get(wk2, 0)
		var wc: int = 250 * (lv2 + 1)
		if wk2 in owned and lv2 < 5 and credits >= wc:
			credits -= wc
			wup[wk2] = lv2 + 1
			play("upg")
			_save_cfg()
		else:
			play("err")
	elif k.begins_with("WS"):
		var si := int(k.substr(2))
		if si in wsk_own:
			wsk = si
			play("ok")
		elif credits >= WSK[si][3]:
			credits -= WSK[si][3]
			wsk_own.append(si)
			wsk = si
			play("buy")
		else:
			say("رصيدك لا يكفي", 1.5)
			play("err")
		_save_cfg()
	elif k == "T_quit":
		get_tree().quit()
	elif k.begins_with("G"):
		var gi := int(k.substr(1))
		if gi in tk_owned:
			skin = gi
		elif credits >= TK[gi][4]:
			credits -= TK[gi][4]
			tk_owned.append(gi)
			skin = gi
			play("ok")
		else:
			say("رصيدك لا يكفي", 1.5)
			play("err")
		_save_cfg()
	elif k == "T_village":
		_vil_tick()
		state = "village"
	elif k == "VC":
		_vil_collect()
	elif k.begins_with("V"):
		var vi := int(k.substr(1))
		var vc: int = 150 * (vil[vi] + 1) * (vil[vi] + 1)
		if vil[vi] < 5 and credits >= vc:
			credits -= vc
			vil[vi] += 1
			play("ok")
			_save_cfg()
	elif k == "back":
		state = "title"

func _ed_save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("m", "w", ed_walls)
	cf.set_value("m", "e", ed_en)
	cf.save("user://sq2_map.cfg")

func _ed_load() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://sq2_map.cfg") == OK:
		ed_walls = cf.get_value("m", "w", {})
		ed_en = cf.get_value("m", "e", {})

func _edit_btn(b: String) -> void:
	var k := b.substr(2)
	if k == "copy":
		DisplayServer.clipboard_set("SQ2:" + Marshalls.utf8_to_base64(var_to_str({"w": ed_walls, "e": ed_en})))
		say("نُسخ كود الخريطة — أرسله لصديقك", 2.5)
	elif k == "paste":
		_ed_import(DisplayServer.clipboard_get())
	elif k == "clear":
		ed_walls = {}
		ed_en = {}
	elif k == "play":
		if ed_en.is_empty():
			say("ضع عدوًا واحدًا على الأقل", 2.0)
		else:
			_ed_save()
			_start_level(12)
	elif k == "back":
		_ed_save()
		cam.zoom = Vector2(1.1, 1.1)
		state = "title"
	else:
		ed_tool = k

func _edit_at(p: Vector2) -> void:
	var vw := get_viewport().get_visible_rect().size
	if p.y > vw.y - 84.0:
		return
	var w: Vector2 = (p - vw / 2.0) / cam.zoom.x + cam.position
	var g := Vector2i(int(floor(w.x / 40.0)), int(floor(w.y / 40.0)))
	if g.x < 6 or g.x > 38 or g.y < 1 or g.y > 20:
		return
	if ed_tool == "erase":
		ed_walls.erase(g)
		ed_en.erase(g)
	elif ed_tool == "wall" or ed_tool == "crate":
		ed_walls[g] = 1 if ed_tool == "wall" else 2
		ed_en.erase(g)
	else:
		ed_en[g] = ed_tool
		ed_walls.erase(g)

func _edit_ui(vw: Vector2) -> void:
	ui.draw_rect(Rect2(0, vw.y - 88, vw.x, 88), Color(0, 0, 0, 0.75))
	var items := [["wall", "جدار"], ["crate", "صندوق"], ["patrol", "دورية"], ["heavy", "ثقيل"], ["turret", "برج"], ["sniper", "قناص"], ["drone", "درون"], ["orb", "كرة"], ["hexer", "سداسي"], ["erase", "ممحاة"], ["copy", "نسخ"], ["paste", "لصق"], ["clear", "مسح"], ["play", "تشغيل"], ["back", "رجوع"]]
	var bw: float = vw.x / items.size()
	for i in items.size():
		var k: String = items[i][0]
		var col := "grey"
		if k == ed_tool:
			col = "green"
		elif k == "play":
			col = "blue"
		elif k == "back" or k == "clear":
			col = "red"
		_btn("e_" + k, Rect2(i * bw + 3, vw.y - 80, bw - 6, 72), items[i][1], col)
	_txt("محرر الخرائط — المس أو اسحب للرسم (المنطقة الزرقاء مكان فريقك)", Vector2(0, 40), 24, Color(1, 0.95, 0.6), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	if msg_t > 0.0:
		_txt(msg, Vector2(0, vw.y * 0.35), 32, Color(1, 0.6, 0.5), vw.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_edit() -> void:
	var m = MAPS[0]
	_bg_set(0)
	draw_rect(Rect2(0, 0, 240, H), Color(0.2, 0.5, 1, 0.18))
	for x in range(0, int(W) + 1, 40):
		draw_line(Vector2(x, 0), Vector2(x, H), Color(0, 0, 0, 0.12), 1.0)
	for y in range(0, int(H) + 1, 40):
		draw_line(Vector2(0, y), Vector2(W, y), Color(0, 0, 0, 0.12), 1.0)
	draw_rect(Rect2(0, 0, W, 20), m.wall)
	draw_rect(Rect2(0, H - 20, W, 20), m.wall)
	draw_rect(Rect2(0, 0, 20, H), m.wall)
	draw_rect(Rect2(W - 20, 0, 20, H), m.wall)
	for k in ed_walls:
		var r := Rect2(k.x * 40.0, k.y * 40.0, 40, 40)
		if ed_walls[k] == 1:
			draw_rect(r, m.wall)
			draw_rect(r.grow(-3), m.wall.lightened(0.12))
		else:
			_crate(r, true)
	for k in ed_en:
		var t: String = ed_en[k]
		var uv = UV[t]
		if t in ["drone", "orb", "hexer"]:
			_machine({"pos": (Vector2(k) + Vector2(0.5, 0.5)) * 40.0, "ang": PI, "type": t}, Color.WHITE)
		else:
			_tank((Vector2(k) + Vector2(0.5, 0.5)) * 40.0, PI, PI, EC[t], uv[1], uv[0] * 0.8)

func _upg_draw(vw: Vector2) -> void:
	_bgfill(vw)
	_txt("ترقية الدبابة — رصيد %d" % credits, Vector2(0, 70), 38, Color(1, 0.88, 0.45), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	_txt("أفضل صمود: %d ثانية" % best_end, Vector2(0, 110), 22, Color(0.8, 0.9, 1), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		var r := Rect2(vw.x * 0.06 + i * vw.x * 0.31, 140, vw.x * 0.28, 250)
		ui.draw_style_box(sbx["blue"], r)
		_txt(UP_N[i], r.position + Vector2(0, 50), 26, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("●".repeat(up[i]) + "○".repeat(5 - up[i]), r.position + Vector2(0, 110), 34, Color(1, 0.85, 0.2), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("المستوى %d/5" % up[i], r.position + Vector2(0, 150), 22, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("اضغط للترقية: %d" % (300 * (up[i] + 1)) if up[i] < 5 else "أقصى مستوى", r.position + Vector2(0, 215), 24, Color(0.9, 1, 0.9), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		menu_rects.append([r, "U%d" % i])
	var rb := Rect2(vw.x / 2 - 100, vw.y - 110, 200, 70)
	ui.draw_style_box(sbx["grey"], rb)
	_txt("رجوع", rb.position + Vector2(0, 46), 28, Color.WHITE, rb.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	menu_rects.append([rb, "back"])

func _ability(i: int) -> void:
	if net == 2 or state != "live" or ab_cd[i] > 0.0 or not player.alive:
		return
	ab_cd[i] = AB_CD[i] * (1.0 - 0.05 * vil[3])
	if i == 0:
		repair_t = 3.0
		play("repair")
		say("إصلاح طارئ", 1.2)
	elif i == 3:
		if hist.size() > 5:
			var h = hist[0]
			player.pos = h[0]
			player.hp = max(player.hp, h[1])
			hist = []
			rewind_fx = 0.5
			play("rewind")
			say("ترجيع الزمن", 1.2)
	elif i == 1:
		shield_t = 5.0
		play("shield")
		say("الدرع يعمل", 1.2)
	else:
		emp_fx = 0.6
		for e in ents:
			if e.alive and e.team == 1 and e.pos.distance_to(player.pos) < 280.0:
				e["stun"] = 3.0
		play("emp")
		say("نبضة EMP", 1.2)

func _machine(e: Dictionary, tint: Color) -> void:
	var p: Vector2 = e.pos
	var a: float = e.ang
	if e.type == "drone":
		draw_circle(p + Vector2(6, 16), 12.0, Color(0, 0, 0, 0.22))
		for i in 4:
			var d := Vector2.from_angle(a + PI / 4.0 + i * PI / 2.0)
			draw_line(p, p + d * 17.0, Color(0.25, 0.27, 0.3) * tint, 3.0)
			var rc := p + d * 17.0
			draw_circle(rc, 6.0, Color(0.5, 0.55, 0.6, 0.35))
			var ra: float = tt * 40.0 + i
			draw_line(rc + Vector2.from_angle(ra) * 7.0, rc - Vector2.from_angle(ra) * 7.0, Color(0.9, 0.9, 0.95, 0.8), 2.0)
		draw_circle(p, 8.0, Color(0.35, 0.38, 0.42) * tint)
		draw_circle(p + Vector2.from_angle(a) * 4.0, 3.0, Color(1, 0.2, 0.2))
	elif e.type == "orb":
		draw_circle(p + Vector2(5, 7), 16.0, Color(0, 0, 0, 0.25))
		for i in 8:
			var d := Vector2.from_angle(tt * 3.0 + i * TAU / 8.0)
			draw_line(p + d * 14.0, p + d * 22.0, Color(0.8, 0.3, 0.2) * tint, 4.0)
		draw_circle(p, 15.0, Color(0.5, 0.55, 0.6) * tint)
		draw_arc(p, 15.0, 0, TAU, 20, Color(0.25, 0.28, 0.32), 3.0)
		draw_circle(p, 6.0 + sin(tt * 10.0) * 2.0, Color(1, 0.3, 0.2))
	else:
		draw_set_transform(p + Vector2(4, 6), 0.0, Vector2.ONE)
		draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.25))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var pts := PackedVector2Array()
		for i in 6:
			pts.append(p + Vector2.from_angle(i * TAU / 6.0 + a * 0.2) * 26.0)
		draw_colored_polygon(pts, Color(0.15, 0.5, 0.55) * tint)
		draw_polyline(PackedVector2Array(pts + PackedVector2Array([pts[0]])), Color(0.08, 0.25, 0.3), 3.0)
		for i in 3:
			var d := Vector2.from_angle(a + (i - 1) * 0.35)
			draw_line(p + d * 8.0, p + d * 34.0, Color(0.2, 0.22, 0.25), 7.0)
		draw_circle(p, 9.0, Color(0.3, 0.8, 0.85) * tint)

func _ed_import(code: String) -> void:
	if not code.begins_with("SQ2:"):
		say("لا يوجد كود خريطة في الحافظة", 2.5)
		return
	var d = str_to_var(Marshalls.base64_to_utf8(code.substr(4)))
	if typeof(d) != TYPE_DICTIONARY or not d.has("w") or not d.has("e") or d.w.size() > 900 or d.e.size() > 60:
		say("الكود غير صالح", 2.5)
		return
	var nw := {}
	var ne := {}
	for k in d.w:
		if typeof(k) == TYPE_VECTOR2I and (d.w[k] == 1 or d.w[k] == 2) and k.x >= 6 and k.x <= 38 and k.y >= 1 and k.y <= 20:
			nw[k] = d.w[k]
	for k in d.e:
		if typeof(k) == TYPE_VECTOR2I and str(d.e[k]) in ["patrol", "heavy", "turret", "sniper", "drone", "orb", "hexer"] and k.x >= 6 and k.x <= 38 and k.y >= 1 and k.y <= 20:
			ne[k] = str(d.e[k])
	ed_walls = nw
	ed_en = ne
	say("تم استيراد الخريطة", 2.0)

const PAL := {"blue": [Color(0.2, 0.4, 0.82), Color(0.5, 0.85, 1.0)], "green": [Color(0.25, 0.5, 0.25), Color(0.7, 1.0, 0.45)], "sand": [Color(0.7, 0.58, 0.36), Color(1.0, 0.9, 0.55)], "red": [Color(0.72, 0.2, 0.2), Color(1.0, 0.55, 0.4)], "dark": [Color(0.24, 0.26, 0.3), Color(0.9, 0.35, 0.35)], "grey": [Color(0.4, 0.42, 0.47), Color(0.9, 0.5, 0.2)], "twin": [Color(0.55, 0.15, 0.15), Color(1.0, 0.3, 0.3)], "gold": [Color(0.75, 0.58, 0.15), Color(1.0, 0.9, 0.4)]}
const GR := [Color(0.80, 0.70, 0.50), Color(0.34, 0.37, 0.42), Color(0.38, 0.50, 0.35)]

func _apply_vol() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol, 0.001)))

func _mixw(parts: Array, dur: float) -> AudioStreamWAV:
	var n := int(22050 * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for pt in parts:
		var s0 := int(float(pt[2]) * 22050.0)
		var s1 := mini(n, int(float(pt[3]) * 22050.0))
		var ln := maxi(1, s1 - s0)
		var ph := 0.0
		var ls := 0.0
		var lp: float = pt[6]
		for i in range(s0, s1):
			var u := float(i - s0) / ln
			ph += TAU * lerpf(float(pt[0]), float(pt[1]), u) / 22050.0
			var r := randf() * 2.0 - 1.0
			if lp > 0.0:
				ls += (r - ls) * lp
				r = ls * 2.5
			var env := pow(1.0 - u, 2.0) * minf(1.0, (i - s0) / 60.0)
			buf[i] += (sin(ph) * (1.0 - float(pt[4])) + r * float(pt[4])) * env * float(pt[5])
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		d.encode_s16(i * 2, int(clampf(buf[i] * 0.8, -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = d
	return w

func _sw(f0: float, f1: float, dur: float, noise: float) -> AudioStreamWAV:
	var n := int(22050 * dur)
	var d := PackedByteArray()
	d.resize(n * 2)
	var ph := 0.0
	for i in n:
		var u := float(i) / n
		ph += TAU * lerpf(f0, f1, u) / 22050.0
		var v := (sin(ph) * (1.0 - noise) + (randf() * 2.0 - 1.0) * noise) * pow(1.0 - u, 2.0) * 0.7
		d.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = d
	return w

func _pl(pts: Array, k: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in pts:
		o.append(Vector2(q[0], q[1]) * k)
	return o

func _tank_on(ci: CanvasItem, p: Vector2, bang: float, tang: float, c: String, bn: int, sc: float, tint := Color.WHITE, wc := Color(0, 0, 0, 0), only_tur := false) -> void:
	if TP.has(c) and art.has("h_" + c):
		var tp: Array = TP[c]
		var f: float = 80.0 * sc * 0.95 / float(tp[2])
		var hs := Vector2(tp[0], tp[1]) / 2.0
		if not only_tur:
			ci.draw_set_transform(p + Vector2(7, 9) * sc * 2.0, bang, Vector2(f, f))
			ci.draw_texture(art["h_" + c], -hs, Color(0, 0, 0, 0.38 * tint.a))
			ci.draw_set_transform(p, bang, Vector2(f, f))
			ci.draw_texture(art["h_" + c], -hs, tint)
		ci.draw_set_transform(p + Vector2(3, 5) * sc * 2.0, tang, Vector2(f, f))
		ci.draw_texture(art["u_" + c], -hs, Color(0, 0, 0, 0.25 * tint.a))
		ci.draw_set_transform(p, tang, Vector2(f, f))
		ci.draw_texture(art["u_" + c], -hs, tint)
		if wc.a > 0.0:
			ci.draw_set_transform(p, tang, Vector2.ONE)
			ci.draw_circle(Vector2(hs.x * f * 0.98, 0), 3.5 * sc * 2.0, wc)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if c == "gold":
			for j in 3:
				var a3: float = tt * 2.0 + j * 2.1
				ci.draw_circle(p + Vector2.from_angle(a3) * 34.0 * sc, 2.5 * sc, Color(1, 0.95, 0.5, 0.5 + 0.4 * sin(tt * 6.0 + j)))
		return
	var pal: Array = PAL[c]
	var mc: Color = pal[0] * tint
	var ac: Color = pal[1] * tint
	var k: float = sc * 0.95
	var dk := Color(0.1, 0.11, 0.13) * tint
	ci.draw_set_transform(p + Vector2(5, 7) * sc * 2.0, bang, Vector2.ONE)
	ci.draw_colored_polygon(_pl([[-38, -30], [38, -30], [40, 30], [-38, 30]], k), Color(0, 0, 0, 0.25 * tint.a))
	ci.draw_set_transform(p, bang, Vector2.ONE)
	var ph: float = fposmod(p.dot(Vector2.from_angle(bang)), 10.0)
	for side in [-1.0, 1.0]:
		ci.draw_rect(Rect2(-38 * k, (-30.0 if side < 0 else 16.0) * k, 76 * k, 14 * k), dk)
		for i in 8:
			var x: float = (-36.0 + fposmod(i * 10.0 + ph, 76.0)) * k
			ci.draw_line(Vector2(x, (-30.0 if side < 0 else 16.0) * k), Vector2(x, (-16.0 if side < 0 else 30.0) * k), Color(0.3, 0.32, 0.36, tint.a), 1.5 * k)
	ci.draw_colored_polygon(_pl([[-34, -18], [26, -18], [38, -8], [38, 8], [26, 18], [-34, 18], [-38, 10], [-38, -10]], k), mc)
	ci.draw_colored_polygon(_pl([[-28, -13], [22, -13], [32, -6], [32, 6], [22, 13], [-28, 13]], k), mc.lightened(0.14))
	ci.draw_rect(Rect2(-30 * k, -3 * k, 40 * k, 6 * k), ac)
	for i in 3:
		ci.draw_line(Vector2(-35 * k, (-8.0 + i * 8.0) * k), Vector2(-28 * k, (-8.0 + i * 8.0) * k), dk, 2.0 * k)
	ci.draw_set_transform(p, tang, Vector2.ONE)
	var gun := Color(0.14, 0.15, 0.18) * tint
	if wc.a > 0.0:
		ac = wc
	if bn == 1:
		ci.draw_rect(Rect2(6 * k, -4 * k, 34 * k, 8 * k), gun)
		ci.draw_rect(Rect2(38 * k, -5 * k, 5 * k, 10 * k), ac)
	elif bn == 2:
		ci.draw_rect(Rect2(6 * k, -8 * k, 30 * k, 5 * k), gun)
		ci.draw_rect(Rect2(6 * k, 3 * k, 30 * k, 5 * k), gun)
		ci.draw_rect(Rect2(34 * k, -9 * k, 4 * k, 18 * k), ac)
	elif bn == 4:
		ci.draw_rect(Rect2(6 * k, -5 * k, 26 * k, 10 * k), gun)
		ci.draw_colored_polygon(_pl([[30, -5], [44, -11], [44, 11], [30, 5]], k), ac)
	elif bn == 5:
		for j in [-1, 0, 1]:
			ci.draw_rect(Rect2(6 * k, (j * 4.5 - 1.5) * k, 40 * k, 3 * k), gun)
		ci.draw_rect(Rect2(32 * k, -8 * k, 4 * k, 16 * k), ac)
	elif bn == 6:
		ci.draw_rect(Rect2(6 * k, -2.5 * k, 52 * k, 5 * k), gun)
		ci.draw_rect(Rect2(20 * k, -1 * k, 30 * k, 2 * k), ac)
		ci.draw_colored_polygon(_pl([[56, -4], [66, 0], [56, 4]], k), ac)
	elif bn == 7:
		ci.draw_rect(Rect2(6 * k, -6 * k, 58 * k, 3 * k), gun)
		ci.draw_rect(Rect2(6 * k, 3 * k, 58 * k, 3 * k), gun)
		for x in [18, 32, 46]:
			ci.draw_rect(Rect2(x * k, -7 * k, 3 * k, 14 * k), ac)
	elif bn == 8:
		ci.draw_rect(Rect2(6 * k, -8 * k, 26 * k, 16 * k), gun)
		ci.draw_rect(Rect2(30 * k, -9 * k, 5 * k, 18 * k), ac)
	else:
		ci.draw_rect(Rect2(6 * k, -3.5 * k, 54 * k, 7 * k), gun)
		ci.draw_rect(Rect2(56 * k, -6 * k, 8 * k, 12 * k), ac)
	ci.draw_circle(Vector2.ZERO, 15 * k, mc.darkened(0.25))
	ci.draw_circle(Vector2.ZERO, 12 * k, mc.lightened(0.22))
	ci.draw_arc(Vector2.ZERO, 14 * k, 0, TAU, 20, ac, 2.0 * k)
	ci.draw_circle(Vector2(-3 * k, 0), 4 * k, dk)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if c == "gold":
		for j in 3:
			var a2: float = tt * 2.0 + j * 2.1
			ci.draw_circle(p + Vector2.from_angle(a2) * 34.0 * sc, 2.5 * sc, Color(1, 0.95, 0.5, 0.5 + 0.4 * sin(tt * 6.0 + j)))

func _ground_static(ci: CanvasItem, idx: int) -> void:
	ci.draw_texture_rect(art["map%d" % idx], Rect2(0, 0, W, H), false)
	ci.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.28))
	for i in 12:
		var rp := Vector2(fposmod(i * 211.0 + idx * 97.0, W - 160.0) + 80.0, fposmod(i * 137.0 + idx * 53.0, H - 160.0) + 80.0)
		var rs: float = 34.0 if i % 3 != 0 else 62.0
		var t: Texture2D = art["rock"] if i % 2 == 0 else art["rock2"]
		ci.draw_set_transform(rp, i * 1.3, Vector2.ONE)
		ci.draw_texture_rect(t, Rect2(-rs / 2, -rs / 2, rs, rs), false, Color(0.75, 0.75, 0.75))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if idx == 0:
		for i in 6:
			var pp := Vector2(fposmod(i * 331.0 + 120.0, W - 200.0) + 100.0, fposmod(i * 277.0 + 60.0, H - 200.0) + 100.0)
			ci.draw_texture_rect(art["palm"], Rect2(pp - Vector2(36, 36), Vector2(72, 72)), false, Color(0.85, 0.85, 0.85))

func _ground_dyn() -> void:
	for i in 5:
		var cx: float = fposmod(i * 410.0 + tt * (14.0 + i * 4.0), W + 600.0) - 300.0
		var cy: float = 120.0 + i * 170.0 + sin(tt * 0.15 + i) * 40.0
		draw_circle(Vector2(cx, cy), 150.0, Color(0, 0, 0, 0.05))
		draw_circle(Vector2(cx + 60, cy + 20), 110.0, Color(0, 0, 0, 0.04))
	for i in 14:
		var dx: float = fposmod(i * 97.0 + tt * (40.0 + (i % 5) * 18.0), W)
		var dy: float = fposmod(i * 61.0 + sin(tt * 0.8 + i) * 25.0, H)
		draw_circle(Vector2(dx, dy), 1.6 + (i % 3), Color(1, 1, 0.85, 0.22))

func _crate(rc: Rect2, wood: bool) -> void:
	var c1 := Color(0.58, 0.40, 0.20) if wood else Color(0.35, 0.42, 0.5)
	draw_rect(rc, c1.darkened(0.35))
	draw_rect(rc.grow(-4), c1)
	draw_line(rc.position + Vector2(4, 4), rc.end - Vector2(4, 4), c1.darkened(0.3), 3.0)
	draw_line(Vector2(rc.end.x - 4, rc.position.y + 4), Vector2(rc.position.x + 4, rc.end.y - 4), c1.darkened(0.3), 3.0)
	for q in [Vector2(8, 8), Vector2(rc.size.x - 8, 8), Vector2(8, rc.size.y - 8), Vector2(rc.size.x - 8, rc.size.y - 8)]:
		draw_circle(rc.position + q, 2.5, c1.lightened(0.4))

func _pickup(pos: Vector2, k: String) -> void:
	var bob: float = sin(tt * 4.0 + pos.x) * 3.0
	draw_circle(pos + Vector2(0, 16), 11.0, Color(0, 0, 0, 0.25))
	var t: Texture2D = art["health"] if k == "hp" else art["ammo"]
	draw_texture_rect(t, Rect2(pos + Vector2(-17, -17 + bob), Vector2(34, 34)), false)

# ---------- عالم الاستكشاف اللانهائي ----------
func _ck_rng(c: Vector2i, add := 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(c.x, c.y, ex_seed)) + add
	return r

func _ck_gen(c: Vector2i) -> Dictionary:
	var r := _ck_rng(c)
	var org := Vector2(c) * CS
	var ring := maxi(absi(c.x), absi(c.y))
	var ws := []
	var props := []
	var n := 3 + r.randi() % 5
	for i in n:
		var sz := Vector2(r.randf_range(50, 230), r.randf_range(50, 230))
		var pos := org + Vector2(r.randf_range(40, CS - 40 - sz.x), r.randf_range(40, CS - 40 - sz.y))
		var rc := Rect2(pos, sz)
		if ring == 0 and rc.grow(230).has_point(Vector2(540, 450)):
			continue
		ws.append(rc)
	var vil = null
	var ctr := org + Vector2(CS / 2.0, CS / 2.0) + Vector2(r.randf_range(-60, 60), r.randf_range(-60, 60))
	if ring >= 1 and r.randf() < 0.16:
		var nms := ["واحة النور", "قلعة الرمال", "ميناء الحديد", "حصن الفجر", "مصنع الأمل", "برج الريح", "مدينة الصدى", "ورشة الزيتون"]
		vil = {"pos": ctr, "fr": r.randf() < 0.55, "nm": nms[r.randi() % nms.size()], "done": false, "hit": 0.0, "warn": false}
		ws = ws.filter(func(w): return not (w as Rect2).grow(260).has_point(ctr))
		for off in [Vector2(-190, -150), Vector2(80, -150), Vector2(-190, 80), Vector2(80, 80)]:
			ws.append(Rect2(ctr + off, Vector2(110, 80)))
	for i in 3:
		var cp2 := org + Vector2(r.randf_range(80, CS - 136), r.randf_range(80, CS - 136))
		if vil == null or cp2.distance_to(ctr) > 320.0:
			if not (ring == 0 and cp2.distance_to(Vector2(540, 450)) < 260.0):
				ws.append(Rect2(cp2, Vector2(56, 56)))
	for i in 12:
		var pp := org + Vector2(r.randf() * CS, r.randf() * CS)
		if (vil != null and pp.distance_to(ctr) < 300.0) or (ring == 0 and pp.distance_to(Vector2(540, 450)) < 240.0):
			continue
		var kd: int = r.randi() % 3
		props.append([pp, kd])
		var hs: float = 14.0 if kd < 2 else 8.0
		ws.append(Rect2(pp - Vector2(hs, hs), Vector2(hs * 2.0, hs * 2.0)))
	var b: int = absi(hash(Vector3i(c.x >> 1, c.y >> 1, ex_seed + 7))) % 3
	if ring >= 5 and absi(hash(Vector3i(c.x >> 2, c.y >> 2, ex_seed + 9))) % 2 == 0:
		b += 3
	return {"w": ws, "p": props, "b": b, "ring": ring, "sp": false, "vil": vil, "sleep": [], "pk": []}

func _ck_spawn(c: Vector2i, ch: Dictionary) -> void:
	ch.sp = true
	var r := _ck_rng(c, 77)
	var ring: int = ch.ring
	var org := Vector2(c) * CS
	var pool := ["patrol", "flank"]
	if ring >= 2:
		pool += ["drone"]
	if ring >= 3:
		pool += ["sniper", "orb"]
	if ring >= 4:
		pool += ["heavy", "turret"]
	if ring >= 6:
		pool += ["hexer"]
	var n := 0 if ring == 0 else mini((1 if ring > 1 else 0) + ring / 5 + r.randi() % 2, 3)
	for i in n:
		_ex_enemy(pool[r.randi() % pool.size()], org + Vector2(r.randf_range(80, CS - 80), r.randf_range(80, CS - 80)), ring)
	if ring > 0 and ring % 5 == 0 and c.y == 0 and c.x == ring:
		var bi: int = (ring / 5 - 1) % BOSS.size()
		var bs := _ex_enemy("boss", org + Vector2(CS / 2, CS / 2), ring)
		bs.hp = BOSS[bi].hp * (1.0 + 0.25 * ring / 5.0)
		bs.max = bs.hp
		say("زعيم في الحلقة %d!" % ring, 2.5)
	if ch.vil != null:
		var vp: Vector2 = ch.vil.pos
		if ch.vil.fr:
			for k in 2:
				var al := _mk(0, vp + Vector2(-60 + k * 120, 0), "turret", true)
				al.ang = 0.0
				ents.append(al)
		else:
			for k in 3:
				_ex_enemy("turret", vp + Vector2.from_angle(k * 2.1) * 130.0, ring)
			for k in 2 + ring / 3:
				_ex_enemy(["patrol", "heavy", "flank"][k % 3], vp + Vector2.from_angle(k * 1.7 + 1.0) * 190.0, ring)
			pickups.append({"pos": vp, "k": "coin", "v": 150 + ring * 40})
	if ring > 0 and r.randf() < 0.35:
		var cp := org + Vector2(r.randf_range(150, CS - 150), r.randf_range(150, CS - 150))
		pickups.append({"pos": cp, "k": "coin", "v": 40 + ring * 25})
		if ring >= 2:
			for k in 2:
				_ex_enemy("turret", cp + Vector2(70 if k == 0 else -70, 0), ring)
	if r.randf() < 0.5:
		pickups.append({"pos": org + Vector2(r.randf_range(100, CS - 100), r.randf_range(100, CS - 100)), "k": "hp" if r.randf() < 0.5 else "ammo"})

func _ex_enemy(type: String, pos: Vector2, ring: int) -> Dictionary:
	var e := _mk(1, pos, type, true, 1.0 + 0.12 * ring)
	if type == "turret":
		e.ang = PI
	var d: Vector2 = pos - player.pos
	if d.length() < 420.0:
		e.pos = player.pos + (d.normalized() if d.length() > 1.0 else Vector2.RIGHT) * 460.0
	ents.append(e)
	return e

func _ck_sleep(e: Dictionary) -> void:
	var k := Vector2i(floori(e.pos.x / CS), floori(e.pos.y / CS))
	if chunks.has(k):
		e.tgt = null
		e.path = []
		chunks[k].sleep.append(e)

func _ck_drop(rc: Rect2) -> void:
	var k := Vector2i(floori(rc.get_center().x / CS), floori(rc.get_center().y / CS))
	if chunks.has(k):
		chunks[k].w.erase(rc)

func _ex_update(dt := 0.0) -> void:
	var c := Vector2i(floori(player.pos.x / CS), floori(player.pos.y / CS))
	if c != ck_cur:
		ck_cur = c
		walls = []
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var k := c + Vector2i(dx, dy)
				if not chunks.has(k):
					chunks[k] = _ck_gen(k)
				var ch: Dictionary = chunks[k]
				if ch.sleep.size() > 0:
					ents.append_array(ch.sleep)
					ch.sleep = []
				if ch.pk.size() > 0:
					pickups.append_array(ch.pk)
					ch.pk = []
				if not ch.sp and state != "shop" or (not ch.sp and absi(dx) + absi(dy) >= 2):
					_ck_spawn(k, ch)
				if absi(dx) <= 1 and absi(dy) <= 1:
					walls.append_array(ch.w)
		var ring := maxi(absi(c.x), absi(c.y))
		if ring > ex_ring:
			ex_ring = ring
			credits += 15 * ring
			say("منطقة جديدة: %s — الحلقة %d  +%d" % [BIO[chunks[c].b], ring, 15 * ring], 2.5)
		for i in range(ents.size() - 1, -1, -1):
			if (ents[i].team == 1 or ents[i].type == "turret") and ents[i].pos.distance_to(player.pos) > 3000.0:
				_ck_sleep(ents[i])
				ents.remove_at(i)
		var keep := []
		for pk in pickups:
			if pk.pos.distance_to(player.pos) < 3200.0:
				keep.append(pk)
			else:
				var pkc := Vector2i(floori(pk.pos.x / CS), floori(pk.pos.y / CS))
				if chunks.has(pkc):
					chunks[pkc].pk.append(pk)
		pickups = keep
		if chunks.size() > 4000:
			for k2 in chunks.keys():
				if maxi(absi(k2.x - c.x), absi(k2.y - c.y)) > 40:
					chunks.erase(k2)
	if dt <= 0.0:
		return
	storm_t = maxf(0.0, storm_t - dt)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var kk := ck_cur + Vector2i(dx, dy)
			if not chunks.has(kk) or chunks[kk].vil == null:
				continue
			var vv: Dictionary = chunks[kk].vil
			var dv: float = player.pos.distance_to(vv.pos)
			vv.hit -= dt
			if vv.fr and not vv.done and dv < 170.0:
				vv.done = true
				credits += 60 + chunks[kk].ring * 20
				player.hp = player.max
				player.ammo = WEAP[player.wp].m
				var nb := 0
				for o in ents:
					if o.alive and o.team == 0 and o.type == "drone":
						nb += 1
				for k in mini(2, maxi(0, 8 - nb)):
					var bt := _mk(0, player.pos + Vector2(60, -40 + k * 80), "drone", true)
					bt.wp = "smg"
					bt.ammo = WEAP["smg"].m
					ents.append(bt)
				say("تحالفتَ مع «%s»: علاج وذخيرة وروبوتان حليفان" % vv.nm, 3.5)
				play("ally")
			elif vv.fr and vv.done and dv < 140.0 and vv.hit <= 0.0 and player.hp < player.max:
				vv.hit = 30.0
				player.hp = minf(player.max, player.hp + player.max * 0.3)
				say("«%s» تُصلح دبابتك" % vv.nm, 1.5)
			elif not vv.fr and not vv.warn and dv < 700.0:
				vv.warn = true
				say("قرية معادية «%s» — احذر!" % vv.nm, 3.0)
				play("warn")
	ev_t -= dt
	if ev_t <= 0.0:
		ev_t = randf_range(40.0, 70.0)
		var ev := randi() % 3
		if ev == 0:
			for k in 5:
				pickups.append({"pos": player.pos + Vector2.from_angle(randf() * TAU) * randf_range(180, 360), "k": ["hp", "ammo", "coin"][k % 3], "v": 60 + ex_ring * 30})
			say("إمداد جوي قريب منك!", 3.0)
			play("crate")
		elif ev == 1:
			for k in 3 + ex_ring / 2:
				_ex_enemy(["patrol", "flank", "drone"][k % 3], player.pos + Vector2.from_angle(randf() * TAU) * 520.0, ex_ring)
			say("كمين!", 2.5)
			play("warn")
		else:
			storm_t = 20.0
			say("عاصفة رملية — الرؤية ضعيفة", 3.0)
			play("wind")

func _ex_ground() -> void:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k := ck_cur + Vector2i(dx, dy)
			if not chunks.has(k):
				continue
			var ch: Dictionary = chunks[k]
			var org := Vector2(k) * CS
			var rc := Rect2(org, Vector2(CS, CS))
			draw_texture_rect(art["map%d" % (ch.b % 3)], rc, false, BTINT[ch.b])
			draw_rect(Rect2(org, Vector2(CS, CS)), Color(0, 0, 0, 0.28))
			for p in ch.p:
				if p[0].distance_to(cam.position) > 1150.0:
					continue
				var t: Texture2D = art["rock"] if p[1] == 0 else (art["rock2"] if p[1] == 1 else art["palm"])
				draw_texture_rect(t, Rect2(p[0] - Vector2(22, 22), Vector2(44, 44)), false, Color(0.8, 0.8, 0.8))
			if ch.vil != null:
				var vc: Vector2 = ch.vil.pos
				var fc := Color(0.3, 0.9, 0.4) if ch.vil.fr else Color(0.95, 0.3, 0.25)
				draw_circle(vc, 170.0, Color(fc.r, fc.g, fc.b, 0.12))
				draw_arc(vc, 170.0, 0, TAU, 40, Color(fc.r, fc.g, fc.b, 0.5), 3.0)
				draw_line(vc, vc + Vector2(0, -60), Color(0.2, 0.2, 0.2), 4.0)
				draw_colored_polygon(PackedVector2Array([vc + Vector2(0, -60), vc + Vector2(40, -48), vc + Vector2(0, -36)]), fc)
				draw_string(font, vc + Vector2(-90, -190), ch.vil.nm, HORIZONTAL_ALIGNMENT_CENTER, 180, 26, Color(1, 1, 1, 0.9))

func _ex_hud(vw: Vector2) -> void:
	_txt("الحلقة %d   الأفضل %d" % [ex_ring, best_ring], Vector2(0, 100), 24, Color(1, 0.9, 0.5), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	var best = null
	var bd := 1e9
	for pk in pickups:
		if pk.k == "coin":
			var d: float = pk.pos.distance_to(player.pos)
			if d < bd:
				bd = d
				best = pk
	if best != null:
		var a: float = (best.pos - player.pos).angle()
		var o := Vector2(vw.x * 0.5, 150)
		ui.draw_line(o, o + Vector2.from_angle(a) * 34.0, Color(1, 0.85, 0.2), 5.0)
		ui.draw_circle(o + Vector2.from_angle(a) * 34.0, 7.0, Color(1, 0.85, 0.2))
		_txt("كنز %d م" % int(bd / 10.0), Vector2(0, 205), 20, Color(1, 0.9, 0.5), vw.x, HORIZONTAL_ALIGNMENT_CENTER)
	var bv = null
	var bvd := 1e9
	for k3 in chunks:
		var cv = chunks[k3].vil
		if cv != null and absi(k3.x - ck_cur.x) <= 3 and absi(k3.y - ck_cur.y) <= 3:
			var dv2: float = cv.pos.distance_to(player.pos)
			if dv2 < bvd:
				bvd = dv2
				bv = cv
	if bv != null:
		var a2: float = (bv.pos - player.pos).angle()
		var o2 := Vector2(vw.x * 0.5 - 90, 150)
		var cc2 := Color(0.3, 0.9, 0.4) if bv.fr else Color(0.95, 0.3, 0.25)
		ui.draw_line(o2, o2 + Vector2.from_angle(a2) * 30.0, cc2, 5.0)
		ui.draw_circle(o2 + Vector2.from_angle(a2) * 30.0, 6.0, cc2)
		_txt(("حليفة " if bv.fr else "معادية ") + "%d م" % int(bvd / 10.0), Vector2(vw.x * 0.5 - 190, 205), 18, cc2)
	if storm_t > 0.0:
		ui.draw_rect(Rect2(Vector2.ZERO, vw), Color(0.85, 0.65, 0.35, 0.38 * minf(1.0, storm_t)))
		for i in 18:
			var y: float = fposmod(i * 71.0 + tt * 40.0, vw.y)
			ui.draw_line(Vector2(fposmod(tt * 900.0 + i * 130.0, vw.x + 200.0) - 200.0, y), Vector2(fposmod(tt * 900.0 + i * 130.0, vw.x + 200.0), y), Color(1, 0.9, 0.7, 0.3), 2.0)
