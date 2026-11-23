extends Control
# شاشة دخول متحركة بدل الشاشة السوداء: ترس نحاسي يدور وشريط تحميل ونصائح للاعب
var t := 0.0
var stage := 0
var frames := 0
var tip: Label
var title: Label
const TIPS := [
	"اتبع السهم الذهبي أعلى الشاشة نحو هدف المهمة",
	"زر «الريشة» يذكّرك بالمهمة الحالية",
	"زر «الصافرة» يُضيء عمود الهدف ويخبرك بالمسافة",
	"اجمع الأختام الذهبية لتنال الخطاف",
	"للمسجد حرمته: لا يُتسلَّق ولا يُقفز فيه",
	"زر «القنديل» يضيء لك الأماكن المعتمة",
]

func _ready() -> void:
	preload("res://updater2.gd").apply_installed()
	if get_tree().root.get_node_or_null("Updater") == null:
		var up: Node = preload("res://updater2.gd").new()
		up.name = "Updater"
		get_tree().root.add_child.call_deferred(up)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	title = Label.new()
	title.text = "دروب العلم"
	title.add_theme_font_override("font", Gov.font)
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.5))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.custom_minimum_size = Vector2(600, 0)
	title.position = Vector2(size.x * 0.5 - 300.0, 40.0)
	add_child(title)
	tip = Label.new()
	tip.add_theme_font_override("font", Gov.font)
	tip.add_theme_font_size_override("font_size", 26)
	tip.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.custom_minimum_size = Vector2(900, 0)
	add_child(tip)

func _process(dt: float) -> void:
	t += dt
	frames += 1
	var vs := get_viewport_rect().size
	title.position = Vector2(vs.x * 0.5 - 300.0, vs.y * 0.08)
	tip.position = Vector2(vs.x * 0.5 - 450.0, vs.y * 0.82)
	tip.text = TIPS[int(t / 2.4) % TIPS.size()]
	queue_redraw()
	if OS.get_cmdline_user_args().has("--bootshot") and frames == 40:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/boot.png"))
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--shots") and frames > 2 and stage == 0:
		stage = 2
	if stage == 0 and frames > 4:
		ResourceLoader.load_threaded_request("res://main.tscn")
		stage = 1
	elif stage == 1:
		if ResourceLoader.load_threaded_get_status("res://main.tscn") == ResourceLoader.THREAD_LOAD_LOADED and t > 1.6:
			stage = 2
	elif stage == 2:
		stage = 3
		get_tree().change_scene_to_file("res://main.tscn")

func _draw() -> void:
	var vs := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.05, 0.035, 0.025))
	var c := Vector2(vs.x * 0.5, vs.y * 0.46)
	var r := minf(vs.x, vs.y) * 0.18
	var brass := Color(0.82, 0.6, 0.28)
	var dk := Color(0.45, 0.3, 0.14)
	# ترس كبير
	_gear(c, r, 14, t * 0.6, brass, dk)
	_gear(c + Vector2(r * 1.55, r * 0.55), r * 0.55, 9, -t * 0.6 * 14.0 / 9.0 + 0.2, dk, brass)
	_gear(c - Vector2(r * 1.5, -r * 0.5), r * 0.45, 8, -t * 0.6 * 14.0 / 8.0 + 0.4, dk, brass)
	# حلقة دائرية متحركة
	draw_arc(c, r * 1.35, t * 2.0, t * 2.0 + PI * 1.2, 48, Color(1.0, 0.85, 0.45, 0.9), 5.0, true)
	# شريط التحميل
	var bw := vs.x * 0.5
	var by := vs.y * 0.74
	draw_rect(Rect2(vs.x * 0.25, by, bw, 10), Color(0.2, 0.14, 0.08))
	var p := clampf(t / 2.2, 0.0, 0.95)
	if stage >= 2:
		p = 1.0
	draw_rect(Rect2(vs.x * 0.25, by, bw * p, 10), Color(0.95, 0.78, 0.4))

func _gear(c: Vector2, r: float, n: int, a: float, col: Color, hub: Color) -> void:
	var pts := PackedVector2Array()
	for i in n * 4:
		var ang := a + TAU * float(i) / float(n * 4)
		var tooth := 1.0 if (i % 4) < 2 else 0.84
		pts.append(c + Vector2(cos(ang), sin(ang)) * r * tooth)
	draw_colored_polygon(pts, col)
	draw_circle(c, r * 0.55, hub)
	draw_circle(c, r * 0.2, col)
