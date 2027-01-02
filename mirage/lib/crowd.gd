extends Node3D
class_name Crowd
# حشود السكان بكثافة عالية بكلفة قليلة: كل ساكن بياناته فقط، ويُنشأ نموذجه قرب اللاعب ويُحذف بعيدًا عنه.
# عدد الأحياء المتزامنة محدود لحماية الجوال. لا تفاعل فردي (التفاعل للشخصيات المسمّاة).

const RES := "res://assets/machines/residents/"
const SPAWN_D := 52.0
const DESPAWN_D := 70.0
const MAX_ALIVE := 26

static var _names: Array = []
static var _cache: Dictionary = {}
static var fear := false # مطاردة: يلوذ السكان بالبيوت من حولك
var place := "city"
var entries: Array = []
var _talk := 0.0   # [{pos, tgt, spd, f, sc, node}]
var _t := 0.0

static func names() -> Array:
	if _names.is_empty():
		var p := "res://data/residents.json"
		if FileAccess.file_exists(p):
			var j = JSON.parse_string(FileAccess.get_file_as_string(p))
			if j is Array:
				_names = j
	return _names

# يضيف حشدًا: center, نصف القطر، العدد، سلالة عشوائية، وحد أدنى لمركز الإبعاد (ساحة/بئر)
static func add(parent: Node3D, center: Vector3, radius: float, count: int, sd: int, spread_z := -1.0, place_key := "city") -> Crowd:
	var c := Crowd.new()
	c.place = place_key
	c.name = "Crowd_%d" % sd
	parent.add_child(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var nm := names()
	if nm.is_empty():
		return c
	for i in count:
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var p := center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if spread_z > 0.0:
			p = center + Vector3(rng.randf_range(-radius, radius), 0.0, rng.randf_range(-spread_z, spread_z))
		var wa := rng.randf() * TAU
		var wr := rng.randf_range(3.0, 9.0)
		c.entries.append({"pos": p, "tgt": p + Vector3(cos(wa) * wr, 0.0, sin(wa) * wr), "spd": rng.randf_range(0.7, 1.6),
			"f": nm[rng.randi() % nm.size()], "sc": rng.randf_range(0.42, 0.62), "node": null})
	return c

func _load(f: String) -> PackedScene:
	if _cache.has(f):
		return _cache[f]
	var ps = load(RES + f)
	_cache[f] = ps
	return ps

func _process(d: float) -> void:
	_t += d
	if _t < 0.45:
		return
	_t = 0.0
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	var alive := 0
	for e in entries:
		if fear and e["node"] != null and is_instance_valid(e["node"]) and cp.distance_to(e["pos"]) < 22.0:
			(e["node"] as Node).queue_free()
			e["node"] = null
		if e["node"] != null:
			alive += 1
			if is_instance_valid(e["node"]) and cp.distance_to(e["pos"]) > DESPAWN_D:
				(e["node"] as Node).queue_free()
				e["node"] = null
				alive -= 1
	_talk += 0.45
	if _talk > 2.0 and Time.get_ticks_msec() / 1000.0 - Radio.last_t > 6.0:
		_talk = 0.0
		var best = null
		var bd := 26.0
		for e in entries:
			if e["node"] != null and is_instance_valid(e["node"]):
				var dd: float = cp.distance_to(e["pos"])
				if dd < bd and randf() < 0.6:
					bd = dd
					best = e
		if best != null:
			Radio.last_t = Time.get_ticks_msec() / 1000.0
			Radio.speak(best["node"], place)
	for e in entries:
		if alive >= MAX_ALIVE:
			break
		if e["node"] == null and cp.distance_to(e["pos"]) < SPAWN_D and not (fear and cp.distance_to(e["pos"]) < 22.0):
			_spawn(e)
			alive += 1

func _spawn(e: Dictionary) -> void:
	var ps := _load(e["f"])
	if ps == null:
		return
	var n: Node3D = ps.instantiate()
	n.scale = Vector3.ONE * float(e["sc"])
	var h := Node3D.new()
	h.position = e["pos"]
	h.add_child(n)
	add_child(h)
	e["node"] = h
	for a in n.find_children("*", "AnimationPlayer", true, false):
		var an: Animation = (a as AnimationPlayer).get_animation("1_Drive_Wheels_Spin")
		if an != null:
			an.loop_mode = Animation.LOOP_LINEAR
			(a as AnimationPlayer).play("1_Drive_Wheels_Spin", -1, 1.0)
	var p0: Vector3 = e["pos"]
	var p1: Vector3 = e["tgt"]
	var dd := p0.distance_to(p1)
	var tw := h.create_tween().set_loops()
	tw.tween_property(h, "rotation:y", atan2(p1.x - p0.x, p1.z - p0.z), 0.5)
	tw.tween_property(h, "position", p1, maxf(dd / float(e["spd"]), 0.2))
	tw.tween_interval(randf_range(0.8, 2.5))
	tw.tween_property(h, "rotation:y", atan2(p0.x - p1.x, p0.z - p1.z), 0.5)
	tw.tween_property(h, "position", p0, maxf(dd / float(e["spd"]), 0.2))
	tw.tween_interval(randf_range(0.8, 2.5))


# حركات حيّة للمقيم: يلتفت، يميل للأمام كمن يفحص، ينحني تحية، يقفز قفزة صغيرة، يدور بمسح المكان
func _gestures(n: Node3D) -> void:
	var tw := n.create_tween().set_loops()
	tw.tween_interval(randf_range(0.5, 4.0))
	var k := randi() % 5
	match k:
		0:
			tw.tween_property(n, "rotation:y", deg_to_rad(randf_range(25, 55)), 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(0.6)
			tw.tween_property(n, "rotation:y", deg_to_rad(-randf_range(25, 55)), 0.9).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(0.5)
			tw.tween_property(n, "rotation:y", 0.0, 0.5)
		1:
			tw.tween_property(n, "rotation:x", deg_to_rad(14), 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(1.1)
			tw.tween_property(n, "rotation:x", 0.0, 0.5)
		2:
			tw.tween_property(n, "rotation:x", deg_to_rad(22), 0.35)
			tw.tween_interval(0.5)
			tw.tween_property(n, "rotation:x", 0.0, 0.45)
		3:
			tw.tween_property(n, "position:y", 0.35, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(n, "position:y", 0.2, 0.14)
			tw.tween_property(n, "position:y", 0.0, 0.16)
		_:
			tw.tween_property(n, "rotation:y", TAU, 2.4).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func(): n.rotation.y = 0.0)
	tw.tween_interval(randf_range(1.0, 5.0))
