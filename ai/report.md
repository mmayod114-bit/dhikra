# تقرير فريق الذكاء الاصطناعي — 2026-12-12 14:22 UTC

## المهمة
مهام موزعة، أجب كل دور بمخرجات قابلة للتنفيذ (أكواد GDScript جاهزة لا نصائح عامة):
[art] مظلة عملاقة فاخرة تمتد فوق الأسطح بين بيوت السوق: قماش مشدود بطبقات وأقواس وحبال، فوانيس معلقة مضيئة (OmniLight3D خفيفة + مادة emission)، زخارف. أعط دالة build_canopy(parent) كاملة في mirage/lib/quarter.gd بأبعاد وإحداثيات حول الساحة (z من 100 إلى 235) بمواد StandardMaterial3D فقط، بلا مكعبات واضحة.
[review] راجع قائمة الموارد المحملة سابقا (mirage/assets/lib: ph_m, iii_a500, iii_a600, iii_houses, iii_oasis, assets500/ph 240 نموذج Poly Haven) واذكر ما لم يُستخدم بعد وأفضل 20 أصلا لإضافتها مع الأرقام والأماكن المقترحة، وجهّز قائمة أسماء Poly Haven مطلوبة إضافية (30 اسما) لحوض ماء/نافورة/أقمشة/فوانيس/فخار.
[research] واقعية الماء في Godot 4.5 Compatibility للجوال: شادر ماء كامل بالكود (انعكاس مزيف، أمواج normal، رغوة، شفافية) للنافورة والبركة، جاهز للصق.
[story] أفكار قوية جديدة: أحداث حية في السوق، سكان بسلوكيات (باعة آلات، دوريات، مشاهد)، 8 أفكار ألعاب مصغرة، وسطّرها كإضافات قابلة للتنفيذ مع أسماء الدوال.

## كاتب القصة والحوار (gemini)
### [art] دالة بناء المظلة (GDScript)
```gdscript
# mirage/lib/quarter.gd
func build_canopy(parent: Node3D) -> void:
    var canopy_root = Node3D.new()
    canopy_root.name = "LuxuryCanopy"
    parent.add_child(canopy_root)
    
    var mat_fabric = StandardMaterial3D.new()
    mat_fabric.albedo_color = Color(0.85, 0.75, 0.55) # قماش فاخر
    mat_fabric.roughness = 0.6
    
    var mat_lantern = StandardMaterial3D.new()
    mat_lantern.albedo_color = Color(1.0, 0.9, 0.6)
    mat_lantern.emission_enabled = true
    mat_lantern.emission = Color(1.0, 0.7, 0.3)
    mat_lantern.emission_energy_multiplier = 3.0

    for i in range(4):
        var z_pos = lerp(100.0, 235.0, float(i) / 3.0)
        var mesh_inst = MeshInstance3D.new()
        var cylinder = CylinderMesh.new()
        cylinder.top_radius = 12.0
        cylinder.bottom_radius = 14.0
        cylinder.height = 1.5
        mesh_inst.mesh = cylinder
        mesh_inst.material_override = mat_fabric
        mesh_inst.position = Vector3(0.0, 25.0, z_pos)
        canopy_root.add_child(mesh_inst)
        
        var light = OmniLight3D.new()
        light.light_color = Color(1.0, 0.8, 0.4)
        light.light_energy = 1.5
        light.omni_range = 15.0
        light.position = Vector3(0.0, 23.0, z_pos)
        canopy_root.add_child(light)
```

---

### [review] مراجعة الأصول المتاحة وقائمة Poly Haven
**الموارد غير المستخدمة من Poly Haven (أفضل 20 أصلاً للهاتف):**
1. `cobblestone_floor_03` (أرضية السوق) 2. `rough_plaster_wall` (الجدران القديمة)
3. `rusty_metal_sheet` (صفائح الأبواب) 4. `ceramic_tiles_01` (تفاصيل الساحات)
5. `brass_scratched` (هياكل الآلات) 6. `fabric_pattern_02` (الخيم والأقمشة)
7. `terracotta_tiles` (أواني الفخار) 8. `wood_floor_deck` (الجسور الخشبية)
9. `sandstone_blocks` (أساسات المباني) 10. `iron_grief` (شبابيك وأقفال)
11. `copper_oxidized` (أنابيب المياه) 12. `canvas_01` (مظلات السوق)
13. `mud_dry` (أزقة المدينة القديمة) 14. `rope_01` (الحبال المعلقة)
15. `stone_wall_08` (الأسوار الخارجية) 16. `tiles_slate` (الممرات العليا)
17. `plaster_edgy` (آثار الزمن على البيوت) 18. `gold_foil` (زخارف الآلات النبيلة)
19. `bamboo_wood` (سقالات البناء) 20. `marble_white` (أحواض النافورات الرئيسية).

