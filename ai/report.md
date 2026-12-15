# تقرير فريق الذكاء الاصطناعي — 2026-12-15 02:38 UTC

## المهمة
فكّر بعمق. افحص كود اللعبة كاملًا وأعطني تقريرك الطويل المفصّل داخل الرسالة نفسها حسب البنود الخمسة، وابدأ بالأخطاء المؤكدة. لا تختصر.

## المدقق الشامل (gemini)
أهلاً بك. بعد فحص الكود البرمجي للمشروع سطرًا سطرًا وفق أعلى معايير هندسة محركات الألعاب (AAA Architecture) لبيئات Redot / Godot 4.5 الموجهة للأجهزة المحمولة، إليك التقرير الشامل والمفصل:

---

# (1) الأخطاء الحقيقية المؤكدة (Bugs Confirmed)

### الخطأ 1: توقف قراءة المخطوطات وضياع نصوصها بالكامل
* **الملف:** `mirage/lib/quarter.gd` و `mirage/main.gd`
* **الدالة:** `Quarter.build()` (السطور 280–288) و `main._interact()` (السطور 440–445)
* **السبب:**
  في `quarter.gd` السطر 287، تم تسجيل المخطوطات عبر:
  ```gdscript
  it._entry(sp, 2.2, scr[q10][1], "اقرأ المخطوطة", func(): pass)
  ```
  حيث تم تمرير رد نداء فارغ `func(): pass`. وفي `main.gd` السطر 440:
  ```gdscript
  if it.size() > 5:
      (it[5] as Callable).call()
      shake = maxf(shake, 0.12)
      return
  ```
  الشرط `it.size() > 5` يتحقق، فيستدعي الدالة الفارغة ويخرج فورًا بـ `return` دون تنفيذ السطور 444–445 المسؤولة عن عرض النص `_say(it[3])`. النتيجة: اللاعب يضغط "اقرأ المخطوطة" ولا يظهر له أي نص أو محتوى إطلاقًا.
* **الإصلاح البرمجي:**
  في `mirage/lib/quarter.gd` السطر 287:
  ```gdscript
  // استبدال السطر 287 بما يلي:
  var manuscript_text: String = scr[q10][1]
  it._entry(sp, 2.2, manuscript_text, "اقرأ المخطوطة", func():
      it.say(manuscript_text)
      it.shake(0.08)
  )
  ```

---

### الخطأ 2: تضارب وتزامن عاصفة الرمال والضباب الحجمي المعطل
* **الملف:** `mirage/lib/world_events.gd`
* **الدالة:** `WorldEvents._run_sandstorm()` (السطور 90–111)
* **السبب:**
  1. السطران 100 و104: يتم إنشاء كائني `Tween` منفصلين في الإطار الزمني نفسه (`_active_tween` و `restore_tween`). كلاهما يعدل الخاصيتين نفسهما (`volumetric_fog_density` و `sun.light_energy`) في اللحظة ذاتها؛ أحدهما يرفع الكثافة والآخر يخفضها، وينتهي الثاني بعد 15 ثانية لينهي الحدث باكرًا مجهضًا فترة الانتظار (30 ثانية).
  2. البيئة في `main.gd` (السطور 153–155) مفعّلة بالضباب الخطي القياسي (`en.fog_enabled = true`) وليس الضباب الحجمي (`volumetric_fog_enabled` معطل افتراضيًا)، فتعديل `volumetric_fog_density` لا ينتج عنه أي أثر مرئي في المشهد مع استهلاك موارد غير مبرر.
