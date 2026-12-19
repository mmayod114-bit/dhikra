# توثيق البنية التقنية لمحرك Redot 4.5 ومصيّرات الهواتف المحمولة (مشروع Mirage)

## 1. الهيكلية البرمجية والأصناف الحقيقية المؤكدة
يعتمد محرك Redot 4.5 على فصل طبقة شجرة العقد (`SceneTree`) عن طبقة الخدمات الخادمة عالية الأداء (`Servers Layer`) التي تعمل بمعرفات الموارد الخام (`RID`):

### أ) أصناف الكائنات والحركة والفيزياء:
- `Node3D`: الجذر الأساسي للمصفوفات المكانية `Transform3D` المكونة من `Basis` (مصفوفة دوران وقياس 3×3) وموقع `origin` (`Vector3`).
- `CharacterBody3D`: المتحكم الحركي، يمتلك طرائق حقيقية: `move_and_slide()`، `apply_floor_snap()`، `get_floor_normal()`، `get_wall_normal()`، `get_last_slide_collision()`، وخصائص حاسمة للتحكم: `floor_snap_length`، `floor_max_angle`، `max_slides`، `up_direction`، `safe_margin`.
- `RigidBody3D`: الكيان الفيزيائي الحسابي، يدعم `continuous_cd`، `can_sleep`، `sleeping`، `linear_damp`، `angular_damp`، والطرائق: `apply_central_impulse()`، `apply_impulse()`، `apply_torque_impulse()`.
- `PhysicsServer3D`: المعالج المباشر للفيزياء دون كلفة العقد؛ يمتلك دوال إدارة الأجسام والفضاءات: `body_create()`، `body_set_space()`، `body_set_mode()`، `body_add_shape()`، `body_set_state()`، `body_apply_central_impulse()`، و `free_rid()`.
- `HeightMapShape3D`: يمثل تضاريس مصفوفية عبر `map_width`، `map_depth`، و `map_data` من نوع `PackedFloat32Array`.
- `WorldScape3D`: موديول أصيل مدمج في المحرك (`modules/worldscape_3d`) يحتوي على: `WorldScape3D`، `WorldScape3DData`، `WorldScape3DMaterial`، `WorldScape3DMeshAsset`، `WorldScape3DTextureAsset`، و `WorldScape3DCollision`. (صنف `Terrain3D` غير موجود بالخريطة إطلاقًا).

### ب) أنظمة الهياكل والحركية العكسية (IK & Skeletal Animation):
- `Skeleton3D`: الحاوية المركزية للعظام وتعديل الأوضاع (`get_bone_global_pose`، `set_bone_global_pose_override`).
- مشتقات `SkeletonModifier3D` المؤكدة في محرك 4.5:
  - `SkeletonIK3D`: المحلل الكلاسيكي عبر `target_node` و `root_bone` و `tip_bone`.
  - المضمنات المباشرة: `CCDIK3D`، `FABRIK3D`، `JacobianIK3D`، `TwoBoneIK3D`، `ChainIK3D`، `SplineIK3D`.
  - `LookAtModifier3D`: التوجيه الميكانيكي المستمر برؤوس الروبوتات مع تحديد الزوايا (`primary_limit_angle`، `secondary_limit_angle`).
  - `SpringBoneSimulator3D`: محاكاة نوابض الأسلاك والهوائيات ميكانيكيًا، وتدعمه مصادمات هندسية: `SpringBoneCollisionSphere3D`، `SpringBoneCollisionCapsule3D`، و `SpringBoneCollisionPlane3D`.
  - تعديل وضبط القيود: `AimModifier3D`، `BoneConstraint3D`، `BoneTwistDisperser3D`، `ConvertTransformModifier3D`، `CopyTransformModifier3D`، `RetargetModifier3D`.

### ج) الرسوميات والجزيئات والمواد:
- `GeometryInstance3D`: يمتلك خصائص إدارة الظهور والأداء الحقيقية: `lod_bias`، `visibility_range_begin`، `visibility_range_end`، `visibility_range_begin_margin`، `visibility_range_end_margin`، `visibility_range_fade_mode` (`VISIBILITY_RANGE_FADE_SELF`، `VISIBILITY_RANGE_FADE_DEPENDENCIES`، `VISIBILITY_RANGE_FADE_DISABLED`)، و `cast_shadow`.
- `MultiMeshInstance3D` و `MultiMesh`: تجميع آلاف المجسمات في أمر رسم واحد؛ تدعم مصفوفات `PackedFloat32Array` أو تخصيص التحويل الفردي `set_instance_transform()`.
- المؤثرات: `GPUParticles3D` (مع `draw_pass_1` إلى `draw_pass_4`، و `sub_emitter`) و `CPUParticles3D`.
- الإضاءة والبيئة: `DirectionalLight3D` (مع `directional_shadow_blend_splits`، `directional_shadow_max_distance`)، `OmniLight3D`، `SpotLight3D`، `LightmapGI`، `VoxelGI`، `ReflectionProbe`، و `WorldEnvironment` المسند له `Environment`.
- خط أنابيب الرسوميات المنخفض: `RenderingDevice` (متاح فقط في مصيري RD)، `Compositor`، و `CompositorEffect`.

---

## 2. محددات المصيّرات (Compatibility مقابل Mobile مقابل Forward+)