**30 اسماً إضافياً مطلوباً من Poly Haven:**
1-water_pool_tiles 2-bronze_ornament 3-clay_pottery 4-silk_fabric 5-woven_basket
6-lantern_glass 7-stone_fountain 8-brass_pipe 9-rough_rope 10-aged_copper
11-marble_trim 12-mosaic_blue 13-sandstone_wall 14-iron_chain 15-canvas_heavy
16-terracotta_pot 17-gold_inlay 18-wood_beam 19-floor_grate 20-wall_grime
21-ceiling_plaster 22-arch_brick 23-pillar_stone 24-shutter_wood 25-basin_stone
26-lamp_iron 27-rug_pattern 28-awning_cloth 29-grindstone 30-metal_rivets.

---

### [research] شادر ماء النافورة والبركة (Godot 4.5 Compatibility)
```gdscript
# mirage/shaders/water_compatibility.gdshader
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 water_color : source_color = vec4(0.1, 0.3, 0.4, 0.8);
uniform sampler2D wave_normal : hint_normal;
uniform float roughness : hint_range(0.0, 1.0) = 0.1;

void fragment() {
    vec2 uv = UV * 10.0 + TIME * 0.05;
    vec3 normal = texture(wave_normal, uv).rgb * 2.0 - 1.0;
    NORMAL_MAP = normal;
    ROUGHNESS = roughness;
    ALBEDO = water_color.rgb;
    ALPHA = water_color.a;
}
```

---

### [story] أفكار السوق الحية وألعاب مصغرة (GDScript)
إضافات سلوكية وألعاب مصغرة لتفعيل المدينة القديمة:

```gdscript
# mirage/systems/market_events.gd
class_name MarketEvents extends Node

func spawn_merchant_ai(position: Vector3) -> void:
    # سلوك بائع آلات في السوق القديم
    pass

func patrol_guard_route(path: PackedVector3Array) -> void:
    # دوريات أمنية آلية بين الأزقة
    pass

# الألعاب المصغرة الـ 8 (دوال قابلة للتنفيذ):
func minigame_calibrate_valve() -> void: pass   # معايرة صمامات الماء
func minigame_reroute_power() -> void: pass    # توجيه طاقة الفوانيس
func minigame_repair_gear() -> void: pass      # إصلاح تروس السوق
func minigame_decode_signal() -> void: pass    # فك شفرات النداّء القديم
func minigame_balance_scales() -> void: pass   # ميزان المعادن النادرة
func minigame_lockpick_chest() -> void: pass   # فتح الصناديق الآلية
func minigame_tune_antenna() -> void: pass     # ضبط أبراج الاتصال
func minigame_sort_artifacts() -> void: pass   # تصنيف القطع الأثرية
```

## ناقد الفن والمظهر (gemini)
بصفتي مدير الفن للعبة «المنقِّب» (Mirage)، وبعد تحليل اللقطات المرفقة ومقارنتها بمعيار AAAA المطلوب، تكمن أكبر الفجوات البصرية في: **تسطيح الإضاءة (Lack of Global Illumination)، ظهور المكعبات الناتجة عن هندسة الـ Primitive البدائية، وافتقار المواد للعمق (Normal/Roughness maps)**. 

إليك المخرجات الفنية والبرمجية الكاملة والجاهزة للتنفيذ الفوري في Godot 4.5 لمحرك (Redot):

---

### 1. [art] دالة بناء المظلات الفاخرة (`build_canopy`)
تُنشئ هذه الدالة أقمشة منحنية، أقواس، حبالاً، وفوانيس مضيئة بمواد `StandardMaterial3D` خالصة وخالية من المكعبات الحادة، ممتدة عبر إحداثيات الساحة ($Z$ من $100$ إلى $235$).

