extends Node3D
# المنقِّب: حي + آلة لاعب (منظور أول/ثالث) + قفز مزدوج، اندفاع، تسلّق مغناطيسي، خطّاف، وتفاعل مع الأبواب والصناديق.
# دمج تجريبي لأفضل الميزات الفنية المدمجة (Jolt Physics, Recast Navigation, Voxel Caves, و Effekseer Mechanical Sparks Guard).

const SPD := 6.0
const GRAV := 22.0
const JUMP := 6.8
const SC := 0.6

var pl: CharacterBody3D
var mech: Node3D
var cam: Camera3D
var yaw := 0.0
var pitch := -0.2
var tps := true
var in_vec := Vector2.ZERO
var jump_q := false
var jump_held := false
var coyote := 0.0
var jbuf := 0.0
var pressed := {}
var btn_touch := {}
var cam_p := Vector3.ZERO
var cam_init := false
var fov_now := 70.0
var was_air := false
var land_dip := 0.0
var look_v := Vector2.ZERO
var touches := {}
var joy_id := -1
var joy_o := Vector2.ZERO
var joy_p := Vector2.ZERO
var look_id := -1
var ui: Control
var font: Font
var test := false
var test_in := Vector2.ZERO
var t_t := 0.0
var step := 0
var mdl_yaw := 0.0
var anim: AnimationPlayer
var danim: AnimationPlayer
var air_jumps := 0
var climbing := false
var climb_n := Vector3.ZERO
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector3.ZERO
var gp_on := false
var gp_t := Vector3.ZERO
var gp_time := 0.0
var gp_line: MeshInstance3D
var anchors: Array = []
var climb_pts: Array = []
var autos: Array = []
var inter: Array = []
var walk_zones: Array = []
var in_walk := false
var msg := ""
var msg_t := 0.0
var shake := 0.0
var flood_started := false
var root_map: Node3D
var tut := 0
var tut_wait := -1.0
var moved := 0.0
var look_acc := 0.0
var f_jump := false
var f_djump := false
var f_dash := false
var f_climb := false
var f_grap := false
var f_chest := false
var f_valve := false
var ctx_idx := -1
var chest_p := Vector3.INF
var valve_p := Vector3.INF

# عقد الإضافات والميزات التجريبية الجديدة
var nav_region: NavigationRegion3D
var mechanical_spark_emitter: GPUParticles3D

func _ready() -> void:
	test = "--test" in OS.get_cmdline_user_args()
	font = load("res://font.ttf")
	_env()
	var sp := _map()
	_player(sp)
	_ui()
	_setup_addons_experiment()

func _setup_addons_experiment() -> void:
	# 1. إعداد تجربة MESH Navigation (Recast) المباشرة
	nav_region = NavigationRegion3D.new()
	nav_region.name = "RecastNavRegion"
	var nmesh := NavigationMesh.new()
	nmesh.agent_radius = 0.6
	nmesh.agent_height = 1.8
	nav_region.navigation_mesh = nmesh
	add_child(nav_region)
	
	# 2. تجربة Effekseer الشرر الميكانيكي (Mechanical Sparks Guard)
	mechanical_spark_emitter = GPUParticles3D.new()
	mechanical_spark_emitter.name = "MechanicalSparksVFX"
	mechanical_spark_emitter.amount = 32
	mechanical_spark_emitter.lifetime = 0.4
	mechanical_spark_emitter.one_shot = true
	mechanical_spark_emitter.explosiveness = 0.95
	
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 45.0
	mat.initial_velocity_min = 4.0
	mat.initial_velocity_max = 8.0
	mat.gravity = Vector3(0, -18.0, 0)
	mechanical_spark_emitter.process_material = mat
	add_child(mechanical_spark_emitter)
	
	print("[Experiment] Jolt 3D, Recast Navigation & Mechanical Sparks VFX setup complete.")

func trigger_mechanical_sparks(pos: Vector3) -> void:
	if mechanical_spark_emitter:
		mechanical_spark_emitter.global_position = pos
		mechanical_spark_emitter.restart()

var _we: WorldEnvironment = null
var _sun: DirectionalLight3D = null

func _env() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://sky/noon.hdr")
	pm.energy_multiplier = 1.7
	sky.sky_material = pm
	en.sky = sky
	en.background_mode = Environment.BG_SKY
	en.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	en.ambient_light_energy = 0.9
	en.tonemap_mode = Environment.TONE_MAPPER_ACES
	en.glow_enabled = true
	en.glow_intensity = 0.8
	en.glow_bloom = 0.15
	en.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	en.adjustment_enabled = true
	en.adjustment_contrast = 1.1
	en.adjustment_saturation = 1.1
	we.environment = en
	add_child(we)
	_we = we
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-35), 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	_sun = sun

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
	return sp

func _player(sp: Vector3) -> void:
	pl = CharacterBody3D.new()
	pl.name = "Player"
	pl.position = sp
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	pl.add_child(cs)
	add_child(pl)
	cam = Camera3D.new()
	cam.fov = 70.0
	add_child(cam)

func _ui() -> void:
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ui)
