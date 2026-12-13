extends RefCounted
class_name Radio
# راديو السكان: كل ساكن يتحدث بجهازه؛ المتكلم يظهر فوق رأسه نص مع وهج، والصوت مكاني من موضعه عبر ناقل «Radio» (مرشحات راديو).
# المواضيع لكل مكان مختلفة، وتدور بحقيبة عشوائية لتجنّب التكرار.

static var _data: Dictionary = {}
static var _bags: Dictionary = {}
static var _recent: Array = []
static var _bus_ready := false
static var last_t := -100.0
const ROLES := ["عامل نقل", "ميكانيكي", "حارس", "بائع", "عابر", "مراقب", "ساعي", "حرفي"]

static func data() -> Dictionary:
	if _data.is_empty():
		var p := "res://data/radio_lines.json"
		if FileAccess.file_exists(p):
			var j = JSON.parse_string(FileAccess.get_file_as_string(p))
			if j is Dictionary:
				_data = j
	return _data

static func setup_bus() -> void:
	if _bus_ready:
		return
	_bus_ready = true
	if AudioServer.get_bus_index("Radio") >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, "Radio")
	AudioServer.set_bus_send(i, "Master")
	var hp := AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 420.0
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 3400.0
	var ds := AudioEffectDistortion.new()
	ds.mode = AudioEffectDistortion.MODE_CLIP
	ds.drive = 0.18
	AudioServer.add_bus_effect(i, hp)
	AudioServer.add_bus_effect(i, lp)
	AudioServer.add_bus_effect(i, ds)

# يختار (نص، مسار صوت) من مكان، بلا تكرار قريب. الفهرس العام للصوت يتبع ترتيب الجمل في JSON
static func pick(place: String) -> Array:
	var d := data()
	if not d.has(place):
		place = "city"
	if not d.has(place):
		return []
	var topics: Dictionary = d[place]
	var flat: Array = []
	var idx := 0
	for tp in topics:
		for ln in topics[tp]:
			idx += 1
			flat.append([ln, "res://audio/radio/%s_%d.mp3" % [place, idx], tp])
	var bag: Array = _bags.get(place, [])
	if bag.is_empty():
		bag = range(flat.size())
		bag.shuffle()
	var tries := 0
	var k: int = bag.pop_back()
	while _recent.has(flat[k][0]) and bag.size() > 0 and tries < 6:
		bag.push_front(k)
		k = bag.pop_back()
		tries += 1
	_bags[place] = bag
	_recent.append(flat[k][0])
	if _recent.size() > 40:
		_recent.pop_front()
	return flat[k]

# يجعل holder (Node3D) يتكلم: نص فوق رأسه + صوت راديو مكاني
static func speak(holder: Node3D, place: String) -> float:
	setup_bus()
	var p := pick(place)
	if p.is_empty():
		return 0.0
	var role: String = ROLES[abs(hash(str(holder.get_instance_id()))) % ROLES.size()]
	var lb := Label3D.new()
	lb.text = "📻 %s\n«%s»" % [role, p[0]]
	lb.font_size = 44
	lb.pixel_size = 0.0075
	lb.width = 900.0
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.modulate = Color(0.75, 1.0, 0.8)
	lb.outline_size = 12
	lb.position = Vector3(0, 2.6, 0)
	holder.add_child(lb)
	var dur := clampf(float(String(p[0]).length()) * 0.085 + 1.5, 3.0, 9.0)
	var path: String = p[1]
	if not ResourceLoader.exists(path):
		path = path.replace(".mp3", ".wav")
	if ResourceLoader.exists(path):
		var ap := AudioStreamPlayer3D.new()
		ap.bus = "Radio"
		ap.stream = load(path)
		ap.unit_size = 9.0
		ap.max_distance = 38.0
		ap.volume_db = 2.0
		holder.add_child(ap)
		ap.play()
		var len_s := ap.stream.get_length()
		if len_s > 0.5:
			dur = len_s + 0.8
		ap.finished.connect(ap.queue_free)
	var t := lb.create_tween()
	t.tween_interval(dur)
	t.tween_callback(lb.queue_free)
	return dur