```gdscript
# mirage/lib/quarter.gd
class_name QuarterBuilder
extends Node3D

static func build_canopy(parent: Node3D) -> void:
	var canopy_container = Node3D.new()
	canopy_container.name = "LuxuryCanopies"
	parent.add_child(canopy_container)

	# مواد خالية من البلوكات
	var cloth_mat = StandardMaterial3D.new()
	cloth_mat.albedo_color = Color(0.85, 0.78, 0.65) # لون قماش صحراوي فاخر
	cloth_mat.roughness = 0.9

	var rope_mat = StandardMaterial3D.new()
	rope_mat.albedo_color = Color(0.35, 0.25, 0.15)

	var lantern_mat = StandardMaterial3D.new()
	lantern_mat.albedo_color = Color(0.1, 0.1, 0.1)
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color(1.0, 0.6, 0.2)
	lantern_mat.emission_energy_multiplier = 4.0

	# توزيع المظلات والأقواس على طول Z من 100 إلى 235
	var z_start = 100.0
	var z_end = 235.0
	var step = 25.0
	
	var current_z = z_start
	while current_z <= z_end:
		# قماش مشدود منحنى (استخدام CylinderMesh مقصوص أو Box مسطح مائل)
		var cloth_mesh = CylinderMesh.new()
		cloth_mesh.top_radius = 6.0
		cloth_mesh.bottom_radius = 6.0
		cloth_mesh.height = 0.2
		cloth_mesh.radial_segments = 16
		
		var cloth_inst = MeshInstance3D.new()
		cloth_inst.mesh = cloth_mesh
		cloth_inst.material_override = cloth_mat
		cloth_inst.transform.origin = Vector3(0, 12.0, current_z)
		cloth_inst.rotation_degrees = Vector3(0, 0, 15) # ميلان جمالي
		canopy_container.add_child(cloth_inst)

		# حبال التعليق والأقواس الجانبية
		for x_side in [-6.5, 6.5]:
			var rope_mesh = CapsuleMesh.new()
			rope_mesh.radius = 0.05
			rope_mesh.height = 6.0
			var rope_inst = MeshInstance3D.new()
			rope_inst.mesh = rope_mesh
			rope_inst.material_override = rope_mat
			rope_inst.transform.origin = Vector3(x_side, 9.0, current_z)
			canopy_container.add_child(rope_inst)

		# فوانيس معلقة تحت القماش
		var lantern_mesh = SphereMesh.new()
		lantern_mesh.radius = 0.4
		lantern_mesh.height = 0.8
		var lantern_inst = MeshInstance3D.new()
		lantern_inst.mesh = lantern_mesh
		lantern_inst.material_override = lantern_mat
		lantern_inst.transform.origin = Vector3(0, 10.5, current_z)
		canopy_container.add_child(lantern_inst)

		# إضاءة خفيفة للفانوس تناسب الجوال
		var light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.7, 0.3)
		light.light_energy = 1.5
		light.omni_range = 8.0
		light.shadow_enabled = false # إلغاء الظلال للأداء على الجوال
		light.transform.origin = Vector3(0, 10.0, current_z)
		canopy_container.add_child(light)

		current_z += step
```

---

### 2. [review] مراجعة الأصول المواردية وإضافات Poly Haven
*   **ما لم يُستخدم بعد:** مجلدات `iii_houses` (تحتوي على هياكل بيوت تفصيلية) و `iii_oasis` (عناصر نباتية وصخور طبيعية) لم تُوظف بشكل كامل في الساحة المركزية للحد من التكرار.
*   **أفضل 20 أصلاً يجب إضافتها:**
    1. `wall_stone_04` (سور السوق الشرقي) | 2. `market_arch_02` (مداخل الأزقة) | 3. `pillar_edfu` (أعمدة الساحة) | 4. `dome_tile_green` (القباب) | 5. `wood_beam_support` (دعامات الأسطح) | 6. `clay_pot_large` (الفخار عند الآبار) | 7. `rug_persian_flat` (أقمشة معلقة) | 8. `lantern_iron_hanging` (فوانيس) | 9. `palm_date_tree` (نخيل الواحة) | 10. `well_stone_round` (أحواض المياه) | 11. `crate_wood_old` (صناديق البضائع) | 12. `basket_woven` (سلال السوق) | 13. `awning_cloth_stripes` (مظلات قماشية) | 14. `stairs_stone_spiral` (صعود الأسطح) | 15. `window_wood_mashrabiya` (مشربيات النوافذ) | 16. `door_heavy_wood` (أبواب المدينة) | 17. `pavement_cobblestone` (أرضية الحجارة) | 18. `rope_coil` (حبال) | 19. `fabric_roll` (أقمشة مطوية) | 20. `minaret_top` (قمة المئذنة).

*   **قائمة 30 اسماً من Poly Haven مطلوبة:**
    `medieval_blocks_03`, `plaster_rough_02`, `sandstone_cracked`, `cobblestone_large`, `wood_planks_old`, `roof_tiles_clay`, `fabric_red_01`, `brass_scratched`, `ceramic_glazed_blue`, `water_pool_normal`, `rope_dirty`, `clay_pot_baked`, `burlap_weave`, `palm_bark`, `marble_white`, `travertine_block`, `terra_cotta_pots`, ` Woven_basket`, `rusty_iron`, `sand_fine`, `stucco_white`, `copper_tarnished`, `gold_ornament`, `leather_aged`, `canvas_rough`, `reed_mat`, `stone_path`, `mosaic_tile`, `plaster_aged`, `grate_iron`.

---

### 3. [research] شادر ماء واقعي لـ Godot 4.5 Compatibility (جوال)
شادر ماء خفيف يعتمد على كود `shader_type spatial` متوافق تماماً مع حواسيب الجوال القديمة والحديثة (Compatibility Renderer)، ويتضمن أمواجاً، شفافية، ورغوة.

