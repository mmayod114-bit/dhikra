# موسوعة محرك Redot 4.5 والمصيّر للهواتف المحمولة (مشروع Mirage)

## 1. البنية التحتية البرمجية والأصناف المؤكدة
المحرك هو نسخة Redot Engine 4.5 المعتمدة على بنية شجرة العقد والخوادم السريعة المنفصلة (Servers Architecture):
- **أنوية الصيرورة والمنطق**:
  - `Node3D`, `VisualInstance3D`, `GeometryInstance3D`, `MeshInstance3D`, `MultiMeshInstance3D`.
  - `CharacterBody3D`: المتحكم الأساسي لحركة الآلات، يدعم نمط السحب والتصادم عبر `move_and_slide()` مع خواص مثل `floor_snap_length`, `max_slides`, `up_direction`.
  - `RigidBody3D`: للأجسام الفيزيائية الديناميكية، يدعم `linear_damp`, `angular_damp`, `continuous_cd`, `sleeping`, وطرق الاندفاع `apply_impulse()`, `apply_central_impulse()`.
  - `PhysicsServer3D`: معالجة فيزيائية مباشرة وعزل للأجسام عبر RID لتوفير زمن المعالجة وتفادي تخصيص العقد في الذاكرة.
- **الهيكل العظمي والحركية المعكوسة (Skeletal & IK Architecture)**:
  - `Skeleton3D`: الحاوية المركزية للعظام، تقبل تعديلات ديناميكية من خلال فئة `SkeletonModifier3D`.
  - المضمنات المباشرة دون الحاجة إلى ملحقات خارجية:
    - `SkeletonIK3D`: محلل الحركة العكسية الكلاسيكي.
    - `CCDIK3D`, `FABRIK3D`, `JacobianIK3D`, `TwoBoneIK3D`, `ChainIK3D`, `SplineIK3D`.
    - `LookAtModifier3D`: التوجيه الميكانيكي لرؤوس ومستشعرات الآلات مع حدود زوايا حقيقية (`primary_limit_angle`, `secondary_limit_angle`).
    - `SpringBoneSimulator3D` ومصادماته (`SpringBoneCollisionSphere3D`, `SpringBoneCollisionCapsule3D`, `SpringBoneCollisionPlane3D`): محاكاة كابلات الآلات وهوائياتها حركيًا بفيزياء خفيفة دون كلفة RigidBody كامل.
- **التضاريس والمشاهد الكبيرة**:
  - `HeightMapShape3D`: يدعم التضاريس الخام عبر `map_data` (نوع `PackedFloat32Array`) بأبعاد `map_width` و `map_depth`.
  - `WorldScape3D`: موجود كوحدة مدمجة في محرك Redot (`modules/worldscape_3d`) مع الموارد (`WorldScape3DData`, `WorldScape3DMeshAsset`, `WorldScape3DMaterial`).
  - `Terrain3D`: **غير موجود** في شجرة الأصناف المضمنة.
- **نظام الصوت**:
  - `AudioServer`: معالجة النواقل الصوتية وعزل القنوات.
  - `AudioStreamPlayer3D`: تخميد ومسافة واقعية للمؤثرات الميكانيكية عبر `attenuation_model` و `panning_strength`.
  - مرشحات مدمجة: `AudioEffectHighPassFilter`, `AudioEffectLowPassFilter`, `AudioEffectDistortion`, `AudioEffectReverb`.
  - `SoundSmith`: مدمج في C++ لتغيير طبقة الصوت والتمطيط الزمني لعينات الصوت وقت التشغيل.

---

## 2. محددات المصيّرات (Renderers) وأداء الهواتف المحمولة
المحرك يمتلك ثلاثة مصيِّرات: `Forward+` (مكتبي متقدم)، `Mobile` (يعتمد Vulkan Mobile / RenderingDevice)، و `Compatibility` (يعتمد OpenGL ES 3.0 / ANGLE).

### أ) قيود مصيّر Compatibility (GLES3) على الهواتف:
1. **التعامل مع الرسوميات والتظليل (GI & Shadows)**:
   - **غياب تام** للميزات الحديثة: لا يدعم `SDFGI`، ولا `SSAO`، ولا `SSIL`، ولا `SSR`، ولا `Volumetric Fog` (الضباب الحجمي).
   - `LightmapGI`: لا يمكن خبزه على الجهاز من خلال هذا المصير (يتطلب جهازًا يدعم Vulkan للخبز المسبق عبر `LightmapperRD`).
   - تنعيم الحواف: لا يدعم `MSAA` أو `TAA` أو `Screen-space AA` داخل المشاريع القياسية.
   - قيود `Decal`: **غير مدعوم نهائيًا** في مصيّر التوافق Compatibility. استخدام `Decal` لا يُرسم.
