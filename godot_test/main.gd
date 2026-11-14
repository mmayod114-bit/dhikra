extends Node3D
var f := 0
func mat(c: Color, r := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; return m
func box(p: Vector3, s: Vector3, m: Material) -> void:
	var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; n.mesh = b; n.material_override = m; n.position = p; add_child(n)
func _ready() -> void:
	var sand := mat(Color(0.82, 0.7, 0.48)); var gold := mat(Color(0.9, 0.75, 0.3), 0.35); var tq := mat(Color(0.1, 0.5, 0.5), 0.4)
	box(Vector3(0, -0.1, 0), Vector3(200, 0.2, 200), mat(Color(0.65, 0.55, 0.38)))
	box(Vector3(0, 6, -20), Vector3(40, 12, 1.5), sand)
	box(Vector3(-20, 6, -10), Vector3(1.5, 12, 20), sand)
	box(Vector3(20, 6, -10), Vector3(1.5, 12, 20), sand)
	for i in range(-3, 4):
		box(Vector3(i * 5.5, 3, 0), Vector3(1, 6, 1), mat(Color(0.9, 0.88, 0.82)))
	var d := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 9; s.height = 18; d.mesh = s; d.material_override = tq; d.position = Vector3(0, 12, -10); add_child(d)
	var mn := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 1.2; c.bottom_radius = 1.6; c.height = 34; mn.mesh = c; mn.material_override = sand; mn.position = Vector3(26, 17, -16); add_child(mn)
	box(Vector3(26, 35, -16), Vector3(2.6, 1, 2.6), gold)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 40, 0); sun.shadow_enabled = true; add_child(sun)
	var env := Environment.new(); env.background_mode = Environment.BG_SKY; var sk := Sky.new(); sk.sky_material = ProceduralSkyMaterial.new(); env.sky = sk
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var cam := Camera3D.new(); cam.position = Vector3(0, 1.7, 22); cam.fov = 66; add_child(cam)
func _process(_d: float) -> void:
	f += 1
	if f == 20:
		get_viewport().get_texture().get_image().save_png("res://shot.png")
		print("SHOT_SAVED")
		get_tree().quit()