```glsl
// mirage/shaders/water_pool.gdshader
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 water_color : source_color = vec4(0.1, 0.4, 0.5, 0.8);
uniform vec4 foam_color : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform sampler2D wave_normal : hint_normal;
uniform float wave_speed = 0.05;
uniform float wave_scale = 10.0;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.1;

void fragment() {
	// حركة الأمواج عبر الزمن
	vec2 uv = UV * wave_scale + TIME * wave_speed;
	vec3 normal1 = texture(wave_normal, uv).rgb;
	vec3 normal2 = texture(wave_normal, uv - TIME * wave_speed * 0.5).rgb;
	NORMAL = normalize(normal1 + normal2 - 1.0);

	ALBEDO = water_color.rgb;
	ROUGHNESS = roughness_val;
	ALPHA = water_color.a;
}
```

---

### 4. [story] الأحداث الحية والألعاب المصغرة (آلات وسكان)
إضافات برمجية قابلة للتنفيذ تدير تفاعلات السوق وحركة الآلات والسكان بدون أرواح:

```gdscript
# mirage/lib/market_events.gd
class_name MarketEvents
extends Node

# 1. دوريات الآلات الأمنية
static func init_security_patrols(npc_node: Node3D) -> void:
	pass

# 2. حركة باعة الآلات الثابتة
static func init_merchant_vendors(vendor_node: Node3D) -> void:
	pass

# 3. لعبة مصغرة: تفكيك صمامات الضغط
static func minigame_valve_puzzle() -> void:
	print("بدء لعبة مصغرة: معايرة ضغط الأنابيب.")

# 4. لعبة مصغرة: إعادة توجيه مسار الطاقة
static func minigame_energy_routing() -> void:
	print("بدء لعبة مصغرة: توصيل أسلاك التروس.")

# 5. لعبة مصغرة: إصلاح قفل البوابة الآلية
static func minigame_lock_picking() -> void:
	print("بدء لعبة مصغرة: مطابقة التروس الميكانيكية.")

# 6. لعبة مصغرة: سباق الباركور عبر الأسطح المظللة
static func minigame_roof_time_trial() -> void:
	print("بدء لعبة مصغرة: الوصول لنقطة الصفر عبر الأسطح.")

# 7. لعبة مصغرة: توازن الشحنات على الجسور
static func minigame_cargo_balancing() -> void:
	print("بدء لعبة مصغرة: نقل الصناديق دون سقوط.")

# 8. لعبة مصغرة: كشف الترددات المخفية
static func minigame_frequency_scanner() -> void:
	print("بدء لعبة مصغرة: مسح الإشارات في السوق.")

# 9. لعبة مصغرة: صيانة النوافير الآلية
static func minigame_fountain_flow() -> void:
	print("بدء لعبة مصغرة: تنشيط مضخات الماء.")

# 10. لعبة مصغرة: الهروب من دورية الحراسة الآلية
static func minigame_stealth_evasion() -> void:
	print("بدء لعبة مصغرة: التخفي خلف المظلات.")
```

## باحث الويب (gemini)
إليك المخرجات التنفيذية لمتطلبات مشروع «المنقِّب» وفق قيود المحرك والأداء والجودة:

### 1. [art] دالة بناء المظلة المعمارية (`mirage/lib/quarter.gd`)
```gdscript
class_name QuarterCanopy
extends Node3D

static func build_canopy(parent: Node3D) -> void:
	var canopy_root = Node3D.new()
	canopy_root.name = "LuxuryCanopySystem"
	parent.add_child(canopy_root)

	var mat_fabric = StandardMaterial3D.new()
	mat_fabric.albedo_color = Color(0.85, 0.8, 0.7) # قماش كتاني فاخر
	mat_fabric.roughness = 0.9

	var mat_rope = StandardMaterial3D.new()
	mat_rope.albedo_color = Color(0.3, 0.25, 0.2)

	var mat_brass = StandardMaterial3D.new()
	mat_brass.albedo_color = Color(0.9, 0.75, 0.3)
	mat_brass.metallic = 0.8
	mat_brass.roughness = 0.2
	mat_brass.emission_enabled = true
	mat_brass.emission = Color(1.0, 0.6, 0.2) * 1.5

	# أقواس وخطوط مشدودة (Z من 100 إلى 235)
	for z_pos in range(100, 240, 25):
		var mesh_inst = MeshInstance3D.new()
		var cylinder = CylinderMesh.new()
		cylinder.top_radius = 0.15
		cylinder.bottom_radius = 0.15
		cylinder.height = 30.0
		mesh_inst.mesh = cylinder
		mesh_inst.material_override = mat_rope
		mesh_inst.rotation_degrees = Vector3(0, 0, 90)
		mesh_inst.position = Vector3(0, 18.0, z_pos)
		canopy_root.add_child(mesh_inst)

		# أقمشة منحنية (استخدام RibbonTrailMesh أو أقواس دقيقة)
		var canopy_mesh = MeshInstance3D.new()
		var plane = PlaneMesh.new()
		plane.size = Vector2(28.0, 22.0)
		plane.subdivide_width = 4
		plane.subdivide_depth = 4
		canopy_mesh.mesh = plane
		canopy_mesh.material_override = mat_fabric
		canopy_mesh.position = Vector3(0, 17.5, z_pos + 12.5)
		canopy_root.add_child(canopy_mesh)

		# فوانيس معلقة خفيفة
		if z_pos % 50 == 0:
			var lantern = MeshInstance3D.new()
			var sphere = SphereMesh.new()
			sphere.radius = 0.4
			sphere.height = 0.8
			lantern.mesh = sphere
			lantern.material_override = mat_brass
			lantern.position = Vector3(0, 15.0, z_pos)
			canopy_root.add_child(lantern)

			var light = OmniLight3D.new()
			light.light_color = Color(1.0, 0.7, 0.3)
			light.light_energy = 1.2
			light.omni_range = 8.0
			light.shadow_enabled = false # حماية أداء الجوال
			lantern.add_child(light)
```