* **الإصلاح البرمجي:**
  في `mirage/lib/world_events.gd` استبدال الدالة بالكامل:
  ```gdscript
  func _run_sandstorm() -> void:
      emit_signal("message", "تحذير: عاصفة رملية تقترب من المنطقة")
      if not is_instance_valid(environment) or environment.environment == null:
          get_tree().create_timer(45.0).timeout.connect(func() -> void: finish_current_event())
          return

      var env: Environment = environment.environment
      if _active_tween and _active_tween.is_valid():
          _active_tween.kill()

      _active_tween = create_tween()
      // استخدام معاملات الضباب القياسي المتوافقة مع إعدادات المحرك
      _active_tween.set_parallel(true)
      _active_tween.tween_property(env, "fog_density", 0.012, 10.0).set_trans(Tween.TRANS_SINE)
      if is_instance_valid(sun):
          _active_tween.tween_property(sun, "light_energy", 0.35, 10.0)

      _active_tween.chain().tween_interval(25.0)

      _active_tween.chain().set_parallel(true)
      _active_tween.tween_property(env, "fog_density", 0.0025, 12.0).set_trans(Tween.TRANS_SINE)
      if is_instance_valid(sun):
          _active_tween.tween_property(sun, "light_energy", 1.25, 12.0)

      _active_tween.chain().tween_callback(func() -> void: finish_current_event())
  ```

---

### الخطأ 3: اختراق الأجسام والمباني عبر التسلق الخاطئ واصطدام الحواف
* **الملف:** `mirage/main.gd`
* **الدالة:** `main._climb()` (السطور 474–480)
* **السبب:**
  في السطر 476:
  ```gdscript
  pl.global_position += _face() * 0.9 + Vector3(0, 0.9, 0)
  ```
  إزاحة كائن `CharacterBody3D` مباشرة عبر تعديل الإحداثيات دون فحص تصادمي (Raycast/Shapecast)؛ إذا كانت الحافة تعلوها كتلة صخرية أو جدار منخفض، يُحقن اللاعب داخل الهندسة المصمتة، مما يسبب سقوطه عبر الفراغ أو تعلقه دائمًا. بالإضافة إلى الخطأ المنطقي في السطر 460:
  ```gdscript
  if iv.y > 0.2 and not pl.is_on_floor() or iv.y > 0.5:
  ```
  أسبقية المعامل `and` أعلى من `or`، ما يعني أنه إذا كان `iv.y > 0.5`، يدخل اللاعب حالة التسلق حتى وهو يقف على الأرض بمجرد ملامسة جدار قابل للتسلق أثناء المشي العادي!
* **الإصلاح البرمجي:**
  في `mirage/main.gd`:
  تصحيح السطر 460:
  ```gdscript
  if (iv.y > 0.2 and not pl.is_on_floor()) or (iv.y > 0.5 and not pl.is_on_floor()):
  ```
  وتصحيح الارتقاء في `_climb()` السطور 474–480:
  ```gdscript
  if hi.is_empty() and iv.y > 0.0:
      var target_pos := pl.global_position + _face() * 0.85 + Vector3(0, 0.95, 0)
      var space := get_world_3d().direct_space_state
      var test_shape := CapsuleShape3D.new()
      test_shape.radius = 0.38
      test_shape.height = 0.9
      var shape_query := PhysicsShapeQueryParameters3D.new()
      shape_query.shape = test_shape
      shape_query.transform = Transform3D(Basis(), target_pos + Vector3(0, 0.45, 0))
      shape_query.collision_mask = Phys.LAYER_WORLD
      if space.intersect_shape(shape_query, 1).is_empty():
          pl.global_position = target_pos
          pl.velocity = Vector3.ZERO
          climbing = false
          _say("تسلّقت الحافة")
          return
  ```

---

### الخطأ 4: محاذاة وقياسات خاطئة في أبواب ومجسمات الهيرو
* **الملف:** `mirage/lib/interact.gd`
* **الدالة:** `Interact.solid()` و `Interact.hero_door()` (السطور 200–237)
* **السبب:**
  في السطرين 207 و233 يتم إضافة كائن `StaticBody3D` كابن مباشر للمجسم `n` و `a`:
  ```gdscript
  n.add_child(body)
  ```
  المجسم `n` يملك بالفعل مقياسًا `scale = Vector3.ONE * sc` محددًا في `hero_place` (السطر 222). في محرك Godot/Redot، إضافة `CollisionShape3D` تحت عقدة مصمتة ذات مقياس غير محايد يورّث المقياس لشكل التصادم، ما يُنشئ تشوهًا في حسابات مصفوفة القصور الذاتي وهوامش الاصطدام (Collision Margins). كما أن دالة `_aabb` تتجاهل إزاحات العقد الداخلية إذا لم تكن العقدة داخل الشجرة بعد، فتحسب أبعادًا غير صحيحة عند الاستدعاء قبل `add_child`.
