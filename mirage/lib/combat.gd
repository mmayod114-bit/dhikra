class_name Combat
extends Node3D
## قتال الآلات: سيف ومدفع، جيوش آلية ومقرات وزعماء. كل الأعداء آلات صمّاء بلا ملامح.
## القصة تُربط بتعديل BASES فقط (الاسم، الموضع، الجنود، الزعيم).

const BASES := [
	{"name": "مقر الرمال", "at": Vector2(150, -150), "walkers": 6, "drones": 4, "boss": "المدمّر", "hp": 400},
	{"name": "مقر الغابة", "at": Vector2(-170, -150), "walkers": 8, "drones": 6, "boss": "الحصّاد", "hp": 600},
	{"name": "مقر الحديد", "at": Vector2(30, 260), "walkers": 10, "drones": 8, "boss": "العملاق", "hp": 900},
]

var host: Node
var hp := 100.0
var units: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var _cool := 0.0
var _hud: Label
var _metal: StandardMaterial3D
var _dark: StandardMaterial3D
var _home := Vector3.INF
var _calm := 0.0

func setup(h: Node, c: Vector2) -> void:
	host = h
	_metal = _mat(Color(0.34, 0.27, 0.2), 0.8, 0.45)
	_dark = _mat(Color(0.07, 0.07, 0.08), 0.6, 0.5)
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(20, 64)
	_hud.add_theme_font_size_override("font_size", 20)
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(_hud)
	var kit := Towns.kit()
	for b: Dictionary in BASES:
		var at: Vector2 = Places._flat(c + b["at"], 6)
		var batch := {}
		for i in range(-2, 3):
			Towns.put(batch, "Wall", at + Vector2(i * 10.0, -24), 0.0)
			Towns.put(batch, "Wall", at + Vector2(-24, i * 10.0), PI * 0.5)
			Towns.put(batch, "Wall", at + Vector2(24, i * 10.0), PI * 0.5)
			if i != 0:
				Towns.put(batch, "Wall", at + Vector2(i * 10.0, 24), 0.0)
		Towns.put(batch, "Gate", at + Vector2(0, 24), 0.0)
		for x: float in [-24.0, 24.0]:
			for z: float in [-24.0, 24.0]:
				Towns.put(batch, "Tower", at + Vector2(x, z), 0.0)
		for i in 10:
			Towns.put(batch, "Crate" if i % 2 else "Barrel", at + Vector2(-19 + i * 1.7, -19), float(i))
		Towns.flush(self, kit, batch)
		for i in int(b["walkers"]):
			_unit("walker", at + Vector2.from_angle(i * TAU / b["walkers"]) * 13.0, 60.0, b)
		for i in int(b["drones"]):
			_unit("drone", at + Vector2.from_angle(i * TAU / b["drones"] + 0.4) * 19.0, 35.0, b)
		_unit("boss", at + Vector2(0, -12), float(b["hp"]), b)

