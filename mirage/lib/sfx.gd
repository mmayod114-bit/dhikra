extends Node
class_name Sfx
# مؤثرات اللعبة من audio/sfx (قصّها tools/fetch_sfx_mirage.py). الملف الغائب = صمت بلا خطأ.

static var inst: Sfx

var main: Node
var _bank := {}        # الاسم → [نسخ]
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}        # منع تكرار الصوت نفسه في اللحظة ذاتها
var _loops := {}
var _walk := 0.0
var _floor := true
var _air := 0.0
var _vy := 0.0
var _robot := true
var _dash := false
var _hook := false

func _ready() -> void:
	inst = self
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	for n: String in ["engine", "amb_sea", "amb_wind"]:
		var list := _files(n)
		if list.is_empty():
			continue
		var p := AudioStreamPlayer.new()
		var s := list[0] as AudioStreamOggVorbis
		if s != null:
			s.loop = true
		p.stream = list[0]
		p.volume_db = -60.0
		add_child(p)
		p.play()
		_loops[n] = p

func _files(n: String) -> Array:
	if not _bank.has(n):
		var list: Array = []
		for i in 8:
			var path := "res://audio/sfx/%s_%d.ogg" % [n, i]
			if not ResourceLoader.exists(path):
				break
			list.append(load(path))
		_bank[n] = list
	return _bank[n]

## يعيد false إن لم يوجد الملف، ليعمل الصوت البديل
static func play(n: String, db := -6.0, pitch := 1.0, at := Vector3.INF) -> bool:
	if inst == null or not is_instance_valid(inst):
		return false
	return inst._play(n, db, pitch, at)

func _play(n: String, db: float, pitch: float, at: Vector3) -> bool:
	var list := _files(n)
	if list.is_empty():
		return false
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -1000)) < 45:
		return true
	_last[n] = now
	if n in ["hurt", "hit_heavy", "land"] and db > -10.0:
		Input.vibrate_handheld(35 if n != "hurt" else 60)
	if at != Vector3.INF and main != null and main.pl != null: # خفوت بالمسافة
		var d: float = at.distance_to(main.pl.global_position)
		if d > 45.0:
			return true
		db -= d * 0.45
	var p := _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = list[randi() % list.size()]
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.play()
	return true

func _loop(n: String, db: float, pitch: float, dt: float) -> void:
	var p := _loops.get(n) as AudioStreamPlayer
	if p == null:
		return
	p.volume_db = move_toward(p.volume_db, db, 60.0 * dt)
	p.pitch_scale = pitch

# الحركة تُقرأ من حالة اللاعب بدل بعثرة النداءات في الشيفرة
func _physics_process(dt: float) -> void:
	if main == null or main.pl == null or not main.pl.is_inside_tree():
		return
	var pl: CharacterBody3D = main.pl
	var rig := main.mech as MechRig
	var robot: bool = rig.robot or main.climbing
	var on := pl.is_on_floor()
	var spd := Vector2(pl.velocity.x, pl.velocity.z).length()
	if not main.is_physics_processing(): # مشهد مصوّر: الآلة واقفة
		spd = 0.0
	if robot != _robot:
		_play("transform", -5.0, 1.0, Vector3.INF)
	_robot = robot
	if on and robot and spd > 1.2:
		_walk += spd * dt
		if _walk > 1.9:
			_walk = 0.0
			_play("step", -15.0 + minf(spd, 8.0) * 0.6, 1.0, Vector3.INF)
	if main.climbing and pl.velocity.length() > 0.5:
		_walk += dt
		if _walk > 0.34:
			_walk = 0.0
			_play("climb", -14.0, 1.0, Vector3.INF)
	if _floor and not on and pl.velocity.y > 3.0:
		if not _play("jump", -11.0, 1.0, Vector3.INF):
			_play("servo", -13.0, 1.35, Vector3.INF)
	if on and not _floor and _air > 0.25:
		var hard := clampf(-_vy / 16.0, 0.0, 1.0)
		_play("land", -16.0 + hard * 12.0, 1.1 - hard * 0.25, Vector3.INF)
	_air = 0.0 if on else _air + dt
	_floor = on
	_vy = pl.velocity.y
	var dash: bool = main.dash_t > 0.0
	if dash and not _dash:
		_play("dash", -9.0, 1.0, Vector3.INF)
	_dash = dash
	if main.gp_on and not _hook:
		_play("hook", -8.0, 1.0, Vector3.INF)
	_hook = main.gp_on
	var drive := not robot and spd > 0.3
	_loop("engine", -22.0 + minf(spd, 14.0) if drive else -60.0, 0.75 + spd * 0.045, dt)
	var low := clampf(1.0 - (pl.global_position.y - BiomeWorld.WL) / 9.0, 0.0, 1.0)
	_loop("amb_sea", lerpf(-40.0, -20.0, low), 1.0, dt)
	_loop("amb_wind", lerpf(-24.0, -32.0, low), 1.0, dt)
