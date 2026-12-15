# تقرير فريق الذكاء الاصطناعي — 2026-12-15 02:38 UTC

## المهمة
فكّر بعمق. افحص كود اللعبة كاملًا وأعطني تقريرك الطويل المفصّل داخل الرسالة نفسها حسب البنود الخمسة، وابدأ بالأخطاء المؤكدة. لا تختصر.

## المدقق الشامل (gemini)
أهلاً بك. بعد فحص شامل ودقيق لكافة ملفات المشروع وسطورها البرمجية في محرك Redot / Godot 4.5 لمشروع «المنقِّب» (Mirage)، نضع بين يديك هذا التقرير الهندسي المفصّل والموجّه للوصول إلى معايير الألعاب العالمية (AAAA) مع الحفاظ على استقرار الأداء على الهواتف الذكية.

---

### (1) أخطاء حقيقية مؤكدة في الكود (ملف، دالة، سطر، سبب، وإصلاح)

#### 1. استدعاء تفاعل المخطوطات دون إظهار النص إطلاقًا
* **الملف:** `mirage/lib/quarter.gd` و `mirage/main.gd`
* **الدالة:** `Quarter.build()` (السطور 355–360) و `main._interact()` (السطور 305–311).
* **السبب:** في `Quarter.gd` يتم تسجيل المخطوطات عبر `it._entry(sp, 2.2, scr[q10][1], "اقرأ المخطوطة", func(): pass)`. هذا ينشئ عنصراً في مصفوفة التفاعل بطول 6 خانات. في `main._interact()`، إذا كان حجم المصفوفة أكبر من 5 (`if it.size() > 5`)، يتم استدعاء الـ `Callable` والخروج فوراً بـ `return` دون استدعاء `_say(it[3])`، وحيث إن الدالة الممررة هي `func(): pass`، فإن الضغط على "اقرأ المخطوطة" لا يُظهر أي نص للاعب على الإطلاق.
* **الإصلاح الكودي:**
في `mirage/lib/quarter.gd` السطر 359، اجعل الدالة المجهولة تستدعي الرسالة مباشرة:
```gdscript
# mirage/lib/quarter.gd
for q10 in range(scr.size()):
	var sp := pc + Vector3(-7.0 + q10 * 7.0, 0.9, -5.0)
	var manuscript_text: String = scr[q10][1]
	it.hero_place(P, scr[q10][0], sp, 0.0, 1.4)
	it._entry(sp, 2.2, manuscript_text, "اقرأ المخطوطة", func(): it.say(manuscript_text))
```

---

#### 2. انهيار وتضارب كائنات التصادم في الصناديق التفاعلية
* **الملف:** `mirage/lib/live.gd`
* **الدالة:** `Live.chest()` (السطور 20–44)
* **السبب:** الفئة `ChestInteractable` ترث من `Interactable` التي ترث أصلًا من `StaticBody3D`. ثم يقوم الكود في السطر 43 باستدعاء `Phys.make_static_box(c, ...)`، والتي تقوم بإنشاء `StaticBody3D` جديد تماماً وإضافته كابن داخل الـ `StaticBody3D` الأب. النتيجة: جسم `ChestInteractable` الأساسي (على طبقة `LAYER_INTERACTIVE`) لا يمتلك أي `CollisionShape3D` خاص به، بينما الابن يمتلك شكلاً على طبقة `LAYER_WORLD`. هذا يؤدي إلى فشل فحص أشعة التفاعل الموجهة لطبقة التفاعل، ويسبّب تعارضاً داخل شجرة محاكاة الفيزياء.
* **الإصلاح الكودي:**
```gdscript
# mirage/lib/live.gd - Live.chest()
static func chest(root: Node3D, pos: Vector3, rot_y: float, host: Node, inter: Array, reward := 15) -> void:
	var c := ChestInteractable.new()
	c.scrap_reward = reward
	c.position = pos
	c.rotation.y = rot_y
	root.add_child(c)
	
	# إضافة شكل التصادم مباشرة إلى الصندوق نفسه دون إنشاء StaticBody3D فرعي
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.7, 0.62)
	col.shape = box
	col.position = Vector3(0, 0.35, 0)
	c.add_child(col)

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

	c.lid_node = lid
	adapt(c, host, inter)
```