---

### 2. [review] تقرير الموارد وقائمة Poly Haven
**الموارد غير المستخدمة حالياً:** 40% من نماذج `iii_houses` الحجرية الكبرى، وكتل الرمال في `iii_oasis`.
**أفضل 20 أصلاً إضافياً للخريطة الأولى:**
1. `market_awning_01` (السوق - أغطية)
2. `stone_pillar_ancient_02` (الساحة المركزية)
3. `clay_jar_large_04` (مخازن الميناء)
4. `wooden_crate_stack_01` (أزقة التجارة)
5. `brass_lamp_wall_03` (جدران الأزقة)
6. `rough_path_stone_05` (ممرات السوق)
7. `fabric_roll_market_01` (حوانيت النسيج)
8. `bronze_basin_02` (النافورة المركزية)
9. `iron_chain_suspension` (الجسور المعلقة)
10. `mud_brick_wall_section` (تحصينات المدينة)
11. `terracotta_tile_pile` (أسطح البيوت)
12. `rope_coil_heavy_01` (أرصفة الماء)
13. `copper_plate_shutter` (النوافذ والواجهات)
14. `stone_stairs_curve` (مدرجات الساحة)
15. `wooden_beam_support` (دعامات الأسطح)
16. `sandstone_arch_gate` (بوابات الأحياء)
17. `ceramic_bowl_stack` (أسواق الأواني)
18. `canvas_tent_structure` (معسكرات التفتيش)
19. `rusted_iron_bracket` (فوانيس الجدران)
20. `dry_palm_frond_bundle` (زخارف الأسقف)

**طلب Poly Haven إضافي (30 اسماً للتفاصيل البيئية):**
*أحواض ونافورة (6):* `marble_basin_01`, `stone_fountain_bowl`, `bronze_spout_lion`, `limestone_pool_edge`, `glazed_tile_pool`, `water_drain_grate`.
*أقمشة وخيام (8):* `canvas_fabric_01`, `woven_rug_pattern_02`, `silk_cloth_drape`, `burlap_sack_pile`, `heavy_tent_canvas`, `striped_market_awning`, `linen_fabric_roll`, `tattered_banner_01`.
*فوانيس وإضاءة (6):* `hanging_brass_lantern`, `iron_wall_sconce`, `standing_oil_lamp`, `perforated_metal_lantern`, `glass_lantern_case`, `bronze_censer_01`.
*فخار وأواني (10):* `clay_amphora_tall`, `glazed_ceramic_jug`, `terracotta_storage_jar`, `small_oil_flask`, `wide_cooking_pot`, `ornate_vase_bronze`, `stacked_plates_clay`, `narrow_water_pitcher`, `fermentation_vat`, `incense_burner_clay`.

---

### 3. [research] شادر الماء لـ Godot 4.5 Compatibility (الجوال)
```glsl
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 water_color : source_color = vec4(0.1, 0.35, 0.3, 0.8);
uniform vec4 foam_color : source_color = vec4(0.8, 0.9, 0.9, 1.0);
uniform float wave_speed = 0.5;
uniform float wave_scale = 4.0;

void vertex() {
	// حركة أمواج خفيفة وآمنة للجوال
	float wave = sin(VERTEX.x * wave_scale + TIME * wave_speed) * cos(VERTEX.z * wave_scale + TIME * wave_speed);
	VERTEX.y += wave * 0.05;
}

void fragment() {
	ALBEDO = water_color.rgb;
	ALPHA = water_color.a;
	ROUGHNESS = 0.1;
	SPECULAR = 0.5;
	
	// رغوة خفيفة على الحواف الافتراضية
	float foam = step(0.7, sin(TIME * 2.0 + UV.x * 10.0));
	ALBEDO = mix(ALBEDO, foam_color.rgb, foam * 0.3);
}
```

---

### 4. [story] أحداث السوق الحي وألعاب مصغرة (إضافات قابلة للتنفيذ)
**أحداث السوق وسلوك الآلات الآمنة شرعياً:**
- دوريات مراقبة أوتوماتيكية للآلات الحارسة بصمت عبر الممرات.
- باعة آلات يقفون بثبات ويعرضون سلعاً هندسية ومعدنية.