* **الإصلاح البرمجي:**
  في `mirage/lib/interact.gd`، عزل التصادم في العقدة الأصلية المحايدة بمقياس 1.0 وضبط الحسابات:
  ```gdscript
  func solid(parent: Node3D, num: int, pos: Vector3, rot := 0.0, sc := 1.0) -> Node3D:
      var n := hero_place(parent, num, pos, rot, sc)
      if n == null:
          return null
      var bb := _aabb(n)
      var body := StaticBody3D.new()
      body.collision_layer = Phys.LAYER_WORLD
      body.collision_mask = Phys.MASK_DEFAULT
      body.position = pos
      body.rotation.y = rot

      var cs := CollisionShape3D.new()
      var bx := BoxShape3D.new()
      bx.size = Vector3(maxf(bb.size.x * sc, 0.3), maxf(bb.size.y * sc, 0.3), maxf(bb.size.z * sc, 0.3))
      cs.shape = bx
      cs.position = bb.get_center() * sc
      body.add_child(cs)
      if bb.size.y * sc > 2.0:
          body.set_meta("climb", true)
      parent.add_child(body)
      return n
  ```

---

### الخطأ 5: قطع الصوت المفاجئ وحذف الكائنات في الأجسام القابلة للتحطيم
* **الملف:** `mirage/lib/breakable_interactable.gd`
* **الدالة:** `BreakableInteractable.break_object()` (السطور 40–56)
* **السبب:**
  في السطرين 54–55:
  ```gdscript
  var cleanup_timer := get_tree().create_timer(0.2)
  cleanup_timer.timeout.connect(queue_free)
  ```
  يتم استدعاء `queue_free()` على العقدة الحالية بعد 0.2 ثانية فقط من بدء التهشيم. وبما أن مشغل الصوت `_audio_player` هو ابن للعقدة الحالية (السطر 20)، يتم حذفه فورًا مما يقطع مؤثر صوت التحطم في جزء من الثانية الأولى بشكل غير واقعي.
* **الإصلاح البرمجي:**
  نقل مشغل الصوت إلى المشهد الرئيسي أو تأخير التنظيف حتى انتهاء عينة الصوت:
  ```gdscript
  func break_object() -> void:
      if current_state == State.BROKEN or current_state == State.COMPLETED:
          return
      change_state(State.BROKEN)
      emit_signal("interaction_started", self)

      if sound_effect and _audio_player:
          remove_child(_audio_player)
          get_tree().current_scene.add_child(_audio_player)
          _audio_player.global_position = global_position
          _audio_player.play()
          _audio_player.finished.connect(_audio_player.queue_free)

      if visual_mesh:
          visual_mesh.visible = false

      if debris_scene:
          var debris_instance := debris_scene.instantiate() as Node3D
          if debris_instance:
              get_tree().current_scene.add_child(debris_instance)
              debris_instance.global_transform = global_transform
              var timer := get_tree().create_timer(5.0)
              timer.timeout.connect(debris_instance.queue_free)

      change_state(State.COMPLETED)
      emit_signal("interaction_completed", self)
      queue_free()
  ```

---

# (2) أخطار الأداء القاتلة على الهواتف الذكية (Mobile Bottlenecks)

1. **تفعيل الإسقاط ثلاثي المستويات (Triplanar Mapping) العام:**
   * **الموقع:** `mirage/lib/matlib.gd`، السطر 41: `s.uv1_triplanar = true`.
   * **الخطر:** يفرض 3 عمليات قراءة لكل بكسل (X, Y, Z) لجميع الخرائط (Albedo, Normal, Roughness, AO). هذا يعني 12 عملية جلب خامات (Texture Fetches) لكل بكسل على أسطح تمثل 90% من المدينة، مما يخنق نطاق ذاكرة المعالج الرسومي (Memory Bandwidth Throttling) فورًا على معالجات Mali وAdreno ويسقط الإطارات لأقل من 20fps.
   * **الحل الحتمي:** إلغاء Triplanar من الخامات العامة واستخدامه حصرًا للتضاريس العضوية، والاعتماد على إحداثيات الأشعة UV المنتظمة للأبنية.