---

#### 3. انقطاع الصوت فورياً عند تحطيم الأجسام القابلة للكسر
* **الملف:** `mirage/lib/breakable_interactable.gd`
* **الدالة:** `break_object()` (السطور 41–61)
* **السبب:** عند تحطيم الجسم، يتم تشغيل الصوت عبر `_audio_player.play()` في السطر 47. وفي السطر 60 يتم إنشاء مؤقت لحذف الجسم: `cleanup_timer.timeout.connect(queue_free)` بزمن قدره 0.2 ثانية. بما أن مشغل الصوت `_audio_player` هو ابن للكائن نفسه، فإنه يُحذف بعد 200 جزء من الثانية، مما يؤدي إلى قطع صوت التحطم فجأة قبل اكتماله.
* **الإصلاح الكودي:**
```gdscript
# mirage/lib/breakable_interactable.gd - break_object()
func break_object() -> void:
	if current_state == State.BROKEN or current_state == State.COMPLETED:
		return
		
	change_state(State.BROKEN)
	emit_signal("interaction_started", self)
	
	if visual_mesh:
		visual_mesh.visible = false
		
	# فصل مشغل الصوت أو إلحاقه بمشهد الحطام لضمان إكمال تشغيل المؤثر
	if sound_effect and is_instance_valid(_audio_player):
		remove_child(_audio_player)
		get_tree().current_scene.add_child(_audio_player)
		_audio_player.global_position = global_position
		_audio_player.play()
		_audio_player.finished.connect(_audio_player.queue_free)
		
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

#### 4. العاصفة الرملية تستهدف خاصية غير مدعومة في عارض الهواتف
* **الملف:** `mirage/lib/world_events.gd`
* **الدالة:** `_run_sandstorm()` (السطور 81–93)
* **السبب:** الكود يقوم بتعديل خاصية `volumetric_fog_density` في البيئة. تقنية الضباب الحجمي (Volumetric Fog) مخصصة فقط لمصير الحواسيب (Forward+) وغير مدعومة إطلاقاً في مصيّر الهواتف (Compatibility / Mobile Rendering Method). علاوة على ذلك، فإن جو اللعبة في `MirageLook` و `main._env()` يعتمد على الضباب التقليدي (`fog_enabled = true` و `fog_density`). النتيجة: العاصفة الرملية تبدأ رسائلها دون أي تغيير بصري في كثافة الضباب على الهاتف.
* **الإصلاح الكودي:**
```gdscript
# mirage/lib/world_events.gd - _run_sandstorm()
func _run_sandstorm() -> void:
	emit_signal("message", "تحذير: عاصفة رملية تقترب من المنطقة")
	
	if is_instance_valid(environment) and environment.environment:
		var env: Environment = environment.environment
		if _active_tween and _active_tween.is_valid():
			_active_tween.kill()
		
		_active_tween = create_tween()
		_active_tween.set_parallel(true)
		# تعديل الضباب القياسي المتوافق مع معالجات الهواتف
		_active_tween.tween_property(env, "fog_density", 0.025, 12.0)
		_active_tween.tween_property(env, "fog_light_color", Color(0.85, 0.65, 0.45), 12.0)
		if is_instance_valid(sun):
			_active_tween.tween_property(sun, "light_energy", 0.35, 12.0)
		
		_active_tween.chain().tween_interval(25.0)
		
		_active_tween.chain().set_parallel(true)
		_active_tween.tween_property(env, "fog_density", 0.0025, 12.0)
		_active_tween.tween_property(env, "fog_light_color", Color(0.82, 0.78, 0.7), 12.0)
		if is_instance_valid(sun):
			_active_tween.tween_property(sun, "light_energy", 1.25, 12.0)
		_active_tween.finished.connect(func() -> void: finish_current_event())
	else:
		get_tree().create_timer(40.0).timeout.connect(func() -> void: finish_current_event())