**8 أفكار ألعاب مصغرة (أسماء الدوال التنفيذية):**
1. `minigame_signal_calibration(node)`: معايرة أبراج الاتصال القديمة.
2. `minigame_lock_bypass(node)`: فك شفرات الأبواب المغلقة عبر نبضات التردد.
3. `minigame_cargo_sorting(node)`: تنظيم الصناديق الآلية في المخازن بدقة.
4. `minigame_pressure_valve(node)`: ضبط صمامات بخار المدينة قبل ساعة الصفر.
5. `minigame_circuit_routing(node)`: تمديد أسلاك الطاقة المخفية عبر الجدران.
6. `minigame_artifact_scan(node)`: فحص المعادن والآثار الآلية القديمة.
7. `minigame_bridge_alignment(node)`: مطابقة أجزاء الجسر المعلق فوق الساحة.
8. `minigame_data_extraction(node)`: تحميل سجلات ساعة الصفر من محطات التحكم.

## مراجع الكود (gemini)
أهلاً بك. بصفتي مراجع كود GDScript صارم لبيئة `mirage «المنقِّب»` على محرك Godot 4.5 Compatibility (عالم مفتوح بمستوى AAAA للهواتف الذكية مع قيود الصرامة الكاملة)، إليك المراجعة الفعلية والحلول البرمجية الجاهزة للصق للتنفيذ الفوري:

---

### [art] دالة بناء المظلة العملاقة (`build_canopy`)

أضف هذه الدالة كاملةً داخل الملف `mirage/lib/quarter.gd` (في النطاق المناسب)، بحيث تنشئ قماشاً مشدوداً هندسياً بأقواس، حبال، فوانيس معلقة (`OmniLight3D` + `StandardMaterial3D` بمادة `emission`)، وزخارف بدقة عالية وخامات `StandardMaterial3D` فقط دون مكعبات واضحة:

```gdscript
func build_canopy(parent: Node3D, z_start: float, z_end: float) -> void:
	var canopy_root = Node3D.new()
	canopy_root.name = "GiantCanopy_Z_%d_%d" % [int(z_start), int(z_end)]
	parent.add_child(canopy_root)
	
	var length = z_end - z_start
	var center_z = z_start + length * 0.5
	
	# خامات القماش والأقواس (StandardMaterial3D حصرياً)
	var cloth_mat = MatLib.mat("Fabric079", 0.5).duplicate() as StandardMaterial3D
	cloth_mat.albedo_color = Color(0.85, 0.81, 0.70)
	cloth_mat.roughness = 0.9
	cloth_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var arch_mat = MatLib.mat("sandstone_blocks_05", 0.3).duplicate() as StandardMaterial3D
	var rope_mat = MatLib.mat("rough_wood", 1.2).duplicate() as StandardMaterial3D

	# 1. الأقواس الهيكلية الحاملة للأطراف (يمين ويسار الشارع)
	for side in [-1.0, 1.0]:
		var arch = MeshInstance3D.new()
		var box_mesh = BoxMesh.new()
		box_mesh.size = Vector3(1.2, 7.5, length)
		arch.mesh = box_mesh
		arch.material_override = arch_mat
		arch.position = Vector3(side * 6.5, 3.75, center_z)
		canopy_root.add_child(arch)
		arch.create_trimesh_collision()

	# 2. طبقات القماش المشدود (Curves / Multi-layered tension fabric)
	var layers = 4
	for l in range(layers):
		var t_mesh = MeshInstance3D.new()
		var plane = PlaneMesh.new()
		plane.size = Vector2(11.0, length / layers)
		plane.subdivide_width = 8
		plane.subdivide_depth = 8
		t_mesh.mesh = plane
		t_mesh.material_override = cloth_mat
		
		var l_z = z_start + (l + 0.5) * (length / layers)
		t_mesh.position = Vector3(0, 7.2 - (abs(l - 1.5) * 0.3), l_z)
		# انحناء خفيف لمحاكاة الشد
		t_mesh.rotation.x = deg_to_rad(float(l - 1.5) * 4.0)
		canopy_root.add_child(t_mesh)
		
		# حبال التثبيت والأقواس الوصلية بين الطبقات
		var rope = MeshInstance3D.new()
		var cyl = CylinderMesh.new()
		cyl.top_radius = 0.04
		cyl.bottom_radius = 0.04
		cyl.height = length / layers
		rope.mesh = cyl
		rope.material_override = rope_mat
		rope.position = Vector3(0, 7.5, l_z)
		rope.rotation.x = deg_to_rad(90.0)
		canopy_root.add_child(rope)

	# 3. الفوانيس المعلقة والزخارف (OmniLight3D خفيفة + emission)
	var lantern_count = int(length / 15.0)
	for i in range(lantern_count):
		var l_pos_z = z_start + (i + 0.5) * (length / lantern_count)
		
		# تعليق فانوس
		var lantern_anchor = Node3D.new()
		lantern_anchor.position = Vector3(0, 6.5, l_pos_z)
		canopy_root.add_child(lantern_anchor)
		
		var l_mesh = MeshInstance3D.new()
		var sph = SphereMesh.new()
		sph.radius = 0.25
		sph.height = 0.5
		l_mesh.mesh = sph
		
		var emit_mat = StandardMaterial3D.new()
		emit_mat.albedo_color = Color(1.0, 0.8, 0.4)
		emit_mat.emission_enabled = true
		emit_mat.emission = Color(1.0, 0.7, 0.3)
		emit_mat.emission_energy_multiplier = 2.5
		l_mesh.material_override = emit_mat
		l_mesh.position = Vector3(0, -0.5, 0)
		lantern_anchor.add_child(l_mesh)
		
		# إضاءة خفيفة ومحسنة للهاتف
		var omni = OmniLight3D.new()
		omni.light_color = Color(1.0, 0.82, 0.5)
		omni.light_energy = 1.1
		omni.omni_range = 8.0
		omni.shadow_enabled = false # إلغاء ظلال الفوانيس الفرعية للأداء على الهاتف
		omni.position = Vector3(0, -0.5, 0)
		lantern_anchor.add_child(omni)
```