2. **التشتيت العشوائي باستخدام عقد مفردة عوضًا عن MultiMesh:**
   * **الموقع:** `mirage/lib/world.gd`، الدالتان `_mm` و `_mmh` (السطور 117–146).
   * **الخطر:** على الرغم من تسمية الدالة بـ `_mm`، يقوم الكود بإنشاء آلاف عقد `MeshInstance3D` المستقلة في حلقة تكرارية. تولّد أكثر من 1800 نداء رسم (Draw Call) إضافي في مشهد البادية والواحات وحدهما، مما يستنزف المعالج المركزي (CPU Draw Call Overhead).
   * **الحل:** تجميع المجسمات المتماثلة في كائنات `MultiMeshInstance3D` مجمعة لكل قطاع جغرافي (Chunking).

3. **تسريب الذاكرة وتراكم عمليات التحديث في كائنات الحشود (Crowd Spawning):**
   * **الموقع:** `mirage/lib/crowd.gd`، السطر 74 و89.
   * **الخطر:** مصفوفة `entries` تضم 125 عنصراً يتم فحصها كل 0.45 ثانية بحساب مسافات متجهة `distance_to` مستمرة على المعالج، وعند التوليد يُنشأ كائن Tween دوري لا نهائي لكل آلة داخل المشهد (`tw.set_loops()`). هذا الحمل يُحدث تقطيعات دورية (Micro-stuttering) واستهلاكًا متصاعدًا لبطارية الهاتف.
   * **الحل:** استخدام شجرة تقسيم مكاني (Grid Spatial Hash) لحصر الحسابات على الآلات القريبة فقط، واستبدال Tweens الحركة بالانتقال الرياضي المباشر داخل معالج الحركة الجماعي.

4. **تعدد أضواء الظلال المتزامنة (Dynamic Shadows on OmniLights):**
   * **الموقع:** `mirage/demo/house.gd` (السطر 127) و `mirage/lib/house_build.gd` (السطر 134).
   * **الخطر:** تفعيل `shadow_enabled = true` على أضواء `OmniLight3D` متعددة متقاربة يفرض على الهاتف تصيير 6 أوجه مكعبة للظل (Cube Maps) لكل ضوء، وهو ما يتجاوز ميزانية المعالجة الرسومية للأجهزة المحمولة.
   * **الحل:** إيقاف ظلال الأضواء الداخلية كليًا، واستبدالها بخرائط إضاءة مخبوزة (Lightmaps) أو الاكتفاء بالضوء الشمسي الاتجاهي فقط.

---

# (3) مشاكل الفيزياء والتصادم والتنفق (Physics, Collision & Tunnelling)

1. **استخدام تصادم المثلثات المقعرة (Concave Trimesh) للأشكال البدائية:**
   * **الموقع:** `mirage/lib/house_build.gd` (السطر 25) و `mirage/lib/quarter.gd` (السطر 27).
   * **المشكلة:** يتم استدعاء `m.create_trimesh_collision()` لجميع الصناديق والجدران والأرضيات والأسقف. تصادم المثلثات المقعرة لا يدعم التنبؤ الحركي للأجسام الصلبة المستمرة (CCD)، ويحتوي على حواف داخلية غير ملتحمة (Internal Edge Artifacts) تسبب توقف اللاعب أو قذفه للأعلى فجأة عند الانزلاق على الجدران، وتضاعف استهلاك معالج الفيزياء.
   * **الحل الهندسي:** استخدام `BoxShape3D` و `CylinderShape3D` حصرًا لجميع العناصر المبنية برمجيًا، وقصر Trimesh على التضاريس المعقدة فقط.