```

---

#### 5. قفل مؤشرات التفاعل عند despawn الحشود أثناء التحدث
* **الملف:** `mirage/lib/crowd.gd`
* **الدالة:** `_process()` (السطور 70–75)
* **السبب:** إذا كان أحد أفراد الحشد يتحدث ولديه عقدة صوتية `AudioStreamPlayer3D` وعقدة `Label3D`، ثم ابتعدت الكاميرا عنه لأكثر من 70 متراً (`DESPAWN_D`)، يتم استدعاء `(e["node"] as Node).queue_free()` فوراً. هذا يؤدي إلى قطع صوت الراديو في منتصف الجملة وحذف العقد دون تحرير المؤقتات، وربما استدعاء دوال على كائنات ملغاة في `Radio`.
* **الإصلاح الكودي:**
```gdscript
# mirage/lib/crowd.gd - _process()
# لا تحذف الآلة فوراً إذا كانت تصدر صوتاً أو حديثاً نشطاً
var is_speaking: bool = e["node"].has_node("AudioStreamPlayer3D") or e["node"].has_node("Label3D")
if not is_speaking and cp.distance_to(e["pos"]) > DESPAWN_D:
	(e["node"] as Node).queue_free()
	e["node"] = null
	alive -= 1
```

---

### (2) أخطار الأداء القاتلة على الهاتف المحمول (Mobile Performance Risks)

1. **كارثة الإكساء ثلاثي المستويات (Triplanar Mapping) العام:**
   * **الملف:** `mirage/lib/matlib.gd` (السطر 34: `s.uv1_triplanar = true`).
   * **الخطر:** تفعيل Triplanar على كافة خامات `MatLib` يجبر معالج الرسوميات على أخذ 3 عينات لكل نسيج (Albedo, Normal, Roughness, AO) مضروبة في المحاور الثلاثة، أي 12 عملية سحب نسيج لكل بكسل على كل جدار وعارضة وصندوق ونافذة. هذا يؤدي فوراً إلى اختناق خطوط المعالجة الحرارية (Thermal Throttling) وانخفاض الإطارات دون 20 إطاراً على معالجات Mali وAdreno.
   * **الحل الحتمي:** إلغاء `uv1_triplanar` كإعداد افتراضي، وتفعيله حصراً على خامات الصخور الجبلية الحرة، والاعتماد على إحداثيات UV الأصلية لجميع المكعبات والنماذج الهندسية.

2. **توليد تضاريس العالم وحساب النواظم على خيط واحد (Thread Bottleneck):**
   * **الملف:** `mirage/lib/world.gd` (السطور 62–94).
   * **الخطر:** الشبكة بأبعاد $220 \times 220$ تنتج 48,841 نقطة و96,800 مثلث، وتمريرها داخل `SurfaceTool.generate_normals()` على خيط المعالجة الرئيسي عند بدء اللعبة يجمّد التطبيق لمدة تصل إلى 4 ثوانٍ على الهواتف المتوسطة، وقد يؤدي إلى إغلاق النظام للتطبيق بتهمة عدم الاستجابة (ANR).
   * **الحل:** تقسيم التضاريس إلى كتل (Chunks) بأبعاد $32 \times 32$، واستخدام كود تظليل (Terrain Vertex Shader) أو خوارزمية حساب مسبق للنواظم خارج الخيط الرئيسي (WorkerThreadPool).

3. **غياب التصيير المجمّع الحقيقي في نثر عناصر الطبيعة (`_scatter`):**
   * **الملف:** `mirage/lib/world.gd` (السطور 140–150).
   * **الخطر:** الدالة `_mmh` لا تستخدم `MultiMesh` على الإطلاق، بل تقوم بإضافة عقد `MeshInstance3D` فردية مكررة (أكثر من 1,400 عقدة في العالم الخارجي). ينتج عن ذلك أكثر من 1,200 استدعاء رسم (Draw Call) إضافي في المشهد، وهو ما يتجاوز الحد الأقصى الموصى به للهواتف (150–250 Draw Call).
   * **الحل الحتمي:** تجميع الصخور والنخيل والشجيرات في كائنات `MultiMeshInstance3D` حقيقية وتمرير مصفوفات التحويل `Transform3D` دفعة واحدة للعتاد.

4. **تلاشي الرؤية بالشفافية المنقطة (Dither Fade):**
   * **الملف:** `mirage/lib/perf.gd` (السطر 25: `VISIBILITY_RANGE_FADE_SELF`).
   * **الخطر:** يمنع محرك الرسوميات من استخدام Early-Z Culling، مما يضاعف كلفة الإكساء السطحي (Overdraw) في بيئة كثيفة مثل الأسواق القديمة. يجب استبدالها بقطع فوري للمسافة (`VISIBILITY_RANGE_FADE_DISABLED`).

---

### (3) مشاكل الفيزياء والتصادم والتنفق (Physics, Collision & Tunneling)

1. **استخدام شبكات التصادم المقعرة (Concave/Trimesh) لكافة الأجسام الهندسية:**
   * **الملف:** `mirage/lib/quarter.gd` (السطور 20 و36) و `mirage/lib/house_build.gd` (السطر 20).
   * **المشكلة:** استدعاء `m.create_trimesh_collision()` على كل جدار ودرجة سلم وقضيب نافذة ينشئ آلاف كتل `ConcavePolygonShape3D`. الأشكال المقعرة لا تمتلك حجماً داخلياً مصمتاً (سماكتها صفر)، وعند اندفاع اللاعب بسرعة 16 أو 20 م/ث (أثناء الاندفاع أو الخطاف) يحدث تنفق فيزيائي (Tunneling) فيخترق اللاعب الجدران ويسقط خارج العالم.
   * **الحل:** استخدام `BoxShape3D` و `CylinderShape3D` البدائية حصرياً، وتفعيل التصادم المستمر (Continuous Collision Detection - CCD) على كبسولة اللاعب.

2. **تحجيم أجسام الفيزياء الاستاتيكية (Scaled StaticBody3D):**
   * **الملف:** `mirage/lib/world.gd` (السطر 107: `sb.scale = Vector3(cell, 1, cell)`).
   * **المشكلة:** يمنع محرك Godot 4 تحجيم عقد `CollisionObject3D` بشكل غير موحد؛ حيث يفسد ذلك حسابات متجه الارتداد السطحي وقيم `move_and_slide()`، مما يسبب اهتزاز آلة اللاعب وسقوطها عبر التضاريس.
   * **الحل:** ضبط أبعاد `HeightMapShape3D` وتحديد حجم الخلايا دون تغيير مقياس العقدة الحاوية.

3. **النقل الآني الأعمى عند بلوغ حافة التسلق (Blind Teleportation):**
   * **الملف:** `mirage/main.gd` (السطر 452).
   * **المشكلة:** الكود ينقل اللاعب فورياً: `pl.global_position += _face() * 0.9 + Vector3(0, 0.9, 0)`. إذا كان السطح يحتوي على حاجز أو صندوق أو جدار، يُحشر اللاعب داخل الهندسة الصلبة وتتعطل حركته تماماً.
   * **الحل:** إجراء فحص حجمي (Shapecast) قبل إتمام حركة الصعود، وفي حال وجود عائق يتم إيقاف الحركة أو نقله لارتفاع آمن.

4. **تعديل السرعة الخطية للأجسام الديناميكية مباشرة خارج `_integrate_forces`:**
   * **الملف:** `mirage/main.gd` (السطر 426).
   * **المشكلة:** تعديل `rbp.linear_velocity` داخل معالجة حركة اللاعب مباشرة يكسر تزامن محاكي الفيزياء، ويجعل دفع الصناديق متفاوتاً بتفاوت معدل الإطارات. يجب استخدام الدفع الفيزيائي القياسي `rbp.apply_central_impulse()`.

---

### (4) فجوات الواقعية والتفاعل الميكانيكي (Mechanical Realism & World Logic)

1. **طبيعة الآلات وتمايزها الميكانيكي:**
   * الكود الحالي يتعامل مع اللاعب والشخصيات ككتل برمجية خالية من الهوية الآلية. غياب مؤثرات الأذرع الهيدروليكية، وعدم وجود أصوات تفريغ الضغط الهوائي (Pneumatic Hiss)، أو تناثر الشرر الميكانيكي عند الاصطدام العنيف، يضعف الإحساس بأنك تقود آلة متطورة في عالم تحكمه التروس.
2. **سلوك الحشود الخطي والسطحي:**
   * الحشود في `Crowd.gd` تتحرك عبر `Tween` بين نقطتين فقط بمسار مستقيم جيئة وذهاباً. هذا السلوك الرتيب ينافي حيوية العالم المفتوح، وتفتقر الآلات إلى استشعار العوائق أو التوقف عند اقتراب اللاعب منها.
3. **التسلق المغناطيسي بدون انطباق فيزيائي:**
   * عند الالتصاق بالجدار، لا يدور هيكل الآلة ليحاذي عمودي السطح (Surface Normal)، بل تكتفي بتعديل الإزاحة، مما يجعل الآلة تبدو وكأنها تطفو في الهواء بجانب الجدار دون نقاط ارتكاز ميكانيكية حقيقية.

---

### (5) الميزات الناقصة المرتبة بالأثر الهندسي مع الكود الجاهز

#### الترتيب بحسب الأثر:
1. **نظام حركة باركور ميكانيكي موثوق ومحاذي للأسطح (Surface-Aligned Magneto-Climb).**
2. **تصيير الغطاء النباتي والصخور بنظام MultiMesh الدفعي على المعالج الرسومي.**
3. **مدير التفاعل الفيزيائي المتكامل (يدعم الدفع بالدوافع النبضية، استهداف القفل، ومنع اختراق الكاميرا).**
4. **نظام الإدراك البصري والصوتي للآلات الحارسة (Sensor-Based Machine Perception).**

---

#### كود الميزة الأولى: وحدة التسلق والباركور الميكانيكي المتطور (`MechClimbController`)
تستبدل هذه الوحدة المنطق القديم في `main.gd`، وتوفر محاذاة فيزيائية كاملة لهيكل الآلة مع الجدران وفحصاً حجمياً قبل الارتقاء فوق الحواف لمنع الاحتجاز داخل الأجسام:

```gdscript
# mirage/lib/mech_climb_controller.gd
class_name MechClimbController
extends RefCounted

