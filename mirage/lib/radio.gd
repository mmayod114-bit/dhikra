class_name Radio
extends CanvasLayer
## الراديو: المتحدث رجل في غرفة التحكم، والآلة مجرد جهازه. يظهر الاسم ورمز الوحدة معًا،
## تسبقه نقرة معدنية، وتتشوش الإشارة قرب المفاعل. آلة اللاعب M9 لا تتكلم أبدًا.

const WHO := {"captain": ["النقيب", "M9", Color(1.0, 0.82, 0.4)], "salem": ["سالم", "WRK-02", Color(0.55, 0.9, 0.7)],
	"karim": ["كريم", "TRN-07", Color(0.95, 0.65, 0.35)], "tariq": ["طارق", "TWR-04", Color(0.5, 0.8, 1.0)],
	"mansour": ["منصور", "GRD-01", Color(0.95, 0.5, 0.45)], "auto": ["", "SYS-11", Color(0.7, 0.75, 0.8)]}

static var inst: Radio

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
	_t += dt
	if _t > 4.5:
		_q.pop_front()
		if not _q.is_empty():
			_start()
	_box.queue_redraw()

func _paint() -> void:
	if _q.is_empty():
		return
	var f: Font = load("res://font.ttf")
	var who: Array = WHO[_q[0][0]]
	var a := clampf(minf(_t * 5.0, (4.5 - _t) * 4.0), 0.0, 1.0)
	var w := minf(620.0, _box.size.x - 40.0)
	var r := Rect2(_box.size.x * 0.5 - w * 0.5, _box.size.y - 196.0, w, 66)
	Hud.panel(_box, r, 0.92 * a)
	var col: Color = who[2]
	var head := ("AUTO // %s" % who[1]) if who[0] == "" else ("TX // %s   |   UNIT: %s" % [who[0], who[1]])
	Hud.text(_box, f, r.position + Vector2(12, 24), head, w - 24, 14, Color(col, a), HORIZONTAL_ALIGNMENT_CENTER)
	var shown := str(_q[0][1]).substr(0, int(_t * 45.0))
	Hud.text(_box, f, r.position + Vector2(12, 52), shown, w - 24, 17, Color(1, 0.96, 0.88, a), HORIZONTAL_ALIGNMENT_CENTER)
	for i in 9: # مؤشر الإشارة
		var h := 3.0 + 9.0 * absf(sin(_t * 11.0 + i * 1.7))
		_box.draw_rect(Rect2(r.position.x + 14 + i * 5, r.position.y + 22 - h, 3, h), Color(col, a))