2. **إضاءات المشهد والظلال الموضعية**:
   - أقصى حجم لخريطة الظلال في أغلب هواتف الفئة المتوسطة والدنيا عبر التوافق هو 1024 بكسل.
   - لا يدعم فلاتر الظلال الفيزيائية المتقدمة PCSS (Positional/Directional Soft Shadows).
   - لا يدعم `Light Projectors` (إسقاط الصور من الأضواء).
   - انعكاسات `ReflectionProbe`: محصورة في مسبارين (2) فقط لكل مجسم.
3. **معالجة البيانات والذاكرة**:
   - مصفوفات التكعيب `CubemapArray` غير مدعومة في Compatibility.
   - `MultiMesh`: يتم ضغط مصفوفات التحويل وبيانات الألوان إلى دقة 16 بت بدلاً من 32 بت، مما قد يسبب تشوهًا طفيفًا في الإحداثيات عند النطاقات الشاسعة.
   - كائن `RenderingDevice` غير متاح مطلقًا في هذا النمط، مما يعطل كل شيدرات الحوسبة (Compute Shaders) المخصصة وتطبيقات Compositor الحرة.

### ب) مصيّر Mobile (Vulkan Mobile - RenderingDevice):
- يوفر توازن AAAA الأفضل على الهواتف الحديثة (Snapdragon 778G فما فوق / Dimensity / Apple A-series):
  - يدعم `Decal` لكن بحد أقصى **8 ملصقات** فقط لكل مجسم (Mesh Resource) مشترطًا تقاطع صناديق AABB.
  - يدعم حتى **8 أضواء موضعية (Omni/Spot)** لكل مجسم. تجاوز هذا العدد يؤدي لوميض وتقطع الإضاءة (Flickering).
  - يدعم `ReflectionProbe` حتى 8 مسابر لكل مجسم.
  - Framebuffer يعمل بتركيبة ألوان `RGB10_A2` وليس `RGBA16`، مما يقلص النطاق الديناميكي إلى `2.0` كحد أقصى، وبالتالي فإن خوارزمية تدرج الألوان `TONE_MAPPER_AGX` غير ملائمة وتسبب تشوهات؛ والبديل الحتمي هو `TONE_MAPPER_FILMIC`.
  - لا يحتوي على ممر عمق تمهيدي (No Depth Prepass) على معمارية Mobile لتقليل استهلاك النطاق الترددي للذاكرة (Bandwidth).

---

## 3. قواعد التوافق مع أندرويد وأفضل الممارسات (Android Best Practices)
1. **استهلاك بطاقة الرسوميات وسحب الإطارات**:
   - الابتعاد كليًا عن استخدام الشفافية `TRANSPARENCY_ALPHA` في الأسطح الكبيرة لتقليل إجهاد التعبئة والتعتيم المفرط (Overdraw). استبدالها بـ `ALPHA_SCISSOR` للأقمشة والشبك المعدني إن لزم.
   - الإضاءات الموضعية `OmniLight3D` يجب إيقاف ظلالها بالكامل (`shadow_enabled = false`) واستخدام إضاءة موجهة رئيسية واحدة للشمس ذات ظلال مفعلة (`DirectionalLight3D`).
   - تفعيل خواص `distance_fade_enabled` لجميع الأضواء وتحديد المدى بأقل من 40 مترًا.
2. **إدارة الشبكات والأشكال الهندسية المجمعة**:
   - استخدام `MultiMeshInstance3D` بدلاً من تكديس عقد `MeshInstance3D` المستقلة في الواحات والركام والصخور (استدعاء رندري واحد `1 Draw Call` لمئات الصخور).
   - استدعاء كود `Perf.apply()` لتثبيت أقصى مسافة إظهار (`visibility_range_end`) حسب حجم الجسم الفيزيائي.
3. **الذاكرة وتجميد العمليات (Garbage Collection)**:
   - تفادي حجز المصفوفات والموارد داخل الدوال اللحظية `_process()` و `_physics_process()`.
   - الاعتماد على `PackedFloat32Array` و `PackedVector3Array` عند معالجة التضاريس والرياضيات المكانية بدلاً من `Array` العامة لتجنب تجزئة الذاكرة العشوائية.
===KNOWLEDGE===