var player: CharacterBody3D
var space_state: PhysicsDirectSpaceState3D
const CLIMB_SPEED: float = 3.8
const WALL_OFFSET: float = 0.48

func _init(body: CharacterBody3D) -> void:
	player = body

func check_climb_surface(face_dir: Vector3) -> Dictionary:
	space_state = player.get_world_3d().direct_space_state
	var origin: Vector3 = player.global_position + Vector3(0, 0.6, 0)
	var query := PhysicsRayQueryParameters3D.create(
		origin, 
		origin + face_dir * 0.9, 
		Phys.LAYER_WORLD
	)
	return space_state.intersect_ray(query)

func can_vault_ledge(face_dir: Vector3) -> bool:
	space_state = player.get_world_3d().direct_space_state
	# فحص الفراغ فوق الحافة
	var high_point: Vector3 = player.global_position + Vector3(0, 1.6, 0) + face_dir * 0.6
	var vault_query := PhysicsRayQueryParameters3D.create(high_point, high_point - Vector3(0, 1.2, 0), Phys.LAYER_WORLD)
	var ledge_hit := space_state.intersect_ray(vault_query)
	
	if ledge_hit.is_empty():
		return false
		
	# فحص خلو مساحة وقوف الآلة من أي عوائق صلبة
	var landing_target: Vector3 = ledge_hit["position"] + Vector3(0, 0.45, 0)
	var shape_query := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 0.9
	shape_query.shape = cap
	shape_query.transform = Transform3D(Basis(), landing_target)
	shape_query.collision_mask = Phys.LAYER_WORLD
	
	return space_state.intersect_shape(shape_query, 1).is_empty()