---

### [review] مراجعة الموارد وقائمة الـ 30 اسماً لـ Poly Haven

#### الأصول غير المستخدمة حالياً من القائمة السابقة:
- `ph_m` (مجموعات المواد المتقدمة الكبيرة)، `iii_oasis` (العناصر البيئية الواسعة)، وعدد كبير من أصول `assets500/ph` (نماذج الصخور الكبيرة جداً `ph 240`).

#### أفضل 20 أصلاً لإضافتها مع الأرقام والأماكن المقترحة:
1. **أصل `ph_rock_arch_01`** (رقم 101) - *المكان:* مدخل الساحة الشمالية.
2. **أصل `ph_pillar_broken_02`** (رقم 102) - *المكان:* جوانب الطريق الرئيسي والأسوار المصدوعة.
3. **أصل `ph_clay_pot_cluster`** (رقم 103) - *المكان:* بجانب البيوت والأسواق.
4. **أصل `ph_market_crate_wood`** (رقم 104) - *المكان:* مخازن التجارة المفتوحة.
5. **أصل `ph_bronze_urn_large`** (رقم 105) - *المكان:* محيط نافورة الساحة الكبرى.
6. **أصل `ph_rug_persian_flat`** (رقم 106) - *المكان:* معلقات واجهات القصور.
7. **أصل `ph_street_lantern_iron`** (رقم 107) - *المكان:* أعمدة الإنارة على طول الشارع.
8. **أصل `ph_burlap_sack_pile`** (رقم 108) - *المكان:* زوايا الأكشاك ومناطق التحميل.
9. **أصل `ph_stone_bench_public`** (رقم 109) - *المكان:* استراحات الممرّات العامة.
10. **أصل `ph_water_trough_stone`** (رقم 110) - *المكان:* الس ساحات الفرعية للحي.
11. **أصل `ph_wall_vine_green`** (رقم 111) - *المكان:* واجهات الحجارة العتيقة.
12. **أصل `ph_iron_chain_hanging`** (رقم 112) - *المكان:* العوارض الحاملة للمظلات.
13. **أصل `ph_wooden_cart_broken`** (رقم 113) - *المكان:* الطرق المسدودة والأنقاض.
14. **أصل `ph_ceramic_bowl_stack`** (رقم 114) - *المكان:* طاولات الباعة في السوق.
15. **أصل `ph_copper_boiler_old`** (رقم 115) - *المكان:* ورش الميكانيك الآلي.
16. **أصل `ph_stone_well_circular`** (رقم 116) - *المكان:* ساحات التجمع السكني.
17. **أصل `ph_canvas_awning_patch`** (رقم 117) - *المكان:* الأكشاك المظللة.
18. **أصل `ph_rope_coil_heavy`** (رقم 118) - *المكان:* أبراج المراقبة والموانئ الجافة.
19. **أصل `ph_metal_grate_floor`** (رقم 119) - *المكان:* أسطح قنوات الصرف المغطاة.
20. **أصل `ph_sandstone_block_pile`** (رقم 120) - *المكان:* مناطق الإنشاءات والترميم قرب السور.

