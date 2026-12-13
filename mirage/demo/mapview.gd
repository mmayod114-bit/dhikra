extends Node3D
var fr := 0
var shots := []
func _ready() -> void:
	MirageLook.atmosphere(self)
	var ps = load("res://assets/district.glb")
	var root: Node3D = ps.instantiate()
	add_child(root)
	for c in root.find_children("Col_*", "MeshInstance3D", true, false):
		c.visible = false
	MirageLook.retexture(root)
	var q := Quarter.new()
	q.build(root, 90.0)
	Village.build_all(root, self, [])
	print("PERF ", Perf.apply(root))
	World.build(self, World.footprint(root))
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.far = 700
	cam.fov = 66
	add_child(cam)
	shots = [
		[Vector3(-3, 8.5, 100), Vector3(1, 5, 235), "r_a"],
		[Vector3(2.0, 2.6, 130), Vector3(-6, 3.5, 150), "r_b"],
		[Vector3(0, 11, 186), Vector3(0, 4, 100), "r_c"],
		[Vector3(-60, 20, 140), Vector3(0, 5, 170), "r_d"],
		[Vector3(0, 3.0, 105), Vector3(0, 1.2, 135), "r_f"],
		[Vector3(3, 3.5, 205), Vector3(2, 1.5, 226), "r_g"],
		[Vector3(0, 40, -150), Vector3(0, 5, 150), "r_e"],
		[Vector3(70, 14, 300), Vector3(70, 2, 336), "r_h"],
		[Vector3(-100, 6, 382), Vector3(-115, 3, 410), "r_i"],
		[Vector3(0, 60, 300), Vector3(60, 0, 420), "r_j"],
	]
func _process(_d: float) -> void:
	fr += 1
	var idx := fr / 14 - 1
	if idx >= shots.size():
		get_tree().quit()
		return
	if idx < 0:
		return
	var cam: Camera3D = get_node("Cam")
	if fr % 14 == 0:
		cam.global_position = shots[idx][0]
		cam.look_at(shots[idx][1], Vector3.UP)
	if fr % 14 == 10:
		get_viewport().get_texture().get_image().save_png("/tmp/%s.png" % shots[idx][2])
