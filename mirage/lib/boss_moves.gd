class_name BossMoves
extends Node3D
## أنماط هجوم الآلات العشر. كل ضربة لها إنذار أرضي يسبقها، فالمراوغة والصد ممكنان.

var combat: Combat
var _zones: Array[Dictionary] = []
var _fields: Array[Dictionary] = []
var _pull := Vector3.ZERO
var _pull_t := 0.0
var _pull_speed := 0.0

func _disc(at: Vector3, r: float, col: Color, h := 0.06) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 24
	c.rings = 0
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	mi.material_override = m
	add_child(mi)
	mi.global_position = at + Vector3.UP * (h * 0.5 + 0.05)
	return mi

func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, BiomeWorld.h_at(x, z), z)

## ضربة موضعية: قرص يمتلئ ثم ينفجر
func zone(at: Vector3, r: float, wait: float, dmg: float, col := Color(1.0, 0.18, 0.06)) -> void:
	at = _ground(at.x, at.z)
	var mi := _disc(at, r, Color(col, 0.28))
	mi.scale = Vector3(0.15, 1.0, 0.15)
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE, wait)
	_zones.append({"n": mi, "at": at, "r": r, "t": wait, "dmg": dmg, "col": col})

## منطقة باقية: حرارة أو ستار دخان
func field(at: Vector3, r: float, life: float, dps: float, col: Color) -> void:
	at = _ground(at.x, at.z)
	_fields.append({"n": _disc(at, r, col, 1.4), "at": at, "r": r, "t": life, "dps": dps, "tick": 1.0})

func pull(to: Vector3, time: float, speed: float) -> void:
	_pull = to
	_pull_t = time
	_pull_speed = speed

func clear() -> void:
	for z in _zones + _fields:
		(z["n"] as Node).queue_free()
	_zones.clear()
	_fields.clear()
	_pull_t = 0.0

func tick(dt: float, me: Vector3) -> void:
	for z in _zones.duplicate():
		z["t"] -= dt
		if z["t"] > 0.0:
			continue
		_zones.erase(z)
		var at: Vector3 = z["at"]
		(z["n"] as Node).queue_free()
		React.ring(self, at, z["r"], Color(z["col"], 0.95), 0.3)
		React.hit(self, at + Vector3.UP * 0.4, Color(1.0, 0.6, 0.25), true)
		if Vector2(me.x - at.x, me.z - at.z).length() < z["r"] and me.y - at.y < 2.0:
			combat._hurt(z["dmg"], me, at)
	for f in _fields.duplicate():
		f["t"] -= dt
		var at: Vector3 = f["at"]
		var n := f["n"] as Node3D
		n.scale.y = 0.8 + sin(f["t"] * 6.0) * 0.2
		if Vector2(me.x - at.x, me.z - at.z).length() < f["r"] and me.y - at.y < 2.0:
			f["tick"] -= dt
			if f["tick"] <= 0.0 and f["dps"] > 0.0:
				f["tick"] = 0.5
				combat.hp -= f["dps"] * 0.5
				combat._calm = 0.0
		if f["t"] <= 0.0:
			_fields.erase(f)
			n.queue_free()
	if _pull_t > 0.0:
		_pull_t -= dt
		var d := _pull - me
		d.y = 0.0
		if d.length() > 4.0:
			(combat.host.pl as CharacterBody3D).move_and_collide(d.normalized() * _pull_speed * dt)