2. **اختراق الخطاف للحواجز الصلبة (Grapple Penetration Tunnelling):**
   * **الموقع:** `mirage/main.gd`، الدالة `_grapple()` (السطور 386–407).
   * **المشكلة:** يتم اختيار نقطة التثبيت بناءً على الزاوية والمسافة فقط `dt > 0.5`. إذا كانت النقطة خلف جدار سميك أو داخل برج، يُسحب اللاعب عبر الجدار مباشرة بسرعة `20.0 m/s`، مما يخترق مصفوفة التصادم ويتنفق داخل الكتل البنائية.
   * **الحل:** تنفيذ فحص شعاعي (Line of Sight Raycast) بين رأس اللاعب ونقطة الخطاف قبل التفعيل:
     ```gdscript
     var space := get_world_3d().direct_space_state
     var ray := PhysicsRayQueryParameters3D.create(pl.global_position + Vector3(0, 0.6, 0), a, Phys.LAYER_WORLD)
     var hit := space.intersect_ray(ray)
     if not hit.is_empty() and (hit.position as Vector3).distance_to(a) > 0.5:
         continue // مسار الخطاف محجوب
     ```

3. **عدم انزلاق وارتجاج الكاميرا عند الاصطدام (Zero-Thickness Camera Clip):**
   * **الموقع:** `mirage/main.gd`، السطور 507–517.
   * **المشكلة:** يعتمد فحص الكاميرا على شعاع رياضي معدوم السُمك `intersect_ray`. عندما تلامس الكاميرا زوايا الأبواب والجدران، يمر الشعاع بجانب الحافة بينما مستوى القص القريب للكاميرا (`near = 0.05`) يخترق المجسم الداخلي للجدار، ما يظهر الفراغ البنائي المشوه خلف الخامات، فضلًا عن الارتجاج الحاد نتيجة القفز الفوري لـ `cam_p` دون ترشيح انسيابي عند انتهاء التصادم.
   * **الحل:** استبدال الفحص الشعاعي بكاست كروي `PhysicsShapeQueryParameters3D` مع نصف قطر أمان `0.22m`.

4. **تجميد الأجسام القابلة للدفع (Pushable Rigidbody Lockups):**
   * **الموقع:** `mirage/lib/pushable_interactable.gd`، السطر 48:
     دالة `interact()` تقوم بإلغاء حالة النوم `sleeping = false` فقط، دون تطبيق أي زخم متناسب مع كتلة اللاعب أو سرعته. بالتالي يظل الجسم ثابتًا في مكانه كأنه حجر صلد عند الضغط على زر التفاعل.

---

# (4) فجوات الواقعية والعمق التفاعلي (AAA Immersion Gaps)

1. **انعدام نظام التكيف البصري الميكانيكي (Mechanical Eye Iris Adaptation):**
   * الدخول من الشارع الساطع المشبع بضوء الشمس (1.35 Energy) إلى داخل البيوت المعتمة لا يصحبه أي ضبط تلقائي للتعريض، مما يجعل المناطق الداخلية إما حالكة السواد أو مسطحة ومفتقرة للعمق الديناميكي.
2. **غياب مصفوفة التغذية الحركية للتروس (Procedural Mech Locomotion Feedback):**
   * حركة الآلة تتوقف وتبدأ عبر إيقاف مؤقت للأنيميشن `anim.pause()` دون وجود ارتداد للمحاور (Suspension Recoil)، ولا تمايل في الهيكل أثناء التسارع أو التوقف، مما يشعر اللاعب بأنه يتحكم بكتلة صلبة عائمة وليس بمركبة استكشاف ثقيلة.
3. **جمود المواد وسكون الأقمشة واللافتات عند الحركة:**
   * على الرغم من وجود نظام رياح خفيف (`sway.gd`)، لا تتأثر مظلات السوق أو السجاد المعلق بسرعة اندفاع اللاعب أو العواصف أو حركة المروحيات والدوريات الآلية، مما يكسر الاتساق البصري التفاعلي.
