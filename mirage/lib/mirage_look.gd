extends RefCounted
class_name MirageLook
# طبقة المظهر: استبدال خامات الخريطة بخامات Poly Haven + جو Mirage (سماء، شمس دافئة، ضباب، توهج، ومكافحة التنميش).

const REMAP := {
	"Static_Mirage_Limestone": ["sandstone_blocks_05", 0.30],
	"Static_Mirage_Stucco": ["damaged_plaster", 0.45],
	"Static_Mirage_StreetPaver": ["medieval_blocks_02", 0.35],
	"Static_Mirage_Terracotta": ["roof_tiles", 0.45],
	"Static_Mirage_CedarTimber": ["fine_grained_wood", 0.7],
	"Static_Mirage_MutedTile": ["concrete_tiles", 0.3],
	"Static_Mirage_WarmOchre": ["sandstone_cracks", 0.45],
	"Static_Mirage_PerimeterSand": ["rocky_gravel", 0.25],
	"Static_Mirage_CanopyCloth": ["Fabric079", 0.6],
	"Static_Mirage_WovenRug": ["Carpet002", 0.6],
}

static func retexture(root: Node) -> void:
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var top: Node = c
		while top.get_parent() != null and top.get_parent().name != "Map_Root":
			top = top.get_parent()
		var nm := String(top.name)
		if REMAP.has(nm):
			var r: Array = REMAP[nm]
			var m := MatLib.mat(r[0], r[1])
			if m is StandardMaterial3D:
				var sm := m as StandardMaterial3D
				sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				sm.roughness = clampf(sm.roughness * 1.15, 0.4, 0.95)
			(c as MeshInstance3D).material_override = m
		else:
			_by_material(c as MeshInstance3D)

static func _by_material(mi: MeshInstance3D) -> void:
	if mi.mesh == null or mi.material_override != null:
		return
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m == null:
			continue
		var key := "Static_" + m.resource_name
		if REMAP.has(key):
			mi.set_surface_override_material(i, MatLib.mat(REMAP[key][0], REMAP[key][1]))

static func atmosphere(host: Node3D, hdri_name := "kloppenheim_06_puresky") -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = MatLib.hdri(hdri_name)
	sky.sky_material = pm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.7
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.06
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.88, 0.80, 0.68)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.1
	env.fog_height = 12.0
	env.fog_height_density = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	host.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, -52, 0)
	sun.light_color = Color(1.0, 0.82, 0.58)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.directional_shadow_blend_splits = true
	host.add_child(sun)
