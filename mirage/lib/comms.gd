class_name Comms
extends CanvasLayer
## الراديو: المتحدث رجل في غرفة التحكم، والآلة مجرد جهازه. يظهر الاسم ورمز الوحدة معًا،
## تسبقه نقرة معدنية، وتتشوش الإشارة قرب المفاعل. آلة اللاعب M9 لا تتكلم أبدًا.

const WHO := {"captain": ["النقيب", "M9", Color(1.0, 0.82, 0.4)], "salem": ["سالم", "WRK-02", Color(0.55, 0.9, 0.7)],
	"karim": ["كريم", "TRN-07", Color(0.95, 0.65, 0.35)], "tariq": ["طارق", "TWR-04", Color(0.5, 0.8, 1.0)],
	"mansour": ["منصور", "GRD-01", Color(0.95, 0.5, 0.45)], "auto": ["", "SYS-11", Color(0.7, 0.75, 0.8)]}

static var inst: Comms

var _q: Array = [] # [متحدث، سطر]
var _t := 0.0
var _said := {} # مفتاح -> وقت آخر إرسال
var _box: Control
var _click: AudioStreamPlayer

func _ready() -> void:
	inst = self
	layer = 29
	_box = Control.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.draw.connect(_paint)
	add_child(_box)
	_click = AudioStreamPlayer.new()
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	var rng := RandomNumberGenerator.new()
	for i in 1400: # نقرتان من ضجيج متلاشٍ
		var env := exp(-float(i % 700) / 90.0)
		data.append(int(rng.randf_range(-1.0, 1.0) * env * 90.0) & 255)
	wav.data = data
	_click.stream = wav
	_click.volume_db = -8.0
	add_child(_click)

## key يمنع تكرار السطر نفسه خلال cooldown ثانية
static func say(who: String, line: String, key := "", cooldown := 25.0) -> void:
	if inst != null:
		inst._push(who, line, key if key != "" else line, cooldown)

func _push(who: String, line: String, key: String, cooldown: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_said.get(key, -999.0)) < cooldown or _q.size() >= 3:
		return
	_said[key] = now
	_q.append([who, line])
	if _q.size() == 1:
		_start()

func _start() -> void:
	_t = 0.0
	_click.play()

func _process(dt: float) -> void:
	if _q.is_empty():
		return
	if Stealth.talking: # لا يتراكب مع الحوار المفتوح
		_box.queue_redraw()
		return
	_t += dt
	if _t > 4.5:
		_q.pop_front()
		if not _q.is_empty():
			_start()
	_box.queue_redraw()

## سطر حوار على الشاشة دون رمز وحدة
static func sub(name_: String, line: String) -> void:
	if inst != null and inst._q.size() < 3:
		inst._q.append([name_, line])
		if inst._q.size() == 1:
			inst._start()

# حديث نفس (النقيب): من كلمتين إلى خمس، بتهدئة 22 ثانية، ويُقطع عند المطاردة
const INNER := {"climb": ["الحافة مبللة.", "العمود يكسر النظر.", "الممر أضيق مما يبدو."],
	"clue": ["الحبر أحدث من الختم.", "السجل ناقص صفحة.", "الاسم تكرر مرتين."],
	"lkp": ["تأخرتُ ثانية.", "الخطوة اقتربت.", "الغياب أجدى من الرد."],
	"silent": ["انتهى بلا ضجيج.", "لا أثر يُتبع."], "lock": ["الصمام مغلق.", "المخرج من الأسفل."]}
var _inner_at := -99.0
var _inner_i := 0

static func think(kind: String) -> void:
	if inst == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - inst._inner_at < 22.0 or not inst._q.is_empty():
		return
	inst._inner_at = now
	inst._inner_i += 1
	var bank: Array = INNER[kind]
	sub("*", bank[inst._inner_i % bank.size()])

static func cut() -> void:
	if inst != null:
		inst._q.clear()
		inst._box.queue_redraw()

func _paint() -> void:
	if _q.is_empty() or Stealth.talking:
		return
	var f: Font = load("res://font.ttf")
	var key := str(_q[0][0])
	var a := clampf(minf(_t / 0.15, (4.5 - _t) / 0.15), 0.0, 1.0)
	var head := "النقيب — حديث نفس"
	var col := Color("b8b0a0")
	if WHO.has(key):
		var who: Array = WHO[key]
		head = ("AUTO // %s" % who[1]) if who[0] == "" else ("%s   ·   UNIT: %s" % [who[0], who[1]])
		col = Color("f3ede2")
	elif key != "*":
		head = key
		col = Color("f3ede2")
	var w := _box.size.x * 0.6
	if key == "*": # حديث النفس: سطر صغير أسفل الشاشة بلا عنوان
		var low := Vector2(_box.size.x * 0.2, _box.size.y - 12.0)
		Hud.text(_box, f, low + Vector2(1, 1), str(_q[0][1]), w, 13, Color(0, 0, 0, 0.8 * a), HORIZONTAL_ALIGNMENT_CENTER)
		Hud.text(_box, f, low, str(_q[0][1]), w, 13, Color(col, a), HORIZONTAL_ALIGNMENT_CENTER)
		return
	var at := Vector2(_box.size.x * 0.2, _box.size.y - 40.0)
	for pass_ in 2: # ظل خفيف ثم النص
		var off := Vector2(1.5, 1.5) if pass_ == 0 else Vector2.ZERO
		Hud.text(_box, f, at + off, head, w, 12, Color(0, 0, 0, 0.8 * a) if pass_ == 0 else Color(Color("c9a86a"), a), HORIZONTAL_ALIGNMENT_CENTER)
		Hud.text(_box, f, at + Vector2(0, 22) + off, str(_q[0][1]), w, 15, Color(0, 0, 0, 0.8 * a) if pass_ == 0 else Color(col, a), HORIZONTAL_ALIGNMENT_CENTER)
