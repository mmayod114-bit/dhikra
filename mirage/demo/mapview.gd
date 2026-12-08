extends Node3D
var fr := 0
var shots := []
func _ready() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = MatLib.hdri("DayEnvironmentHDRI107")
	sky.sky_material = pm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 200
	add_child(sun)
	var ps = load("res://assets/district.glb")
	var root: Node3D = ps.instantiate()
	add_child(root)
	for c in root.find_children("Col_*", "MeshInstance3D", true, false):
		c.visible = false
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var t: Node = c
		while t.get_parent() != null and t.get_parent().name != "Map_Root":
			t = t.get_parent()
		if String(t.name) == "Static_Mirage_PerimeterSand":
			(c as MeshInstance3D).material_override = MatLib.mat("Ground083", 0.2)
	var mr: Node = root.find_child("Map_Root", true, false)
	var dg: Vector3 = (mr.find_child("Door_Citadel_Main_Left", true, false) as Node3D).global_position
	var hn := Node3D.new()
	hn.position = Vector3(dg.x - 20.0, 0.0, dg.z + 25.0)
	hn.rotation.y = deg_to_rad(180.0)
	root.add_child(hn)
	HouseBuild.new().build(hn, false, true)
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.far = 600
	add_child(cam)
	shots = [[Vector3(-8, 4, 66), Vector3(-25, 2, 83), "map_h1"], [Vector3(10, 22, 120), Vector3(-25, 2, 82), "map_h2"], [Vector3(-25, 1.9, 77.2), Vector3(-25, 1.4, 86), "map_h3"], [Vector3(-8, 45, 40), Vector3(-15, 0, 80), "map_h4"]]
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
