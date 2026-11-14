extends CharacterBody3D
# منظور أول مجرد: لا جسد ولا يدين. مشي هادئ، وتحكم لمسي (يسار: حركة، يمين: نظر).
var cam: Camera3D
var move_t := -1
var move_o := Vector2.ZERO
var move_v := Vector2.ZERO
var look_t := -1
const WALK := 3.0
const RUN := 5.2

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
	cam.fov = 72
	cam.near = 0.05
	add_child(cam)
	cam.current = true

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var half := get_viewport().get_visible_rect().size.x / 2.0
		if e.pressed:
			if e.position.x < half and move_t == -1:
				move_t = e.index
				move_o = e.position
			elif e.position.x >= half and look_t == -1:
				look_t = e.index
		else:
			if e.index == move_t:
				move_t = -1
				move_v = Vector2.ZERO
			if e.index == look_t:
				look_t = -1
	elif e is InputEventScreenDrag:
		if e.index == move_t:
			move_v = ((e.position - move_o) / 70.0).limit_length(1.0)
		elif e.index == look_t:
			rotation.y -= e.relative.x * 0.005
			cam.rotation.x = clampf(cam.rotation.x - e.relative.y * 0.004, -1.2, 1.2)

func _physics_process(dt: float) -> void:
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_key_pressed(KEY_A): v.x -= 1
	if Input.is_key_pressed(KEY_D): v.x += 1
	if Input.is_key_pressed(KEY_W): v.y -= 1
	if Input.is_key_pressed(KEY_S): v.y += 1
	v += move_v
	v = v.limit_length(1.0)
	var sp := RUN if Input.is_key_pressed(KEY_SHIFT) else WALK
	var dir := (global_transform.basis * Vector3(v.x, 0, v.y)) * sp
	velocity.x = dir.x
	velocity.z = dir.z
	velocity.y = velocity.y - 18.0 * dt if not is_on_floor() else 0.0
	move_and_slide()
