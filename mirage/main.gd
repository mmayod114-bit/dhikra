extends Node3D
# المنقِّب: الأساس — حي واحد + لاعب (الآلة) بمنظور أول/ثالث + أزرار لمس

const SPD := 7.0
const GRAV := 22.0
const JUMP := 7.0

var pl: CharacterBody3D
var mech: Node3D
var cam: Camera3D
var yaw := 0.0
var pitch := -0.22
var tps := true
var in_vec := Vector2.ZERO
var jump_q := false
var joy_id := -1
var joy_o := Vector2.ZERO
var joy_p := Vector2.ZERO
var look_id := -1
var ui: Control
var font: Font
var test := false
var test_in := Vector2.ZERO
var t_t := 0.0
var step := 0
var mdl_yaw := 0.0
var anim: AnimationPlayer

func _ready() -> void:
	test = "--test" in OS.get_cmdline_user_args()
	font = load("res://font.ttf")
	_env()
	var sp := _map()
	_player(sp)
	_ui()

func _env() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://sky/noon.hdr")
	pm.energy_multiplier = 1.7
	sky.sky_material = pm
	en.sky = sky
	en.background_mode = Environment.BG_SKY
	en.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	en.ambient_light_energy = 0.9
	en.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	en.fog_enabled = true
	en.fog_light_color = Color(0.82, 0.78, 0.7)
	en.fog_density = 0.0025
	we.environment = en
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-35), 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

func _map() -> Vector3:
	var sp := Vector3(0, 0.5, 44)
	var ps = load("res://assets/district.glb")
	if ps == null:
		push_error("district.glb missing")
		return sp
	var root: Node3D = ps.instantiate()
	add_child(root)
	var mr: Node = root.find_child("Map_Root", true, false)
	if mr == null:
		mr = root
	var n_col := 0
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var top: Node = c
		while top.get_parent() != null and top.get_parent() != mr:
			top = top.get_parent()
		var nm := String(top.name)
		if nm.begins_with("Col_"):
			(c as MeshInstance3D).create_trimesh_collision()
			(c as MeshInstance3D).visible = false
			n_col += 1
		elif nm.begins_with("Static_") or nm.begins_with("Climb_") or nm.begins_with("Fountain_"):
			(c as MeshInstance3D).create_trimesh_collision()
			n_col += 1
		elif nm.begins_with(("Trigger_")) or nm.begins_with("Zone_") or nm.begins_with("Link_") or nm.begins_with("Spawn_") or nm.begins_with("Mission_"):
			(c as MeshInstance3D).visible = false
	var spn: Node = mr.find_child("Spawn_Player", true, false)
	if spn is Node3D:
		sp = (spn as Node3D).global_position
	print("MAP colliders=", n_col, " spawn=", sp)
	for a in root.find_children("*", "AnimationPlayer", true, false):
		print("MAP anim: ", (a as AnimationPlayer).get_animation_list())
	return sp

func _player(sp: Vector3) -> void:
	pl = CharacterBody3D.new()
	add_child(pl)
	pl.position = sp + Vector3(0, 0.3, 0)
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.7
	sh.height = 1.6
	cs.shape = sh
	cs.position.y = 0.8
	pl.add_child(cs)
	var ps = load("res://assets/player_mech.glb")
	mech = ps.instantiate()
	mech.position.y = 0.36
	pl.add_child(mech)
	for a in mech.find_children("*", "AnimationPlayer", true, false):
		anim = a
		print("MECH anim: ", anim.get_animation_list())
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 500.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true

func _ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_ui)
	cl.add_child(ui)

func _btn_jump() -> Array:
	var sz := ui.size
	return [Vector2(sz.x - 120, sz.y - 120), 58.0]

func _btn_view() -> Array:
	var sz := ui.size
	return [Vector2(sz.x - 60, 56), 38.0]

