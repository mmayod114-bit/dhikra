extends Node
# تحديث عن بعد: يتحقق من وجود تحديث عند توفر الإنترنت، ويطلب الإذن، ثم ينزّله في الخلفية
const BASE := "https://raw.githubusercontent.com/mmayod114-bit/duroob-updates/main/"
const APP_BASE := 1
const CFG := "user://update.cfg"
var m: Node
var http: HTTPRequest
var dl: HTTPRequest
var busy := false
var asked := -1
var info := {}
var layer: CanvasLayer
var lbl: Label

static func apply_installed() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG) != OK:
		return
	var f: String = str(cf.get_value("u", "file", ""))
	if f == "" or not FileAccess.file_exists(f):
		return
	var fails: int = int(cf.get_value("u", "fails", 0))
	if fails >= 2:
		DirAccess.remove_absolute(f)
		cf.set_value("u", "file", "")
		cf.set_value("u", "version", 0)
		cf.set_value("u", "fails", 0)
		cf.save(CFG)
		return
	cf.set_value("u", "fails", fails + 1)
	cf.save(CFG)
	ProjectSettings.load_resource_pack(f, true)

func _cfg_get(k: String, d: Variant) -> Variant:
	var cf := ConfigFile.new()
	if cf.load(CFG) != OK:
		return d
	return cf.get_value("u", k, d)

func _cfg_set(k: String, v: Variant) -> void:
	var cf := ConfigFile.new()
	cf.load(CFG)
	cf.set_value("u", k, v)
	cf.save(CFG)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	http = HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(_on_manifest)
	dl = HTTPRequest.new()
	dl.timeout = 180.0
	add_child(dl)
	dl.request_completed.connect(_on_download)
	if "--shots" in OS.get_cmdline_user_args():
		return
	await get_tree().create_timer(1.5).timeout
	_cfg_set("fails", 0)
	while true:
		check()
		await get_tree().create_timer(300.0).timeout

func check() -> void:
	if busy:
		return
	busy = true
	var err := http.request(BASE + "manifest.json?t=" + str(Time.get_unix_time_from_system()))
	if err != OK:
		busy = false

func _on_manifest(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_status("تعذّر فحص التحديثات (تحقق من الاتصال بالإنترنت)")
		return
	var d: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (d is Dictionary):
		return
	info = d
	if int(d.get("base", 0)) != APP_BASE:
		return
	var ver := int(d.get("version", 0))
	if ver <= int(_cfg_get("version", 0)) or ver == int(_cfg_get("ready", 0)):
		_status("اللعبة محدّثة ✓ (رقم التحديث %d)" % int(_cfg_get("version", 0)))
		return
	if bool(_cfg_get("auto", false)):
		_download()
	elif asked != ver:
		asked = ver
		_prompt()

var pbar: ProgressBar
var downloading := false

func _clear() -> void:
	if layer != null and is_instance_valid(layer):
		layer.queue_free()
	layer = null
	pbar = null

func _ui(text: String, btns: Array, progress := false) -> void:
	_clear()
	layer = CanvasLayer.new()
	layer.layer = 200
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cc)
	var p := PanelContainer.new()
	if m != null and m.get("rpg") != null and m.rpg.ui_theme != null:
		p.theme = m.rpg.ui_theme
	var vw: float = get_viewport().get_visible_rect().size.x
	p.custom_minimum_size = Vector2(minf(vw * 0.8, 900.0), 0)
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	p.add_child(vb)
	lbl = Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", Gov.font)
	lbl.add_theme_font_size_override("font_size", 34)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl)
	if progress:
		pbar = ProgressBar.new()
		pbar.custom_minimum_size = Vector2(0, 34)
		pbar.max_value = 100.0
		vb.add_child(pbar)
	if btns.size() > 0:
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 20)
		vb.add_child(hb)
		for it in btns:
			var b := Button.new()
			b.text = it[0]
			b.custom_minimum_size = Vector2(190, 70)
			b.add_theme_font_override("font", Gov.font)
			b.add_theme_font_size_override("font_size", 30)
			b.pressed.connect(it[1])
			hb.add_child(b)

func _prompt() -> void:
	var t := "يتوفر تحديث جديد للعبة\nالحجم: %.2f ميغابايت\n%s\n\nهل تريد تنزيله الآن؟" % [float(info.get("size", 0)) / 1048576.0, str(info.get("notes", ""))]
	_ui(t, [["تنزيل الآن", _download], ["لاحقًا", _clear], ["دائمًا تلقائيًا", func():
		_cfg_set("auto", true)
		_download()]])

func _download() -> void:
	if busy:
		return
	busy = true
	downloading = true
	_ui("جارٍ تنزيل التحديث…\nلا تغلق اللعبة", [], true)
	dl.download_file = "user://upd_tmp.pck"
	var f: String = str(info.get("file", "patch.pck"))
	if dl.request(BASE + f + "?v=" + str(info.get("version", 0))) != OK:
		busy = false
		downloading = false
		_ui("تعذّر بدء التنزيل. حاول لاحقًا.", [["حسنًا", _clear]])

func _process(_dt: float) -> void:
	if downloading and pbar != null and lbl != null:
		var tot := float(info.get("size", 1))
		var got := float(dl.get_downloaded_bytes())
		pbar.value = clampf(got / tot * 100.0, 0.0, 100.0)
		lbl.text = "جارٍ تنزيل التحديث… %d%%\n%.2f من %.2f ميغابايت\nلا تغلق اللعبة" % [int(pbar.value), got / 1048576.0, tot / 1048576.0]

func _quit() -> void:
	get_tree().quit()

func _toast(t: String) -> void:
	if m != null and m.get("rpg") != null:
		m.rpg.say(t)

func _on_download(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	busy = false
	downloading = false
	var tmp := "user://upd_tmp.pck"
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not FileAccess.file_exists(tmp):
		_ui("تعذّر إكمال التنزيل (الاتصال ضعيف). سيُعاد المحاولة لاحقًا.", [["حسنًا", _clear]])
		return
	if FileAccess.get_sha256(tmp) != str(info.get("sha256", "x")):
		DirAccess.remove_absolute(tmp)
		_ui("الملف المنزَّل غير سليم وتم تجاهله. سيُعاد المحاولة لاحقًا.", [["حسنًا", _clear]])
		return
	var ver := int(info.get("version", 0))
	var dest := "user://patch_%d.pck" % ver
	DirAccess.rename_absolute(tmp, dest)
	var old: String = str(_cfg_get("file", ""))
	if old != "" and old != dest and FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	_cfg_set("file", dest)
	_cfg_set("version", ver)
	_cfg_set("fails", 0)
	_ui("اكتمل التحديث بنجاح ✓\nأعد تشغيل اللعبة ليبدأ العمل", [["إغلاق اللعبة الآن", _quit], ["لاحقًا", _clear]])

func _status(t: String) -> void:
	if layer != null and is_instance_valid(layer):
		return
	var cl := CanvasLayer.new()
	cl.layer = 190
	cl.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(cl)
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Gov.font)
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color(0.98, 0.9, 0.6))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	l.position.y = get_viewport().get_visible_rect().size.y - 70.0
	l.custom_minimum_size = Vector2(get_viewport().get_visible_rect().size.x, 0)
	cl.add_child(l)
	await get_tree().create_timer(4.0).timeout
	cl.queue_free()