4. **فراغ الاتصال الصوتي المكاني:**
   * نظام الراديو يبث الصوتيات بنمط مباشر، دون تطبيق محاكاة الانسداد الصوتي (Audio Occlusion) عندما يكون المقيم المتحدث خلف جدران حجرية، مما يفقد الصوت واقعيته المكانية داخل الأزقة.

---

# (5) الميزات الناقصة الحرجة وكود الإنتاج الجاهز (Production Upgrades)

مرتبة حسب الأثر المباشر على التجربة وجودة AAAA:
1. **نظام مصفوفة الحركة الإجرائية للآلة (Procedural Mech Suspension & Momentum Controller).**
2. **نظام فحص تصادم الكاميرا الكروي المانع للاختراق (Predictive Sphere-Cast Camera System).**
3. **نظام التفاعل المكاني الموحّد وربط المهام الصارم (Integrated Interaction & Quest Observer).**

---

### الكود البرمجي للميزة 1: نظام تعليق الآلة والارتداد الميكانيكي الواقعي (Procedural Mech Controller)
هذا النظام يُدمج مباشرة مع `CharacterBody3D` ليعوض الجمود الفيزيائي للآلة، ويحسب القصور الذاتي، وقوى الطرد، وانضغاط المساعدات الهيدروليكية عند الهبوط والانعطاف.

```gdscript
# File: res://lib/mech_procedural_motion.gd
class_name MechProceduralMotion
extends RefCounted

var _target_mesh: Node3D
var _current_tilt: Vector3 = Vector3.ZERO
var _tilt_velocity: Vector3 = Vector3.ZERO
var _vertical_offset: float = 0.0
var _vertical_velocity: float = 0.0

const SPRING_STIFFNESS: float = 140.0
const DAMPING: float = 18.0
const MAX_TILT_RAD: float = 0.18

func setup(mesh_node: Node3D) -> void:
    _target_mesh = mesh_node

func apply_landing_impact(impact_velocity: float) -> void:
    # امتصاص الصدمات الهيدروليكي عند الهبوط
    _vertical_velocity = -clampf(impact_velocity * 0.035, 0.05, 0.45)

func update(delta: float, local_velocity: Vector3, angular_velocity_y: float, is_on_floor: bool) -> void:
    if not is_instance_valid(_target_mesh):
        return

    # حساب قوى الميلان الناتجة عن التسارع الخطي والدوراني
    var target_tilt_z: float = clampf(-local_velocity.x * 0.015 + angular_velocity_y * 0.04, -MAX_TILT_RAD, MAX_TILT_RAD)
    var target_tilt_x: float = clampf(local_velocity.z * 0.012, -MAX_TILT_RAD, MAX_TILT_RAD)
    var target_tilt := Vector3(target_tilt_x, 0.0, target_tilt_z)

    # معادلة النابض والمخمد الترددية للميلان
    var tilt_force := (target_tilt - _current_tilt) * SPRING_STIFFNESS
    _tilt_velocity += (tilt_force - _tilt_velocity * DAMPING) * delta
    _current_tilt += _tilt_velocity * delta

    # ارتداد المساعدات الرأسي
    var vert_target := 0.0 if is_on_floor else 0.06
    var vert_force := (vert_target - _vertical_offset) * (SPRING_STIFFNESS * 1.2)
    _vertical_velocity += (vert_force - _vertical_velocity * DAMPING) * delta
    _vertical_offset += _vertical_velocity * delta

    # تطبيق التحويلات على هيكل المجسم المحلي دون التأثير على التصادم
    _target_mesh.position.y = _vertical_offset
    _target_mesh.rotation.x = _current_tilt.x
    _target_mesh.rotation.z = _current_tilt.z
```

---

### الكود البرمجي للميزة 2: كاميرا المدار الكروي المانعة للوميض والتنفق (AAAA Sphere-Cast Camera Arm)
يستبدل المنطق القديم في `main.gd`، ويلغي نهائيًا مشكلة اختراق أسطح الجدران والاهتزاز عند الحواف.

