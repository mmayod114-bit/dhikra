extends Node
class_name DayCycle
# دورة نهار/ليل وطقس: تحرّك الشمس وتغيّر لونها وطاقة السماء والإضاءة المحيطة والضباب حسب الساعة والطقس.
# تتعايش مع world_events: لا تلمس light_energy للشمس (تعتمد على لون الضوء) ولا الضباب أثناء العاصفة.

@export var day_minutes := 24.0 # مدة اليوم الكامل بالدقائق الحقيقية (0 = متوقف)
@export var hour := 9.0
@export var auto_weather := false # الطقس ثابت بطلب المالك

var env: Environment
var zone := Color(0.7, 0.72, 0.74, 0.0) # لون ضباب المنطقة، وa = كثافة إضافية
var sun: DirectionalLight3D
var _wx := {"cloud": 0.0, "haze": 0.0, "fog": 0.0}
var _wx_to := {"cloud": 0.0, "haze": 0.0, "fog": 0.0}
var _wx_t := 0.0
var _wx_name := "clear"
var _next_wx := 120.0
const WEATHER := {
	"clear": {"cloud": 0.0, "haze": 0.05, "fog": 0.0},
	"haze": {"cloud": 0.25, "haze": 0.5, "fog": 0.1},
	"overcast": {"cloud": 0.8, "haze": 0.25, "fog": 0.15},
	"fog": {"cloud": 0.55, "haze": 0.3, "fog": 1.0},
	"dust": {"cloud": 0.4, "haze": 1.0, "fog": 0.35},
}
# مفاتيح الساعة: [ساعة, لون الشمس, شدّة, طاقة السماء, طاقة المحيط, لون الضباب]
const KEYS := [
	[0.0, Color(0.35, 0.45, 0.8), 0.16, 0.12, 0.35, Color(0.07, 0.09, 0.16)],
	[4.8, Color(0.4, 0.48, 0.8), 0.18, 0.18, 0.4, Color(0.12, 0.14, 0.22)],
	[5.8, Color(1.0, 0.52, 0.30), 0.55, 0.55, 0.6, Color(0.85, 0.52, 0.40)],
	[7.5, Color(1.0, 0.78, 0.54), 1.15, 1.1, 0.82, Color(0.80, 0.72, 0.62)],
	[12.0, Color(1.0, 0.91, 0.76), 1.25, 1.35, 0.88, Color(0.86, 0.81, 0.72)],
	[16.5, Color(1.0, 0.82, 0.58), 1.2, 1.1, 0.65, Color(0.82, 0.74, 0.62)],
	[18.2, Color(1.0, 0.58, 0.28), 0.75, 0.9, 0.7, Color(0.90, 0.55, 0.38)],
	[19.2, Color(0.78, 0.40, 0.42), 0.35, 0.4, 0.5, Color(0.45, 0.30, 0.38)],
	[20.5, Color(0.35, 0.45, 0.8), 0.17, 0.15, 0.38, Color(0.10, 0.12, 0.20)],
	[24.0, Color(0.35, 0.45, 0.8), 0.16, 0.12, 0.35, Color(0.07, 0.09, 0.16)],
]

func setup(we: WorldEnvironment, s: DirectionalLight3D) -> void:
	env = we.environment
	sun = s
	# توهّج ناعم للأضواء والماء
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.25
	# تدرّج سينمائي
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.72
	env.tonemap_white = 4.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.06
	_apply()

func set_time(h: float) -> void:
	hour = fposmod(h, 24.0)
	_apply()

func set_weather(name: String, secs := 20.0) -> void:
	if not WEATHER.has(name):
		return
	_wx_name = name
	_wx_to = WEATHER[name].duplicate()
	_wx_t = maxf(secs, 0.01)

func _sample(h: float) -> Array:
	for i in range(KEYS.size() - 1):
		var a: Array = KEYS[i]
		var b: Array = KEYS[i + 1]
		if h >= a[0] and h <= b[0]:
			var t: float = (h - a[0]) / (b[0] - a[0])
			t = t * t * (3.0 - 2.0 * t)
			return [(a[1] as Color).lerp(b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t), lerpf(a[4], b[4], t), (a[5] as Color).lerp(b[5], t)]
	return [KEYS[0][1], KEYS[0][2], KEYS[0][3], KEYS[0][4], KEYS[0][5]]

func _process(dt: float) -> void:
	if day_minutes > 0.0:
		hour = fposmod(hour + dt * 24.0 / (day_minutes * 60.0), 24.0)
	if _wx_t > 0.0:
		var k := minf(dt / _wx_t, 1.0)
		for key in _wx:
			_wx[key] = lerpf(_wx[key], _wx_to[key], k)
		_wx_t = maxf(_wx_t - dt, 0.0)
	if auto_weather:
		_next_wx -= dt
		if _next_wx <= 0.0:
			var names := WEATHER.keys()
			set_weather(names[randi() % names.size()], randf_range(25.0, 60.0))
			_next_wx = randf_range(150.0, 360.0)
	_apply()

func _apply() -> void:
	if env == null or not is_instance_valid(sun):
		return
	var s := _sample(hour)
	var cloud: float = _wx["cloud"]
	# المسار: شروق ~6 غروب ~18.5؛ ليلًا يبقى «قمر» بزاوية ثابتة
	var day_t := clampf((hour - 5.6) / 13.2, 0.0, 1.0)
	var is_day := hour > 5.6 and hour < 18.8
	var elev := lerpf(8.0, 46.0, sin(day_t * PI)) if is_day else 32.0
	var az := lerpf(-100.0, 100.0, day_t) if is_day else 40.0
	if is_inside_tree():
		get_tree().call_group("night_lights", "set_visible", not is_day)
	sun.rotation = Vector3(deg_to_rad(-elev), deg_to_rad(az), 0.0)
	var dim := 1.0 - cloud * 0.55
	sun.light_color = (s[0] as Color) * (minf(0.9, float(s[1])) * dim) # لا تحرق الرمل
	sun.shadow_opacity = 1.0 - cloud * 0.6
	env.background_energy_multiplier = minf(1.0, float(s[2]) * (1.0 - cloud * 0.35))
	env.ambient_light_energy = float(s[3]) * 0.75 * (1.0 + cloud * 0.25) * (1.0 if is_day else 2.5)
	# ضباب عمق: القريب صافٍ تمامًا والبعيد يذوب، فيُخفي حدّ الرسم
	var storm: float = env.get_meta("storm", 0.0)
	var thick := clampf(float(_wx["fog"]) * 0.8 + float(_wx["haze"]) * 0.45 + zone.a * 90.0 + storm, 0.0, 1.0)
	var col := (s[4] as Color).lerp(Color(0.7, 0.72, 0.74), cloud * 0.4).lerp(Color(zone.r, zone.g, zone.b), minf(zone.a * 250.0, 0.85))
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = col.lerp(Color(0.85, 0.65, 0.45), storm)
	env.fog_depth_begin = lerpf(75.0, 8.0, thick)
	env.fog_depth_end = lerpf(360.0, 90.0, thick)
	env.fog_depth_curve = 1.2
	env.fog_density = lerpf(0.9, 1.0, thick)
	env.fog_sky_affect = lerpf(0.12, 0.8, thick)
	env.fog_aerial_perspective = 0.25
