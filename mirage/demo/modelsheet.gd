extends Node3D
# يعرض شبكة نماذج GLB تُحمَّل وقت التشغيل: godot ... res://demo/modelsheet.tscn -- <مجلد> <ناتج.png> [أول] [عدد]
var fr := 0
var out := ""
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var dir := a[0]
	out = a[1]
	var start := int(a[2]) if a.size() > 2 else 0
	var cnt := int(a[3]) if a.size() > 3 else 12
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var files: Array = []
	var d := DirAccess.open(dir)
	for f in d.get_files():
		if f.ends_with(".glb"):
			files.append(f)
	files.sort()
	files = files.slice(start, start + cnt)
	var cols := 4
	var i := 0
	for f in files:
		var st := GLTFState.new()
		var doc := GLTFDocument.new()
		var err := doc.append_from_file(dir + "/" + f, st)
		if err != OK:
			print("FAIL ", f)
			continue
		var n: Node3D = doc.generate_scene(st)
		add_child(n)
		var bb := AABB()
		var first := true
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		print(f, " size=", bb.size)
		var s := 3.0 / maxf(0.01, maxf(bb.size.x, maxf(bb.size.y, bb.size.z)))
		n.scale = Vector3.ONE * s
		n.position = Vector3((i % cols) * 4.0, -bb.position.y * s, -(i / cols) * 4.0) - bb.get_center() * s * Vector3(1, 0, 1)
		i += 1
	var cam := Camera3D.new()
	cam.name = "Cam"
	add_child(cam)
	var rows := (files.size() + cols - 1) / cols
	cam.position = Vector3(6.0, 7.5 + rows * 1.5, 7.0 + rows * 1.2)
	cam.look_at(Vector3(6.0, 0.8, -(rows - 1) * 2.0))
func _process(_d: float) -> void:
	fr += 1
	if fr == 12:
		get_viewport().get_texture().get_image().save_png(out)
		get_tree().quit()
