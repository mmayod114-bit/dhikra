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
	var ps = load("res://assets/district.glb")
	if ps == null: ps = load("res://district.glb")
	if ps:
		var root := ps.instantiate()
		root_map = root
		add_child(root)
		# تفعيل التصادم للمباني
		for c in root.find_children("Col_*", "MeshInstance3D", true, false):
			c.create_trimesh_collision()
			c.visible = false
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