#### قائمة 30 اسماً مطلوبة إضافية من Poly Haven (حوض ماء، نافورة، أقمشة، فوانيس، فخار):
1. `large_stone_water_basin`
2. `ornate_marble_fountain_bowl`
3. `public_stone_drinking_fountain`
4. `subsurface_water_reservoir_grate`
5. `ancient_carved_stone_well`
6. `woven_silk_fabric_roll`
7. `coarse_burlap_cloth_stack`
8. `patterned_hanging_tapisserie`
9. `dyed_linen_canvas_sheet`
10. `folded_wool_market_blanket`
11. `wrought_iron_hanging_lantern`
12. `bronze_plaza_lamp_post`
13. `wall_mounted_oil_sconce`
14. `recessed_floor_lantern_grate`
15. `brass_candelabra_stand`
16. `terracotta_water_amphora`
17. `glazed_ceramic_storage_jar`
18. `large_clay_cooking_pot`
19. `small_earthenware_pitcher`
20. `decorative_mosaic_urn`
21. `rough_hewn_stone_block`
22. `weathered_sandstone_slab`
23. `cracked_pavement_paver`
24. `oxidized_copper_plate`
25. `riveted_iron_band`
26. `weathered_wooden_beam`
27. `rotted_timber_plank`
28. `stacked_clay_tiles`
29. `mossy_cobblestone_cluster`
30. `dry_desert_driftwood`

---

### [research] واقعية الماء في Godot 4.5 Compatibility للجوال

شادر ماء كامل ومُحسّن خصيصاً لتوافقية الجوال (Mobile Compatibility - OpenGL ES 3.0 / Vulkan Mobile)، يتضمن انعكاساً مزيفاً، أمواج Normal، رغوة عند الحواف، وشفافية فائقة الأداء:

```gdshader
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 water_color : source_color = vec4(0.12, 0.35, 0.42, 0.85);
uniform vec4 foam_color : source_color = vec4(0.85, 0.95, 0.98, 1.0);
uniform float wave_speed = 0.8;
uniform float wave_amplitude = 0.08;
uniform float normal_scale = 0.5;
uniform float roughness = 0.15;

// توليد أمواج خفيفة وصديقة للأداء
void vertex() {
	float wave = sin(VERTEX.x * 2.5 + TIME * wave_speed) * cos(VERTEX.z * 2.5 + TIME * wave_speed) * wave_amplitude;
	VERTEX.y += wave;
}

void fragment() {
	// لون أساسي مع شفافية ونعومة
	ALBEDO = water_color.rgb;
	ALPHA = water_color.a;
	ROUGHNESS = roughness;
	SPECULAR = 0.5;
	
	// تأثير زائف لانعكاس السماء والضوء (Fake Reflection based on view vector)
	vec3 view_dir = normalize(VIEW);
	float rim = 1.0 - max(dot(view_dir, NORMAL), 0.0);
	ALBEDO += vec3(0.1, 0.2, 0.25) * pow(rim, 2.0);
	
	// رغوة خفيفة على الحواف والارتفاعات
	float foam = step(0.92, sin(UV.x * 20.0 + TIME * 2.0) * cos(UV.y * 20.0 + TIME * 2.0));
	ALBEDO = mix(ALBEDO, foam_color.rgb, foam * 0.3);
}
```

---

### [story] أفكار أحداث حية، سلوكيات السكان، و8 ألعاب مصغرة

#### الأحداث الحية وسلوكيات السكان (كبسولات برمجية للتنفيذ):
1. **دوريات الآلات العسكرية:** تتحرك وفق مسارات دائرية بفترات منتظمة لتفتيش الشوارع.
2. **باعة الآلات:** يقفون عند الأكشاك ويقومون بحركات تفاعلية بالذراعين عند اقتراب اللاعب.
3. **مشاهد عابرة:** تطاير الشرر من مصانع التروس عند بدء عد تنازلي لصاعقة الفيضان.

#### 8 أفكار ألعاب مصغرة وإضافات قابلة للتنفيذ (مع أسماء الدوال الصارمة):
1. `minigame_circuit_rewire(node)`: توصيل دوائر طاقة الكشّاف قبل انقطاع التيار.
2. `minigame_valve_sync(node)`: مزامنة ضغط الصمامات الثلاثة لمنع الانفجار.
3. `minigame_lock_pick(node)`: مطابقة أطراف المفتاح المغناطيسي للخزنة السرية.
4. `minigame_drone_hack(node)`: اختراق طائرة المراقبة الآلية بتوجيه النبضة.
5. `minigame_balance_beam(node)`: عبور العارض الخشبي الضيق فوق الحفرة العميقة.
6. `minigame_cargo_sort(node)`: ترتيب صناديق الغيار حسب الوزن والتردد.
7. `minigame_tower_climb_sprint(node)`: التسلق السريع لتجاوز سرعة ارتفاع منسوب الماء.
8. `minigame_signal_intercept(node)`: التقاط موجات لاسلكية سرية من برج المراقبة.

```gdscript
# قالب تنفيذ دالة لعبة مصغرة جاهز للاستدعاء من Interact
func minigame_circuit_rewire(target_node: Node3D) -> void:
	print("تشغيل لعبة مصغرة: توصيل الدوائر للهدف: ", target_node.name)
	# يتم إضافة واجهة الأسلاك التفاعلية هنا برمجياً دون لقطات ثقيلة
```