static func _mat(col: Color, metal: float, rough: float, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _box(to: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	mi.visibility_range_end = 220.0
	to.add_child(mi)
	return mi

# جنزير وبرج ومدفع (ماشٍ) / قرص بمراوح (طائر) / قلعة متحركة (زعيم)
func _unit(kind: String, at: Vector2, health: float, base: Dictionary) -> void:
	var n := Node3D.new()
	var red := _mat(Color(1.0, 0.25, 0.08), 0.0, 0.5, 2.5)
	if kind == "drone":
		_box(n, Vector3(0.9, 0.3, 0.9), Vector3.ZERO, _metal)
		_box(n, Vector3(0.5, 0.12, 0.5), Vector3(0, -0.2, 0), red)
		for x: float in [-0.75, 0.75]:
			for z: float in [-0.75, 0.75]:
				_box(n, Vector3(0.65, 0.04, 0.12), Vector3(x, 0.15, z), _dark)
				_box(n, Vector3(0.12, 0.04, 0.65), Vector3(x, 0.15, z), _dark)
	else:
		for x: float in [-0.85, 0.85]:
			_box(n, Vector3(0.5, 0.6, 2.2), Vector3(x, 0.3, 0), _dark)
		_box(n, Vector3(1.4, 0.55, 1.8), Vector3(0, 0.75, 0), _metal)
		_box(n, Vector3(0.9, 0.5, 0.9), Vector3(0, 1.3, 0), _metal)
		_box(n, Vector3(0.24, 0.24, 1.5), Vector3(0, 1.3, 1.0), _dark)
		_box(n, Vector3(0.7, 0.08, 0.05), Vector3(0, 0.82, 0.93), red)
		for x: float in [-0.6, 0.6]:
			_box(n, Vector3(0.12, 0.8, 0.12), Vector3(x, 1.6, -0.6), _dark)
		if kind == "boss":
			for x: float in [-1.35, 1.35]:
				_box(n, Vector3(0.5, 1.1, 1.0), Vector3(x, 1.4, 0), _metal)
				_box(n, Vector3(0.3, 0.3, 1.8), Vector3(x, 1.5, 0.9), _dark)
			_box(n, Vector3(0.4, 0.4, 0.4), Vector3(0, 1.85, 0), red)
			n.scale = Vector3.ONE * 2.6
	var y := BiomeWorld.h_at(at.x, at.y) + (4.0 if kind == "drone" else 0.0)
	n.position = Vector3(at.x, y, at.y)
	add_child(n)
	units.append({"n": n, "kind": kind, "hp": health, "max": health, "home": n.position, "base": base, "cool": randf() * 2.0})

func nearest(from: Vector3, reach: float) -> Dictionary:
	var best := {}
	for u in units:
		var d := from.distance_to((u["n"] as Node3D).position)
		if d < reach:
			reach = d
			best = u
	return best

func _bolt(from: Vector3, dir: Vector3, mine: bool, dmg: float) -> void:
	var mi := _box(self, Vector3(0.18, 0.18, 0.9), from, _mat(Color(0.3, 0.8, 1.0) if mine else Color(1.0, 0.3, 0.1), 0.0, 0.4, 4.0))
	mi.look_at_from_position(from, from + dir, Vector3.UP)
	shots.append({"n": mi, "v": dir.normalized() * (55.0 if mine else 24.0), "life": 2.0, "mine": mine, "dmg": dmg})

func fire(from: Vector3, fwd: Vector3) -> void:
	if _cool > 0.0:
		return
	_cool = 0.25
	var muzzle := from + Vector3.UP * 0.5 + fwd * 0.8
	var u := nearest(from + fwd * 18.0, 22.0)
	var dir := fwd
	if not u.is_empty():
		dir = (u["n"] as Node3D).position + Vector3.UP * (2.5 if u["kind"] == "boss" else 0.6) - muzzle
	_bolt(muzzle, dir, true, 20.0)
	host.shake = maxf(host.shake, 0.12)

func slash(from: Vector3, fwd: Vector3) -> void:
	if _cool > 0.0:
		return
	_cool = 0.45
	var arc := _box(self, Vector3(2.4, 0.08, 0.5), from + fwd * 1.6 + Vector3.UP * 0.4, _mat(Color(0.75, 0.95, 1.0), 0.0, 0.2, 3.0))
	arc.rotation.y = atan2(fwd.x, fwd.z)
	get_tree().create_timer(0.12).timeout.connect(arc.queue_free)
	for u in units.duplicate():
		var d: Vector3 = (u["n"] as Node3D).position - from
		var reach := 6.5 if u["kind"] == "boss" else 3.6
		if Vector2(d.x, d.z).length() < reach and absf(d.y) < 5.0 and Vector2(d.x, d.z).normalized().dot(Vector2(fwd.x, fwd.z).normalized()) > 0.2:
			_damage(u, 45.0)
	host.shake = maxf(host.shake, 0.2)

func _damage(u: Dictionary, dmg: float) -> void:
	u["hp"] -= dmg
	if u["hp"] > 0.0 or not units.has(u):
		return
	units.erase(u)
	var n := u["n"] as Node3D
	_break_apart(n.position + Vector3.UP, 16 if u["kind"] == "boss" else 6, n.scale.x)
	n.queue_free()
	if u["kind"] == "boss":
		host._say("سقط " + str(u["base"]["boss"]) + " — تحرّر " + str(u["base"]["name"]))

# حطام بفيزياء حقيقية (Jolt) يتدحرج ثم يختفي
func _break_apart(at: Vector3, count: int, s: float) -> void:
	for i in count:
		var r := RigidBody3D.new()
		r.collision_layer = 16
		r.collision_mask = 1
		var size := Vector3(randf_range(0.2, 0.6), randf_range(0.1, 0.4), randf_range(0.2, 0.6)) * s
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		r.add_child(cs)
		_box(r, size, Vector3.ZERO, _metal if i % 3 else _dark)
		r.position = at + Vector3(randf() - 0.5, randf(), randf() - 0.5) * s
		add_child(r)
		r.apply_impulse(Vector3(randf() - 0.5, randf(), randf() - 0.5) * 9.0 * r.mass)
		r.angular_velocity = Vector3(randf(), randf(), randf()) * 8.0
		get_tree().create_timer(5.0).timeout.connect(r.queue_free)

func tick(dt: float, me: Vector3) -> void:
	if _home == Vector3.INF:
		_home = me
	_cool -= dt
	_calm += dt
	if _calm > 6.0:
		hp = minf(100.0, hp + 6.0 * dt)
	var target := ""
	for u in units:
		var n := u["n"] as Node3D
		var to := me - n.position
		var dist := to.length()
		var boss: bool = u["kind"] == "boss"
		if dist > (50.0 if boss else 35.0):
			continue
		if boss:
			target = "  |  %s %d%%" % [u["base"]["boss"], int(100.0 * u["hp"] / u["max"])]
		n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.z), dt * (1.5 if boss else 4.0))
		var keep := 12.0 if boss else (9.0 if u["kind"] == "drone" else 7.0)
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > keep and n.position.distance_to(u["home"]) < 40.0:
			n.position += flat.normalized() * dt * (2.0 if boss else 3.5)
			n.position.y = BiomeWorld.h_at(n.position.x, n.position.z) + (4.0 if u["kind"] == "drone" else 0.0)
		u["cool"] -= dt
		if u["cool"] <= 0.0:
			var rage: bool = boss and u["hp"] < u["max"] * 0.5
			u["cool"] = (0.9 if rage else 1.8) if boss else 2.2
			var from := n.position + Vector3.UP * (3.4 if boss else 1.3)
			var aim := me + Vector3.UP * 0.5 - from
			for k in (5 if rage else (3 if boss else 1)):
				_bolt(from, aim.rotated(Vector3.UP, (k - (2 if rage else (1 if boss else 0))) * 0.12), false, 8.0 if boss else 5.0)
	for s in shots.duplicate():
		var m := s["n"] as Node3D
		m.position += s["v"] * dt
		s["life"] -= dt
		var hit: bool = s["life"] <= 0.0 or m.position.y < BiomeWorld.h_at(m.position.x, m.position.z)
		if not hit and s["mine"]:
			for u in units:
				var centre: Vector3 = (u["n"] as Node3D).position + Vector3.UP * (2.5 if u["kind"] == "boss" else 0.6)
				if m.position.distance_to(centre) < (3.2 if u["kind"] == "boss" else 1.3):
					_damage(u, s["dmg"])
					hit = true
					break
		elif not hit and m.position.distance_to(me + Vector3.UP * 0.4) < 1.1:
			hp -= s["dmg"]
			_calm = 0.0
			host.shake = maxf(host.shake, 0.25)
			hit = true
		if hit:
			shots.erase(s)
			m.queue_free()
	if hp <= 0.0:
		hp = 100.0
		host.pl.global_position = _home + Vector3.UP
		host.pl.velocity = Vector3.ZERO
		host._say("تعطّلت الآلة — عدت إلى نقطة البداية")
	_hud.text = "الدرع %d%%%s" % [int(hp), target]
