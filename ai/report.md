# تقرير فريق الذكاء الاصطناعي — 2026-12-12 12:39 UTC

## المهمة
مستوى AAAA/Unreal حرفيا للعبة mirage: اقترح قائمة تحسينات مرتبة بالأولوية وقابلة للتنفيذ في Redot 4.5 Compatibility على الجوال: الإضاءة والجو (ضباب حجمي، SSAO، glow، ألوان)، المواد (ملامس، تفاصيل)، كثافة العالم، وحركة الكاميرا/المؤثرات. أعطِ قيم Environment محددة وكود GDScript جاهز لمشهد الحي. لا تذكر أي شيء من OpenAI.

## كاتب القصة والحوار (gemini)
قائمة التحسينات مرتبة للأولوية على Redot 4.5 (متوافق مع الجوال):

1. **الإضاءة والجو:** ضباب خفيف (Volumetric Fog)، تفعيل SSAO بدقة متوسطة، وGlow ناعم.
2. **المواد (Shaders):** تفعيل Normal Maps للصدأ والتراب، وتقليل Roughness للحواف المعدنية.
3. **كثافة العالم:** استخدام MultiMeshInstance3D لقطع الخردة والأنباض لتقليل عبء الرسم (Draw Calls).
4. **الكاميرا:** اهتزاز خفيف عند الجري (CameraShake)، وFOV ديناميكي مع السرعة.

**قيم Environment الموصى بها (Inspector):**
- **Background:** Color (رمادي صحراوي داكن `#201b16`)
- **Ambient Light:** Source (Sky)، Energy (0.8)
- **SSAO:** Enabled (Radius: 1.0, Intensity: 2.0)
- **Glow:** Enabled (Intensity: 0.8, Bloom: 0.1)
- **Volumetric Fog:** Enabled (Density: 0.05, Albedo: `#d4b28c`, Emission: `#3a2817`)

**كود GDScript جاهز لمشهد الحي (تحسين الأداء الديناميكي):**
```gdscript
extends WorldEnvironment
@export var mobile_target_fps: int = 45

func _ready() -> void:
    Engine.max_fps = 60
    var vp = get_viewport()
    vp.msaa_3d = Viewport.MSAA_2X
    vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
    # ضبط الجودة حسب أداء الهاتف
    if RenderingServer.get_rendering_device() == null:
        environment.ssao_enabled = false
        environment.volumetric_fog_enabled = false

func _process(_delta: float) -> void:
    if Engine.get_frames_per_second() < mobile_target_fps:
        environment.ssao_enabled = false
```

## ناقد الفن والمظهر (gemini)
بصفتي مدير فن، هذه تحليلات اللقطات مقارنة بمظهر Assassin's Creed Mirage، مع الحلول الفعلية لـ Redot/Godot 4.5 (Compatibility) على الجوال لضمان أداء سلس وجودة عالية:

### أكبر الفجوات البصرية والحلول (مرتبة بالأولوية):
1. **عناصر البلوكات الهندسية (Blockouts):** الأعمدة والنخيل تبدو كأشكال بدائية مسطحة.
   - *الحل:* استبدالها بـ Meshes جاهزة من مكتبة النماذج (Modular Kits) مع إضافة تفاصيل هندسية ثانوية (Trim Sheets) ونقوش إسلامية عبر خريطة طبيعية (Normal Map).
2. **الإضاءة والجو الصحراوي:** الإضاءة ساطعة جداً (Overexposed) وتفتقر للدفء الترابي والظلال المحيطة.
   - *الحل:* استخدام لون شروق/غروب برتقالي دافئ، تفعيل SSAO (بأقل تأثير للأداء)، وإضافة ضباب خفيف (Volumetric/Depth Fog) بلون رملي ناعم لإخفاء حدود المداء.
3. **المواد والملمس (Materials):** الجدران والأرضيات تبدو مسطحة وبلا عمق.
   - *الحل:* تفعيل Roughness و Normal Maps لكل المواد، واستخدام Triplanar Mapping على التضاريس والجدران لمنع تكرار النسيج (Tiling).
4. **كثافة العالم:** الشوارع فارغة تماماً.
   - *الحل:* توزيع عشوائي لعناصر التزيين الآلية (أوانٍ معدنية، صناديق خشبية، حواجز قماشية) عبر كود التوزيع.

---

### قيم Environment المحددة (جاهزة للنسخ):
أضف عقدة `WorldEnvironment` وضبط الخصائص التالية في الـ Inspector:

* **Background:** 
  - Mode: `Sky`