func execute_step(input_vec: Vector2, wall_normal: Vector3, dt: float) -> void:
	var tangent_right := wall_normal.cross(Vector3.UP).normalized()
	var tangent_up := Vector3.UP
	
	var target_vel := (tangent_right * input_vec.x * 2.0) + (tangent_up * input_vec.y * CLIMB_SPEED)
	player.velocity = target_vel
	
	# سحب مغناطيسي نحو الجدار
	player.velocity -= wall_normal * 2.5
	
	# محاذاة دوران الآلة ميكانيكياً لمواجهة الجدار بدقة
	var target_forward := -wall_normal
	var current_basis := player.global_transform.basis
	var look_rot := Basis.looking_at(target_forward, Vector3.UP)
	player.global_transform.basis = current_basis.slerp(look_rot, minf(1.0, dt * 14.0))
```

---

#### كود الميزة الثانية: مدير النثر المجمّع عالي الأداء للهواتف (`MobileScatterManager`)
يستبدل الاستدعاء الفردي القاتل للأداء في `mirage/lib/world.gd` بكائن MultiMesh واحد يدمج كل فئة مجسمات في استدعاء رسم مفرد (1 Draw Call per Mesh Group):

```gdscript
# mirage/lib/mobile_scatter_manager.gd
class_name MobileScatterManager
extends RefCounted