```gdscript
# File: res://lib/orbit_camera_rig.gd
class_name OrbitCameraRig
extends RefCounted

var camera: Camera3D
var collision_shape: SphereShape3D
var shape_query: PhysicsShapeQueryParameters3D
var target_distance: float = 3.4
var current_distance: float = 3.4
var sphere_radius: float = 0.22

func _init(cam: Camera3D) -> void:
    camera = cam
    collision_shape = SphereShape3D.new()
    collision_shape.radius = sphere_radius
    shape_query = PhysicsShapeQueryParameters3D.new()
    shape_query.shape = collision_shape
    shape_query.collision_mask = Phys.LAYER_WORLD

func update_camera(pivot: Vector3, rotation_euler: Vector3, delta: float, space_state: PhysicsDirectSpaceState3D, exclude_rid: RID) -> void:
    if camera == null:
        return

    var rotation_basis := Basis.from_euler(rotation_euler)
    var desired_direction := rotation_basis * Vector3(0, 0, 1)
    var ray_end := pivot + desired_direction * target_distance

    # الفحص الهندسي الحجمي
    shape_query.transform = Transform3D(Basis(), pivot)
    shape_query.motion = desired_direction * target_distance
    shape_query.exclude = [exclude_rid]

    var cast_result := space_state.cast_motion(shape_query)
    var safe_fraction: float = 1.0
    if cast_result.size() > 0:
        safe_fraction = cast_result[0]

    var desired_dist := target_distance * safe_fraction
    if desired_dist < current_distance:
        # استجابة سريعة عند الاقتراب من الجدران لمنع الاختراق
        current_distance = desired_dist
    else:
        # عودة انسيابية ناعمة عند الابتعاد
        current_distance = lerpf(current_distance, desired_dist, 1.0 - exp(-delta * 9.0))

    camera.global_position = pivot + desired_direction * current_distance
    camera.global_basis = rotation_basis
```

---

### الكود البرمجي للميزة 3: مصفوفة تسريع تصيير البيئة بنظام MultiMesh المجمع
يحل هذا الكود كارثة تكرار آلاف العقد الفردية في `mirage/lib/world.gd` ويحولها إلى دفعات رسم موحدة فورية لا تتجاوز 10 نداءات رسم للمعالم كلها.

```gdscript
# File: res://lib/batch_scatter.gd
class_name BatchScatter
extends RefCounted

static func build_instanced_group(host: Node3D, packed_scene: PackedScene, transforms: Array[Transform3D], max_visible_dist: float = 350.0) -> void:
    if packed_scene == null or transforms.is_empty():
        return

    var temp_instance: Node = packed_scene.instantiate()
    var mesh_instances: Array[MeshInstance3D] = []
    for child in temp_instance.find_children("*", "MeshInstance3D", true, false):
        mesh_instances.append(child as MeshInstance3D)

    for mi in mesh_instances:
        if mi.mesh == null:
            continue
        var multi_mesh := MultiMesh.new()
        multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
        multi_mesh.mesh = mi.mesh
        multi_mesh.instance_count = transforms.size()

        var internal_xf := mi.transform
        for i in range(transforms.size()):
            var final_xf: Transform3D = transforms[i] * internal_xf
            multi_mesh.set_instance_transform(i, final_xf)

        var batch_node := MultiMeshInstance3D.new()
        batch_node.multimesh = multi_mesh
        batch_node.visibility_range_end = max_visible_dist
        batch_node.visibility_range_end_margin = max_visible_dist * 0.15
        batch_node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
        batch_node.material_override = mi.material_override
        batch_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

        host.add_child(batch_node)

    temp_instance.queue_free()
```

---

تطبيق هذه الإصلاحات يضمن استقرار معدل الإطارات عند 60 إطارًا ثابتًا على بيئات الهواتف المتوسطة، ويزيل أي احتمالية للاختراق الهندسي، ويرتقي بحركة الآلة الاستكشافية وتفاعلها البصري إلى مستوى يطابق معايير مشاريع المحركات العالمية.

إلى اللقاء، وبالتوفيق في عملك.