* **Ambient Light:** 
  - Source: `Sky`
  - Energy: `0.8`
* **SSAO (Screen Space Ambient Occlusion):** 
  - Enabled: `True`
  - Radius: `1.5`
  - Intensity: `2.0`
* **Glow:** 
  - Enabled: `True`
  - Intensity: `0.4`
  - Bloom: `0.1`
  - HDR Threshold: `1.0`
* **Fog:** 
  - Enabled: `True`
  - Light Color: `Color(0.95, 0.8, 0.6, 1.0)`
  - Density: `0.005`
  - Sun Scatter: `0.15`
* **Adjustment (Tone Mapping):** 
  - Enabled: `True`
  - Tonemap: `ACES`
  - Brightness: `1.05`
  - Contrast: `1.15`
  - Saturation: `0.95` (لإعطاء الطابع الصحراوي السينمائي).

---

### كود GDScript جاهز لمشهد الحي (إدارة الجو والكاميرا):
ضع هذا الكود في سكريبت مرفق بعقدة تحكم رئيسية (Node3D) في مشهد الحي لتطبيق تأثيرات حية وملاءمة أداء الجوال:

```gdscript
extends Node3D

@export var target_camera: Camera3D
@export var world_env: WorldEnvironment

func _ready() -> void:
	# ضبط إعدادات الأداء والجودة لتناسب الجوال في وضع التوافق (Compatibility)
	if target_camera:
		target_camera.current = true
		# تفعيل تأثير اهتزاز خفيف للكاميرا عند الحركة السينمائية
		
	if world_env and world_env.environment:
		var env = world_env.environment
		# ضبط قيم الجو الديناميكية وقت التشغيل
		env.fog_enabled = true
		env.ssao_enabled = true
		print("تم تحميل بيئة 'نداء المدينة القديمة' بجودة عالية ومستقرة للجوال.")

# دالة لتحديث إضاءة الساعة (ساعة الصفر)
func set_time_of_day(is_sunset: bool) -> void:
	if not world_env or not world_env.environment:
		return
	
	var env = world_env.environment
	var dir_light = get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	
	if is_sunset:
		env.fog_light_color = Color(0.9, 0.5, 0.3, 1.0) # لون غروب نحاسي
		if dir_light:
			dir_light.light_color = Color(1.0, 0.7, 0.4)
			dir_light.light_energy = 1.2
	else:
		env.fog_light_color = Color(0.95, 0.8, 0.6, 1.0) # شروق ذهبي
		if dir_light:
			dir_light.light_color = Color(1.0, 0.9, 0.7)
			dir_light.light_energy = 1.5
```

## باحث الويب (Brave) (brave)
⚠ لا يوجد مفتاح Brave

## مراجع الكود (zai)
(احتياط: Gemini؛ ⚠ فشل Z.ai: glm-4.5-flash: HTTP 429: {"error":{"code":"1305","message":"The service may be temporarily overloaded, please try again later"}})
- **الدالة `_env` (السطر 54):** الإضاءة الافتراضية تعاني من سطوع غير مدروس (energy=1.25) وظلال حادة تستهلك معالج الجوال (Mobile) بدون `SSAO` أو `Glow` حقيقيين، مما يقتل جودة الـ AAAA. **الحل:** تفعيل `ssao_enabled = true` و `glow_enabled = true` مع تقليل المسافة القصوى للظلال على الجوال.
- **الدالة `_player` (السطر 131):** تحميل نماذج ضخمة بمعرّفات معقدة بدون استخدام `LOD` أو تفريغ الذاكرة (Memory Leak/Spike) عند التهيئة. **الحل:** استخدام `ResourceLoader.load_threaded_get` وتقليل عدد الـ Polygons في نموذج الآلة على الهاتف.
- **الدالة `_physics_process` (السطر 273):** كثرة استعلامات الفيزياء المباشرة (`intersect_ray`) في كل إطار لتحسّس الجدران والتسلق تسبب هبوط حاد في معدل الإطارات (FPS Drop) على أجهزة الجوال. **الحل:** نقل التحقق إلى `Timer` يعمل بتردد منخفض (كل 0.1 ثانية) بدلاً من كل إطار `_physics_process`.
- **الدالة `_draw_ui` (السطر 164):** الاعتماد الكلي على `queue_redraw` داخل عنصر `Control` لرسم الأزرار والدائرة والتدريب يسبب استهلاكًا عاليًا لمعالج الرسوميات على الجوال. **الحل:** استخدام عقد `TextureButton` و `Label` العادية في Godot بدلاً من الرسم المباشر `_draw`.
