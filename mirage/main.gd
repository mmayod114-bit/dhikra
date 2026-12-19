extends Node3D
# المنقِّب: حي + آلة لاعب + عالم مفتوح متطور (بث ديناميكي، أقاليم بيئية، وعشب كثيف تكيفي).

const SPD := 6.0
const GRAV := 22.0
const JUMP := 6.8

var pl: CharacterBody3D
var cam: Camera3D
var root_map: Node3D
var stream_mgr: StreamManager

func _ready() -> void:
	_env()
	var sp := _map()
	_player(sp)
	_setup_world_systems()

func _setup_world_systems() -> void:
	# 1. نظام بث العالم المتطور
	stream_mgr = StreamManager.new()
	stream_mgr.name = "WorldStreamer"
	add_child(stream_mgr)
	
	# تحديد حدود الحي الرئيسي لمنع تداخل العشب مع المباني
	var rect_main := World.footprint(root_map)
	stream_mgr.setup(pl, self, rect_main)
	
	print("[World] Scalable Biome & Streaming systems activated.")

func _env() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://sky/noon.hdr")
	sky.sky_material = pm
	en.sky = sky
	en.background_mode = Environment.BG_SKY
	en.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	en.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = en
	add_child(we)
	
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-35), 0)
	sun.shadow_enabled = true
	add_child(sun)

func _map() -> Vector3:
	var sp := Vector3(0, 0.5, 44)
	var ps = load("res://assets/district.glb"); if ps == null: ps = load("res://district.glb")
	if ps == null:
		push_error("district.glb missing")
		return sp
	var root: Node3D = ps.instantiate()
	root_map = root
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
		var mi := c as MeshInstance3D
		if nm == "Static_Mirage_PerimeterSand":
			mi.material_override = MatLib.mat("Ground083", 0.2)
		if nm.begins_with("Col_"):
			mi.create_trimesh_collision()
			mi.visible = false
			n_col += 1
		elif nm.begins_with("Static_") or nm.begins_with("Climb_") or nm.begins_with("Fountain_"):
			mi.create_trimesh_collision()
			if nm.begins_with("Climb_"):
				var sb := mi.get_child(mi.get_child_count() - 1)
				sb.set_meta("climb", true)
			n_col += 1
		elif nm.begins_with("Trigger_") or nm.begins_with("Zone_") or nm.begins_with("Link_") or nm.begins_with("Spawn_") or nm.begins_with("Mission_"):
			mi.visible = false
	# بيت Poly Haven في الساحة الجنوبية خارج البوابة الرئيسية، واجهته نحو البوابة (-Z)
	var dg := _gp(mr, "Door_Citadel_Main_Left")
	if dg != Vector3.INF:
		var hn := Node3D.new()
		hn.name = "House_PH_01"
		hn.position = Vector3(dg.x - 20.0, 0.0, dg.z + 25.0)
		hn.rotation.y = deg_to_rad(180.0)
		root.add_child(hn)
		HouseBuild.new().build(hn, false, true)
	MirageLook.retexture(root)
	var qt := Quarter.new()
	qt.host = self
	qt.build(root, 90.0)
	inter.append_array(qt.it.inters)
	Village.build_all(root, self, inter)
	Live.setup(self, _we, _sun)
	BiomeWorld.build(self, World.footprint(root))
	var dc := DayCycle.new()
	dc.name = "DayCycle"
	add_child(dc)
	dc.setup(_we, _sun)
	for cp in [Vector3(-4.2, 0, 140), Vector3(4.2, 0, 172), Vector3(-4.2, 0, 206), Vector3(73.5, 0, 338), Vector3(-111.5, 0, 413), Vector3(118.5, 0, 508), Vector3(-36.5, 0, 643)]:
		Live.chest(root, cp, randf() * TAU, self, inter, 15 + randi() % 20)
	if Live.quests != null:
		Live.quests.start("clock")
	print("PERF ", Perf.apply(root))
	var spn: Node = mr.find_child("Spawn_Player", true, false)
	if spn is Node3D:
		sp = (spn as Node3D).global_position
	for a in root.find_children("*", "AnimationPlayer", true, false):
		danim = a
	for n in mr.find_children("Grapple_Anchor_*", "Node3D", true, false):
		anchors.append((n as Node3D).global_position)
	for n in mr.find_children("Climb_Cracked_Wall_*", "Node3D", true, false):
		climb_pts.append((n as Node3D).global_position)
	for n in mr.find_children("Trigger_Walk_React_*", "Node3D", true, false):
		var t3 := n as Node3D
		walk_zones.append([t3.global_position, t3.scale * 0.5])
	var a1 := _gp(mr, "Door_Street_Gate_Left")
	var a9 := _gp(mr, "Door_Citadel_Main_Left")
	var a4 := _gp(mr, "Door_Central_Vault_Blast")
	if a1 != Vector3.INF: autos.append(["1_Main_Street_Gates", a1, 11.0, false])
	if a9 != Vector3.INF: autos.append(["9_Citadel_Grand_Gate", a9, 13.0, false])
	if a4 != Vector3.INF: autos.append(["4_Security_Arm_And_Vault_Door", a4, 11.0, false])
	for n in mr.find_children("Door_House_*", "Node3D", true, false):
		autos.append(["10_House_Interactive_Doors", (n as Node3D).global_position, 4.5, false])
	var c1 := _gp(mr, "Chest_01")
	var s1 := _gp(mr, "Switch_Flood_Valve_01")
	var b1 := _gp(mr, "Break_01")
	if c1 != Vector3.INF: inter.append(["5_Chest_And_Relic_Core", c1, 3.2, "تم فتح الصندوق", "افتح"]); chest_p = c1
	if s1 != Vector3.INF: inter.append(["8_Flood_Valve_Switch", s1, 3.2, "فُتح صمام الفيضان: اهرب للأعلى", "أدِر الصمام"]); valve_p = s1
	if b1 != Vector3.INF: inter.append(["6_Breakable_Impact_Sequence", b1, 3.5, "تحطّم الحاجز", "حطّم"])
	print("MAP colliders=", n_col, " anchors=", anchors.size(), " autos=", autos.size(), " spawn=", sp)
	return sp

func _player(sp: Vector3) -> void:
	pl = CharacterBody3D.new()
	pl.position = sp
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	pl.add_child(cs)
	add_child(pl)
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.7, 0)
	pl.add_child(cam)
