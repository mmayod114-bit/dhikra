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
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.far = 700
	cam.fov = 66
	add_child(cam)
	shots = [
		[Vector3(0, 60, 30), Vector3(0, 0, 100), "q_a"],
		[Vector3(1.5, 3.0, 96), Vector3(0, 3.0, 150), "q_street"],
		[Vector3(-70, 28, 120), Vector3(0, 3, 175), "q_side"],
		[Vector3(0, 9, 215), Vector3(0, 4, 150), "q_plaza"],
		[Vector3(-14, 7, 20), Vector3(5, 3, 70), "q_gate"],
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
		cam.look_at(shots[idx][1], Vector3(0, 0, -1) if idx == 0 else Vector3.UP)
	if fr % 14 == 10:
		get_viewport().get_texture().get_image().save_png("/tmp/%s.png" % shots[idx][2])
