extends Node3D
# اختبار التفاعل: يبني الحي، يفعّل أول التفاعلات، ويصوّر النتيجة.
var fr := 0
var q: Quarter
var shake := 0.0
var log_msgs: Array = []
func _say(t: String) -> void:
	log_msgs.append(t)
func _ready() -> void:
	MirageLook.atmosphere(self)
	var root := Node3D.new()
	add_child(root)
	q = Quarter.new()
	q.host = self
	q.build(root, 90.0)
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.far = 500
	add_child(cam)
	var rbs := 0
	for n in root.find_children("*", "RigidBody3D", true, false):
		rbs += 1
	print("TEST inters=", q.it.inters.size(), " rigid=", rbs)
func _process(_d: float) -> void:
	fr += 1
	var cam: Camera3D = get_node("Cam")
	var ins: Array = q.it.inters
	if fr == 3:
		# موضع الكاميرا أمام أول بيت
		var p: Vector3 = ins[0][1]
		cam.global_position = p + Vector3(5.5, 2.2, 5.0)
		cam.look_at(p + Vector3(0, 1.2, 0))
	if fr == 20:
		var n := 0
		for e in ins:
			if n < 4 or String(e[4]).begins_with("حطّم") or String(e[4]).begins_with("أشعل"):
				(e[5] as Callable).call()
			n += 1
			if n > 14:
				break
		for rb in get_tree().root.find_children("*", "RigidBody3D", true, false):
			(rb as RigidBody3D).sleeping = false
			(rb as RigidBody3D).linear_velocity = Vector3(randf_range(-2, 2), 1.0, randf_range(2, 4))
	if fr == 90:
		get_viewport().get_texture().get_image().save_png("/tmp/it_a.png")
		print("MSGS ", log_msgs)
	if fr == 95:
		cam.global_position = Vector3(0.0, 3.0, 218.0)
		cam.look_at(Vector3(0, 2.0, 236.0))
	if fr == 100:
		get_viewport().get_texture().get_image().save_png("/tmp/it_b.png")
		cam.global_position = Vector3(0.0, 4.0, 90.0)
		cam.look_at(Vector3(0, 3.0, 115.0))
	if fr == 106:
		get_viewport().get_texture().get_image().save_png("/tmp/it_c.png")
		get_tree().quit()
