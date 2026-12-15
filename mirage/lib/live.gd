class_name Live
extends RefCounted
# دمج الوحدات التي كتبها فريق Gemini في اللعبة: مهام، أحداث عالم، وصناديق/جرار تفاعلية بفيزياء.

static var quests: QuestManager = null
static var events: WorldEvents = null

# ربط مدخل تفاعل Interactable بقائمة inters التي يستهلكها main: [anim, pos, radius, msg, label, Callable]
static func adapt(it: Interactable, host: Node, inter: Array, label := "") -> void:
	it.message.connect(func(t: String): if host != null and host.has_method("_say"): host.call("_say", t))
	var e: Array = ["", it.global_position if it.is_inside_tree() else it.position, 2.4, "", label if label != "" else it.get_interaction_prompt(), func(): it.interact(null)]
	inter.append(e)

static func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func chest(root: Node3D, pos: Vector3, rot_y: float, host: Node, inter: Array, reward := 15) -> void:
	var c := ChestInteractable.new()
	c.scrap_reward = reward
	c.position = pos
	c.rotation.y = rot_y
	root.add_child(c)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 0.55, 0.62)
	body.mesh = bm
	body.material_override = _mat(Color(0.33, 0.2, 0.1), 0.7)
	body.position = Vector3(0, 0.275, 0)
	c.add_child(body)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.55, -0.31)
	c.add_child(lid)
	var lm := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(1.04, 0.14, 0.66)
	lm.mesh = lb
	lm.material_override = _mat(Color(0.45, 0.3, 0.15), 0.6)
	lm.position = Vector3(0, 0.07, 0.31)
	lid.add_child(lm)
	var band := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(1.08, 0.04, 0.1)
	band.mesh = bb
	band.material_override = _mat(Color(0.55, 0.42, 0.18), 0.35, 0.8)
	band.position = Vector3(0, 0.15, 0.31)
	lid.add_child(band)
	c.lid_node = lid
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(1.0, 0.7, 0.62)
	col.shape = shp
	col.position = Vector3(0, 0.35, 0)
	c.add_child(col)
	adapt(c, host, inter)

static func setup(host: Node, env_node: WorldEnvironment, sun: DirectionalLight3D) -> void:
	quests = QuestManager.new()
	host.add_child(quests)
	var hud := QuestHud.new()
	host.add_child(hud)
	hud.bind_manager(quests)
	quests.message.connect(func(t: String): if host.has_method("_say"): host.call("_say", t))
	events = WorldEvents.new()
	events.environment = env_node
	events.sun = sun
	host.add_child(events)
	events.message.connect(func(t: String): if host.has_method("_say"): host.call("_say", t))