## هجوم واحد حسب نوع الآلة. يعيد مهلة الهجوم التالي
func attack(u: Dictionary, me: Vector3) -> float:
	var n := u["n"] as Node3D
	var at := n.position
	var rage: bool = u["hp"] < u["max"] * 0.5
	var to := me - at
	to.y = 0.0
	var fwd := to.normalized()
	var side := fwd.cross(Vector3.UP)
	var step := int(u.get("step", 0))
	u["step"] = step + 1
	var rig: BossRig = u.get("rig")
	if rig != null:
		rig.strike()
	var muzzle := at + Vector3.UP * 3.6
	var aim := me + Vector3.UP * 0.5 - muzzle
	var wait := 3.0
	match str(u.get("model", "")):
		"turret": # حصن: مدفعا الكتف ثم دكّة
			if step % 3 == 2:
				zone(at + fwd * 4.0, 6.0, 1.0, 20.0)
			else:
				for k in (3 if rage else 2):
					combat._bolt(muzzle + side * (k - 0.5) * 2.0, aim, false, 9.0)
				wait = 1.6
		"astro": # الحصّاد: اندفاع ثم دوّامة شفرتين
			var land := me - fwd * 2.5
			if land.distance_to(u["home"]) < 30.0:
				n.create_tween().tween_property(n, "position", _ground(land.x, land.z), 0.55).set_trans(Tween.TRANS_QUAD)
			zone(me, 4.2, 0.85, 16.0, Color(0.3, 0.9, 1.0))
			wait = 2.2 if rage else 3.2
		"sweeper": # كاسحة: خط رملي متقدم
			for i in (6 if rage else 4):
				zone(at + fwd * (4.0 + i * 3.4), 2.6, 0.7 + i * 0.16, 15.0, Color(0.95, 0.7, 0.3))
			wait = 3.4
		"drill": # صدع: سلسلة انهيارات ثم أوتاد
			if step % 2 == 0:
				for i in 6:
					zone(at + fwd * (3.0 + i * 2.8) + side * (1.0 if i % 2 else -1.0), 2.2, 0.6 + i * 0.14, 13.0)
			else:
				for i in 5:
					field(me + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)), 1.3, 5.0, 14.0, Color(0.4, 0.25, 0.1, 0.55))
		"exhaust": # مصفاة: موجات حرارة وستائر دخان
			field(me, 4.5 if rage else 3.6, 4.5, 10.0, Color(1.0, 0.4, 0.05, 0.28))
			field(at.lerp(me, 0.5) + side * randf_range(-4, 4), 3.0, 5.0, 0.0, Color(0.45, 0.4, 0.35, 0.55))
			wait = 2.6
		"crane": # رافعة: جذب ثم إلقاء كتل
			if step % 2 == 0:
				pull(at, 1.4, 6.5)
				zone(at, 7.0, 1.7, 18.0, Color(0.3, 0.9, 1.0))
			else:
				for i in 3:
					zone(me + side * (i - 1) * 3.6, 2.4, 0.8 + i * 0.25, 14.0)
		"cutter": # قاطعة: ثلاث قطعات متتالية تعاقب الصد المتأخر
			var close := me - fwd * 2.2
			if close.distance_to(u["home"]) < 30.0:
				n.create_tween().tween_property(n, "position", _ground(close.x, close.z), 0.4)
			for i in 3:
				zone(me + fwd * i * 0.6, 2.2, 0.5 + i * 0.32, 9.0, Color(0.9, 0.9, 1.0))
			wait = 2.4
		"battery": # بطارية: رشقات ثلاثية تجبرك على الجنب
			for i in (4 if rage else 3):
				for k in [-1, 0, 1]:
					zone(me + side * (i - 1) * 3.2 + fwd * k * 3.0, 1.6, 0.9 + i * 0.35, 8.0)
			wait = 3.8
		"pinner": # مثبّت: شبكة تسحبك إلى مركز التفريغ
			if step % 2 == 0:
				zone(me, 3.5, 0.8, 5.0, Color(0.55, 0.4, 1.0))
				pull(at, 2.0, 4.5)
			else:
				zone(at, 6.5, 0.9, 18.0, Color(0.55, 0.4, 1.0))
			wait = 2.2
		"resonator": # ترددات: إيقاع صارم لثلاث حلقات
			for i in 3:
				get_tree().create_timer(i * 0.65).timeout.connect(func():
					if is_instance_valid(n):
						React.ring(self, n.position + Vector3.UP, 14.0, Color(0.3, 0.95, 1.0, 0.95), 0.6)
						for k in 10:
							combat._bolt(n.position + Vector3.UP * 1.1, Vector3(cos(k * TAU / 10.0 + i * 0.2), 0, sin(k * TAU / 10.0 + i * 0.2)), false, 7.0))
			wait = 3.4
		"core": # النواة: أطوار متصاعدة، وتنكشف عند التنفيس
			var vent := step % 3 == 2
			u["weak"] = 1.8 if vent else 0.6
			if vent:
				field(at, 5.0, 3.0, 12.0, Color(1.0, 0.75, 0.2, 0.3))
				combat.host._say("انفتحت فتحات التنفيس: اضرب الآن")
			else:
				for i in (5 if rage else 3):
					zone(me + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)) * (0.0 if i == 0 else 1.0), 2.8, 0.9 + i * 0.2, 14.0)
		"hex": # المجمّع: مطرقة، كلّاب سحب، تنفيس حرارة
			match step % 3:
				0:
					zone(at + fwd * 5.0, 6.5, 1.0, 24.0)
				1:
					pull(at, 1.2, 7.0)
					zone(at, 6.0, 1.5, 18.0, Color(1.0, 0.75, 0.2))
				_:
					for i in (6 if rage else 4):
						var a := i * TAU / (6.0 if rage else 4.0)
						field(at + Vector3(cos(a), 0, sin(a)) * 8.0, 2.6, 4.0, 14.0, Color(1.0, 0.35, 0.05, 0.3))
			wait = 2.4 if rage else 3.2
		_:
			for k in (5 if rage else 3):
				combat._bolt(muzzle, aim.rotated(Vector3.UP, (k - (2 if rage else 1)) * 0.12), false, 8.0)
			wait = 0.9 if rage else 1.8
	return wait