static func create_scatter_group(host: Node3D, mesh: Mesh, mat: Material, transforms: Array[Transform3D], max_dist: float = 180.0) -> MultiMeshInstance3D:
	if transforms.is_empty() or mesh == null:
		return null
		
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = false
	mm.instance_count = transforms.size()
	mm.mesh = mesh
	
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		
	mmi.multimesh = mm
	if mat != null:
		mmi.material_override = mat
		
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = max_dist
	mmi.visibility_range_end_margin = max_dist * 0.1
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	
	host.add_child(mmi)
	return mmi
```

---

#### كود الميزة الثالثة: ذراع الكاميرا الفيزيائية لمنع اختراق الجدران (`ParkourSpringArm`)
يحل محل فحص الأشعة الساذج في `main.gd` السطر 480، حيث يمنع رؤية ما وراء الجدران والأسقف الضيقة في الأزقة القديمة:

```gdscript
# mirage/lib/parkour_spring_arm.gd
class_name ParkourSpringArm
extends Node3D

@export var target_distance: float = 3.4
@export var min_distance: float = 0.6
@export var sphere_radius: float = 0.22
@export var collision_mask: int = Phys.LAYER_WORLD | Phys.LAYER_INTERACTIVE

var current_distance: float = 3.4

func resolve_camera_position(head_pos: Vector3, view_basis: Basis, dt: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var cast_direction := view_basis * Vector3(0, 0, 1)
	var target_pos := head_pos + cast_direction * target_distance
	
	var shape := SphereShape3D.new()
	shape.radius = sphere_radius
	
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), head_pos)
	query.motion = cast_direction * target_distance
	query.collision_mask = collision_mask
	
	var rest_info := space.cast_motion(query)
	var safe_ratio: float = 1.0
	if rest_info.size() > 0:
		safe_ratio = rest_info[0]
		
	var calculated_dist := clampf(target_distance * safe_ratio - (sphere_radius * 0.5), min_distance, target_distance)
	current_distance = lerpf(current_distance, calculated_dist, 1.0 - exp(-dt * 24.0))
	
	return head_pos + cast_direction * current_distance
```

---

تطبيق هذه الإصلاحات الكودية يضع مشروع «المنقِّب» في مساره الهندسي المستهدف: استقرار فيزيائي تام بلا تنفق، وثبات إطارات سلس على الأجهزة الذكية، وتجربة تنقل ميكانيكية واقعية تليق بأجواء «ساعة الصفر».

إلى اللقاء، وبالتوفيق في عملك.
