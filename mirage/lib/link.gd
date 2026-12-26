class_name Link
extends Node
## مكان ربط الخدمة المساعدة (Cloudflare Worker). معطّل ما لم تُدخل العنوان والمفتاح على جهازك.
## HTTPS فقط، كل طلب ورد موقّع HMAC-SHA256، والرد بيانات نصية فقط ولا يُنفَّذ منه شيء.
## لا يوجد أي مفتاح داخل اللعبة أو المستودع.

signal synced(missions: Array, note: String)

const CFG := "user://link.cfg"
var url := ""
var _key := ""

static func _pass() -> String:
	return "mirage-link:" + OS.get_unique_id()

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load_encrypted_pass(CFG, _pass()) == OK:
		url = str(c.get_value("link", "url", ""))
		_key = str(c.get_value("link", "key", ""))

func save(new_url: String, new_key: String) -> String:
	new_url = new_url.strip_edges().trim_suffix("/")
	if new_url != "" and not new_url.begins_with("https://"):
		return "العنوان يجب أن يبدأ بـ https://"
	if new_key != "" and new_key.length() < 32:
		return "المفتاح قصير: 32 حرفًا على الأقل"
	url = new_url
	if new_key != "":
		_key = new_key
	var c := ConfigFile.new()
	c.set_value("link", "url", url)
	c.set_value("link", "key", _key)
	c.save_encrypted_pass(CFG, _pass())
	return "حُفظ على هذا الجهاز"

func _sign(text: String) -> String:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _key.to_utf8_buffer(), text.to_utf8_buffer()).hex_encode()

func sync() -> void:
	if url == "" or _key == "":
		synced.emit([], "الربط غير مُعدّ")
		return
	var ts := str(int(Time.get_unix_time_from_system()))
	var nonce := Crypto.new().generate_random_bytes(12).hex_encode()
	var req := HTTPRequest.new()
	req.timeout = 12.0
	req.body_size_limit = 65536
	req.max_redirects = 0
	add_child(req)
	req.request_completed.connect(func(res: int, code: int, headers: PackedStringArray, body: PackedByteArray):
		req.queue_free()
		_done(res, code, headers, body, nonce))
	var err := req.request(url + "/v1/missions", ["X-Ts: " + ts, "X-Nonce: " + nonce, "X-Sig: " + _sign("GET /v1/missions " + ts + " " + nonce)])
	if err != OK:
		req.queue_free()
		synced.emit([], "تعذّر الاتصال")

func _done(res: int, code: int, headers: PackedStringArray, body: PackedByteArray, nonce: String) -> void:
	if res != HTTPRequest.RESULT_SUCCESS or code != 200:
		synced.emit([], "تعذّر الاتصال (%d)" % code)
		return
	var sig := ""
	for h in headers:
		if h.to_lower().begins_with("x-sig:"):
			sig = h.substr(6).strip_edges()
	var text := body.get_string_from_utf8()
	if not Crypto.new().constant_time_compare(sig.to_utf8_buffer(), _sign(nonce + " " + text).to_utf8_buffer()):
		synced.emit([], "رد غير موقّع: رُفض")
		return
	var data = JSON.parse_string(text)
	var out: Array = []
	if data is Dictionary and data.get("missions") is Array:
		for m in (data["missions"] as Array).slice(0, 20):
			if m is Dictionary and m.get("title") is String:
				out.append(String(m["title"]).left(80))
	synced.emit(out, "تمت المزامنة")
