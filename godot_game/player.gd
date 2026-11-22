extends CharacterBody3D
var sens := 1.0
# منظور أول مجرد: لا جسد ولا يدين. مشي هادئ، وتحكم لمسي (يسار: حركة، يمين: نظر).
var cam: Camera3D
var move_t := -1
var move_o := Vector2.ZERO
var move_v := Vector2.ZERO
var look_t := -1
var joy: Control
var look_v := Vector2.ZERO
const WALK := 3.0
const RUN := 5.2
var spd_mul := 1.0
var jump_mul := 1.0
var hook_rng := 24.0

func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	cam = Camera3D.new()
	cam.name = "Cam"
	cam.position.y = 1.62
	cam.fov = 68
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	var cl := CanvasLayer.new()
	cl.layer = 5
	joy = Control.new()
	joy.set_script(load("res://joy.gd"))
	cl.add_child(joy)
	add_child(cl)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var half := get_viewport().get_visible_rect().size.x / 2.0
		if e.pressed:
			if e.position.x < half and move_t == -1:
				move_t = e.index
				move_o = e.position
				joy.o = e.position
				joy.on = true
			elif e.position.x >= half and look_t == -1:
				look_t = e.index
		else:
			if e.index == move_t:
				move_t = -1
				move_v = Vector2.ZERO
				joy.on = false
				joy.v = Vector2.ZERO
				joy.queue_redraw()
			if e.index == look_t:
				look_t = -1
	elif e is InputEventScreenDrag:
		if e.index == move_t:
			move_v = ((e.position - move_o) / 70.0).limit_length(1.0)
			if move_v.length() < 0.12: move_v = Vector2.ZERO
			joy.v = move_v
			joy.queue_redraw()
		elif e.index == look_t:
			rotation.y -= e.relative.x * 0.0075 * sens
			cam.rotation.x = clampf(cam.rotation.x - e.relative.y * 0.006 * sens, -1.2, 1.2)

func _physics_process(dt: float) -> void:
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_key_pressed(KEY_A): v.x -= 1
	if Input.is_key_pressed(KEY_D): v.x += 1
	if Input.is_key_pressed(KEY_W): v.y -= 1
	if Input.is_key_pressed(KEY_S): v.y += 1
	v += move_v
	v = v.limit_length(1.0)
	var sp := RUN if (Input.is_key_pressed(KEY_SHIFT) or move_v.length() > 0.92) else WALK
	var dir := (global_transform.basis * Vector3(v.x, 0, v.y)) * sp * spd_mul
	var acc := 14.0 if is_on_floor() else 5.0
	velocity.x = lerpf(velocity.x, dir.x, clampf(acc * dt, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, dir.z, clampf(acc * dt, 0.0, 1.0))
	if is_on_floor():
		coyote = 0.12
	else:
		coyote = maxf(coyote - dt, 0.0)
	buffer_t = maxf(buffer_t - dt, 0.0)
	if Input.is_key_pressed(KEY_SPACE):
		jump()
	hook_cd = maxf(hook_cd - dt, 0.0)
	if hooking:
		var to := hook_to - global_position
		if to.length() < 0.5 or hook_life <= 0.0:
			hooking = false
			velocity.y = 0.0
		else:
			hook_life -= dt
			velocity = to.normalized() * 15.0
			move_and_slide()
			return
	velocity.y = velocity.y - 18.0 * dt if not is_on_floor() else 0.0
	if want_jump:
		buffer_t = 0.12
	want_jump = false
	if buffer_t > 0.0 and coyote > 0.0:
		velocity.y = 6.4 * jump_mul
		buffer_t = 0.0
		coyote = 0.0
	if boost > 0.0:
		velocity.y = boost
		boost = 0.0
		coyote = 0.0
	var was_air := not is_on_floor()
	var fall_v := velocity.y
	move_and_slide()
	if was_air and is_on_floor() and fall_v < -6.0:
		dip = clampf(-fall_v * 0.03, 0.05, 0.3)
	_feel(dt)

var want_jump := false
var coyote := 0.0
var buffer_t := 0.0
var boost := 0.0
var dip := 0.0
var bob_t := 0.0
var cam_y0 := -1.0

func _feel(dt: float) -> void:
	if cam_y0 == -1.0:
		cam_y0 = cam.position.y
	var sp2 := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and sp2 > 1.0:
		bob_t += dt * (7.0 + sp2)
	dip = maxf(dip - dt * 0.8, 0.0)
	var amp := clampf(sp2 * 0.006, 0.0, 0.04) if is_on_floor() else 0.0
	cam.position.y = cam_y0 + sin(bob_t) * amp - dip
var hooking := false
var hook_to := Vector3.ZERO
var hook_life := 0.0
var hook_cd := 0.0

var sacred_hit := false

func in_sacred(q: Vector3) -> bool:
	return q.y > 13.0 and q.x > -16.0 and q.x < 16.0 and q.z > -353.0 and q.z < -324.0

func jump() -> void:
	if in_sacred(global_position):
		return
	want_jump = true

func fire_hook() -> bool:
	sacred_hit = false
	if hook_cd > 0.0 or hooking:
		return false
	if in_sacred(global_position):
		sacred_hit = true
		return false
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * hook_rng
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return false
	if in_sacred(h.position):
		sacred_hit = true
		return false
	var n: Vector3 = h.normal
	hook_to = h.position + n * 0.8 + Vector3(0, 0.1 if n.y >= 0.6 else -0.2, 0)
	hooking = true
	hook_life = 2.5
	hook_cd = 1.2
	return true