func _draw_ui() -> void:
	var bj := _btn_jump()
	var bv := _btn_view()
	ui.draw_circle(bj[0], bj[1], Color(1, 1, 1, 0.18))
	ui.draw_arc(bj[0], bj[1], 0.0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
	ui.draw_string(font, bj[0] + Vector2(-26, 9), "قفز", HORIZONTAL_ALIGNMENT_CENTER, 52, 24, Color(1, 1, 1, 0.9))
	ui.draw_circle(bv[0], bv[1], Color(1, 1, 1, 0.18))
	ui.draw_arc(bv[0], bv[1], 0.0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
	ui.draw_string(font, bv[0] + Vector2(-30, 8), "منظور", HORIZONTAL_ALIGNMENT_CENTER, 60, 20, Color(1, 1, 1, 0.9))
	if joy_id >= 0:
		ui.draw_circle(joy_o, 70.0, Color(1, 1, 1, 0.12))
		ui.draw_circle(joy_p, 30.0, Color(1, 1, 1, 0.35))

func _hit(p: Vector2, b: Array) -> bool:
	return p.distance_to(b[0]) <= b[1] + 10.0

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var e := ev as InputEventScreenTouch
		if e.pressed:
			if _hit(e.position, _btn_jump()):
				jump_q = true
			elif _hit(e.position, _btn_view()):
				tps = not tps
			elif e.position.x < ui.size.x * 0.45 and joy_id < 0:
				joy_id = e.index
				joy_o = e.position
				joy_p = e.position
			elif look_id < 0:
				look_id = e.index
		else:
			if e.index == joy_id:
				joy_id = -1
				in_vec = Vector2.ZERO
			if e.index == look_id:
				look_id = -1
		ui.queue_redraw()
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		if d.index == joy_id:
			var v := (d.position - joy_o)
			if v.length() > 70.0:
				v = v.normalized() * 70.0
			joy_p = joy_o + v
			in_vec = Vector2(v.x / 70.0, -v.y / 70.0)
		elif d.index == look_id:
			yaw -= d.relative.x * 0.006
			pitch = clampf(pitch - d.relative.y * 0.006, -1.2, 0.9)
		ui.queue_redraw()
	elif ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var k := (ev as InputEventKey).keycode
		if k == KEY_SPACE:
			jump_q = true
		elif k == KEY_V:
			tps = not tps

func _kb() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): v.y += 1.0
	if Input.is_key_pressed(KEY_S): v.y -= 1.0
	if Input.is_key_pressed(KEY_D): v.x += 1.0
	if Input.is_key_pressed(KEY_A): v.x -= 1.0
	if Input.is_key_pressed(KEY_LEFT): yaw += 0.03
	if Input.is_key_pressed(KEY_RIGHT): yaw -= 0.03
	return v

func _physics_process(dt: float) -> void:
	var iv := in_vec + _kb()
	if test:
		iv = test_in
	if iv.length() > 1.0:
		iv = iv.normalized()
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var rt := Vector3(cos(yaw), 0, -sin(yaw))
	var dir := fwd * iv.y + rt * iv.x
	var hv := Vector2(pl.velocity.x, pl.velocity.z)
	hv = hv.lerp(Vector2(dir.x, dir.z) * SPD, minf(1.0, dt * 10.0))
	pl.velocity.x = hv.x
	pl.velocity.z = hv.y
	if pl.is_on_floor():
		pl.velocity.y = -1.0
		if jump_q:
			pl.velocity.y = JUMP
	else:
		pl.velocity.y -= GRAV * dt
	jump_q = false
	pl.move_and_slide()
	if dir.length() > 0.1:
		mdl_yaw = lerp_angle(mdl_yaw, atan2(-dir.x, -dir.z), minf(1.0, dt * 9.0))
	mech.rotation.y = mdl_yaw
	if pl.global_position.y < -20.0:
		pl.global_position = Vector3(0, 1.0, 44)
		pl.velocity = Vector3.ZERO

func _process(dt: float) -> void:
	var head := pl.global_position + Vector3(0, 1.25, 0)
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	if tps:
		mech.visible = true
		var want := head + b * Vector3(0, 0, 5.0)
		var q := PhysicsRayQueryParameters3D.create(head, want, 1, [pl.get_rid()])
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		var pos := want
		if not h.is_empty():
			pos = (h["position"] as Vector3) - (want - head).normalized() * 0.3
		cam.global_position = pos
	else:
		mech.visible = false
		cam.global_position = pl.global_position + Vector3(0, 0.95, 0) + Vector3(-sin(yaw), 0, -cos(yaw)) * 0.4
	cam.global_basis = b
	if test:
		_autotest(dt)

func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/mir_%s.png" % name)

func _autotest(dt: float) -> void:
	t_t += dt
	if step == 0 and t_t > 1.5:
		_shot("spawn")
		print("TEST pos0=", pl.global_position, " floor=", pl.is_on_floor())
		test_in = Vector2(0, 1)
		step = 1
	elif step == 1 and t_t > 5.0:
		print("TEST pos1=", pl.global_position)
		test_in = Vector2.ZERO
		jump_q = true
		step = 2
	elif step == 2 and t_t > 5.4:
		_shot("tps")
		tps = false
		step = 3
	elif step == 3 and t_t > 6.2:
		_shot("fps")
		print("TEST done pos=", pl.global_position)
		get_tree().quit()
