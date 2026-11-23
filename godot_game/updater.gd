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
	await get_tree().create_timer(10.0).timeout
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
		return
	var d: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (d is Dictionary):
		return
	info = d
	if int(d.get("base", 0)) != APP_BASE:
		return
	var ver := int(d.get("version", 0))
	if ver <= int(_cfg_get("version", 0)) or ver == int(_cfg_get("ready", 0)):
		return
	if bool(_cfg_get("auto", false)):
		_download()
	elif asked != ver:
		asked = ver
		_prompt()

func _prompt() -> void:
	if layer != null and is_instance_valid(layer):
		return
	layer = CanvasLayer.new()
	layer.layer = 96
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var p := PanelContainer.new()
	p.theme = m.rpg.ui_theme if m != null and m.get("rpg") != null else null
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.position = Vector2(m.get_viewport().get_visible_rect().size.x * 0.5 - 300.0, 20.0)
	p.custom_minimum_size = Vector2(600, 0)
	layer.add_child(p)
	var vb := VBoxContainer.new()
	p.add_child(vb)
	lbl = Label.new()
	lbl.text = "يتوفر تحديث للعبة (رقم %d، حوالي %.1f ميغابايت)\n%s\nهل تريد تنزيله الآن في الخلفية؟" % [int(info.get("version", 0)), float(info.get("size", 0)) / 1048576.0, str(info.get("notes", ""))]
	lbl.add_theme_font_override("font", Gov.font)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	for it in [["تنزيل الآن", 0], ["لاحقًا", 1], ["دائمًا تلقائيًا", 2]]:
		var b := Button.new()
		b.text = it[0]
		b.add_theme_font_override("font", Gov.font)
		b.add_theme_font_size_override("font_size", 20)
		var kind: int = it[1]
		b.pressed.connect(func():
			layer.queue_free()
			layer = null
			if kind == 2:
				_cfg_set("auto", true)
			if kind != 1:
				_download())
		hb.add_child(b)

func _download() -> void:
	if busy:
		return
	busy = true
	dl.download_file = "user://upd_tmp.pck"
	var f: String = str(info.get("file", "patch.pck"))
	if dl.request(BASE + f + "?v=" + str(info.get("version", 0))) != OK:
		busy = false

func _toast(t: String) -> void:
	if m != null and m.get("rpg") != null:
		m.rpg.say(t)

func _on_download(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	busy = false
	var tmp := "user://upd_tmp.pck"
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not FileAccess.file_exists(tmp):
		return
	if FileAccess.get_sha256(tmp) != str(info.get("sha256", "x")):
		DirAccess.remove_absolute(tmp)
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
	_toast("نُزِّل التحديث %d وسيُطبَّق عند فتح اللعبة مجددًا" % ver)