### أ) مصيّر التوافق (Compatibility - GLES3):
1. **القصور الهيكلي للميزات**:
   - لا يدعم `SDFGI`، `SSAO`، `SSIL`، `SSR`، أو `Volumetric Fog`.
   - خاصية الملصقات `Decal` غير مدعومة نهائيًا (لا يتم تصييرها).
   - غير مدعوم لتنعيم الحواف المتقدم: لا يوجد `MSAA`، ولا `Screen-space AA`، ولا `TAA`.
   - لا يدعم شيدرات الحوسبة `Compute Shaders`؛ كائن `RenderingDevice` غير متاح في هذا المصيّر.
   - مصفوفات التكعيب `CubemapArray` غير مدعومة لقيود واجهة البرمجة الرسومية القديمة.
   - لا يمكن خبز إضاءة `LightmapGI` مباشرة على أجهزة هذا المصير (يتطلب منصة تدعم Vulkan و `LightmapperRD`).
2. **القيود البيانية والحسابية**:
   - مجسمات `MultiMesh`: تُضغط مصفوفات التحويل وبيانات الألوان في ذاكرة 16 بت بدلاً من 32 بت، مما يسبب تشوهًا طفيفًا إذا كانت الإحداثيات شاسعة جدًا.
   - مسابر الانعكاس `ReflectionProbe`: محصورة بحد أقصى مسبارين (2) فقط لكل مجسم.
   - خريطة الظلال الموضعية محددة بسقف 1024 بكسل على معظم الهواتف.
   - دالة تلاشي الإظهار عبر النطاق `visibility_range_fade_mode` تُلغى وتعمل كنمط `DISABLED` بدون التلاشي الترددي الفائق.

### ب) مصيّر الهواتف المتطورة (Mobile - Vulkan RenderingDevice):
1. **مواصفات النطاق اللوني وإجهاد الذاكرة**:
   - يعمل المخزن الإطاري (`Framebuffer`) بصيغة `RGB10_A2` بدلاً من `RGBA16`، مما يقلص النطاق الديناميكي للضوء إلى القيمة `2.0` كحد أقصى؛ ولهذا يمنع استخدام خوارزمية التدرج `TONE_MAPPER_AGX` لكونها تسبب تشوهات لونية وتكسرات داكنة، والبديل المعتمد هو `TONE_MAPPER_FILMIC`.
   - لا يوجد ممر عمق تمهيدي (`No Depth Prepass`) افتراضيًا لتوفير استهلاك نطاق تمرير الذاكرة (`Bandwidth`) على معالجات PowerVR و Mali و Adreno.
2. **سقوف الموارد لكل مجسم (Per-Mesh Resource Limits)**:
   - الملصقات `Decal`: حد أقصى **8 ملصقات** فقط تؤثر على نفس المجسم المتصل. تجاوز هذا الحد يتجاهل رسم البقية.
   - الأضواء الموضعية (`OmniLight3D` و `SpotLight3D`): حد أقصى **8 أضواء** لكل مجسم شبكي فردي. تجاوز هذا السقف يؤدي إلى وميض متقطع واختفاء حاد للإضاءات (`Flickering`).
   - مسابر الانعكاس `ReflectionProbe`: حد أقصى **8 مسابر** لكل مجسم.
   - يشترط تقاطع صندوق الإحاطة المرئي `AABB` مع الأضواء والملصقات؛ وإذا عُدّل المجسم بشيدر إزاحة رؤوس يتجاوز حدوده الأصلية، يجب تمديد `custom_aabb` يدويًا لمنع الاختفاء الفجائي.

---

## 3. قواعد التوافق مع Android والمعايير المعتمدة (Best Practices)
1. **إدارة استدعاءات الرسم وتوليد النماذج**:
   - حظر إنشاء عقد `MeshInstance3D` متفرقة للصخور والنباتات والركام. الاعتماد حصرًا على تجميع الشدات الهندسية عبر `MultiMeshInstance3D` محلي لكل قطاع (تقسيم 64×64 مترًا لتسهيل الاستبعاد المكاني Frustum Culling).
   - توحيد الخامات (Texture Atlasing) واستخدام خرائط `ORM` (المشتملة على التعتيم المحيطي والخشونة والمعدنية في قنوات R, G, B لمصدر واحد) وتفعيل `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC`.
2. **توزيع الأحمال ومناهضة تجميد الإطارات (Garbage Collection & Workers)**:
   - تفادي حجز المصفوفات اللحظية `Array` في الدوال التكرارية `_process()` و `_physics_process()`. استخدام الهياكل المعبأة الثابتة `PackedFloat32Array` و `PackedVector3Array`.
   - استخدام موديول خيوط المعالجة `WorkerThreadPool` لتقسيم عمليات توليد العالم، وحسابات تصادم التضاريس، ومسارات الذكاء الاصطناعي لضمان بقاء خيط العرض الرئيسي عند زمن أقل من 16.6 مللي ثانية (60 إطارًا/ثانية).
3. **حصر الإضاءة والظلال**:
   - إضاءة موجهة رئيسية واحدة للشمس `DirectionalLight3D` مع تفعيل الظلال وحصر مسافتها القصوى بـ 90-140 مترًا.
   - إيقاف ظلال جميع مصابيح الفوانيس `OmniLight3D` بالكامل (`shadow_enabled = false`) وتفعيل التلاشي التدريجي للمسافة `distance_fade_enabled = true`.
===KNOWLEDGE===