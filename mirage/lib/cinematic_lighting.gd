class_name CinematicLightingSystem
extends Node3D

# نظام الإضاءة السينمائية الديناميكية والأجواء التكيفية (Cinematic Lighting & Dynamic Atmosphere)
# يغير درجة حرارة الإضاءة، حدة الظلال، والضباب الجوي حسب الوقت والمشهد.

enum TimeOfDay {
	MORNING_GOLDEN, # إشراقة الصباح الدافئة
	NOON_HARSH,     # ظهيرة صحراوية حادة وتباين قوي
	SUNSET_AMBER,   # غروب عنبري سينمائي مع ظلال ممتدة
	NIGHT_MOONLIGHT # ليل مقمر أزرق هادئ مع فوانيس كهرومانية
}

@export var current_time: TimeOfDay = TimeOfDay.SUNSET_AMBER

var sun_light: DirectionalLight3D
var world_env: WorldEnvironment

func apply_lighting_preset(host: Node3D, time_preset: TimeOfDay) -> void:
	current_time = time_preset
	
	# إنشاء أو جلب الإضاءة الرئيسية
	sun_light = host.find_child("SunLight", true, false) as DirectionalLight3D
	if sun_light == null:
		sun_light = DirectionalLight3D.new()
		sun_light.name = "SunLight"
		sun_light.shadow_enabled = true
		sun_light.directional_shadow_max_distance = 160.0
		sun_light.directional_shadow_blend_splits = true
		host.add_child(sun_light)
		
	world_env = host.find_child("WorldEnv", true, false) as WorldEnvironment
	if world_env == null:
		world_env = WorldEnvironment.new()
		world_env.name = "WorldEnv"
		host.add_child(world_env)
		
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	
	match time_preset:
		TimeOfDay.SUNSET_AMBER:
			# غروب سينمائي عنبري بظلال طويلة عميقة
			sun_light.rotation_degrees = Vector3(-14, -65, 0)
			sun_light.light_color = Color(1.0, 0.58, 0.28) # برتقالي عنبري دافئ
			sun_light.light_energy = 2.2
			
			sky_mat.sky_top_color = Color(0.22, 0.35, 0.68)
			sky_mat.sky_horizon_color = Color(0.92, 0.52, 0.22)
			sky_mat.ground_horizon_color = Color(0.75, 0.42, 0.20)
			
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_color = Color(0.85, 0.45, 0.22)
			env.ambient_light_energy = 0.8
			
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 0.85
			env.adjustment_enabled = true
			env.adjustment_saturation = 1.25
			env.adjustment_contrast = 1.12
			
			env.fog_enabled = true
			env.fog_light_color = Color(0.90, 0.55, 0.28)
			env.fog_density = 0.003
			env.fog_height = 8.0
			env.fog_height_density = 0.08

		TimeOfDay.MORNING_GOLDEN:
			sun_light.rotation_degrees = Vector3(-28, -25, 0)
			sun_light.light_color = Color(1.0, 0.88, 0.65)
			sun_light.light_energy = 1.6
			
			sky_mat.sky_top_color = Color(0.35, 0.55, 0.85)
			sky_mat.sky_horizon_color = Color(0.95, 0.82, 0.55)
			
			env.ambient_light_energy = 0.9
			env.tonemap_mode = Environment.TONE_MAPPER_ACES
			
		TimeOfDay.NOON_HARSH:
			sun_light.rotation_degrees = Vector3(-68, -40, 0)
			sun_light.light_color = Color(1.0, 0.96, 0.88)
			sun_light.light_energy = 2.0
			
			sky_mat.sky_top_color = Color(0.18, 0.45, 0.82)
			sky_mat.sky_horizon_color = Color(0.82, 0.88, 0.92)
			
			env.ambient_light_energy = 1.0
			env.tonemap_mode = Environment.TONE_MAPPER_ACES

	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.08
	
	world_env.environment = env
	print("[LightingSystem] Applied Cinematic Preset: ", TimeOfDay.keys()[time_preset])
