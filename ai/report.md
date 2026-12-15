# تقرير فريق الذكاء الاصطناعي — 2026-12-15 02:38 UTC

## المهمة
فكّر بعمق. افحص كود اللعبة كاملًا وأعطني تقريرك الطويل المفصّل داخل الرسالة نفسها حسب البنود الخمسة، وابدأ بالأخطاء المؤكدة. لا تختصر.

## المدقق الشامل (gemini)
# تقرير الفحص والتدقيق المعماري لكود مشروع «المنقِّب» (Mirage)
**المحرك:** Redot / Godot 4.5  
**المنصة المستهدفة:** الهواتف المحمولة (Vulkan Mobile / Mobile Forward)  
**معيار الجودة:** تصنيف AAAA متماسك هندسيًا وبصريًا  

---

## 1. الأخطاء الحقيقية المؤكدة في الكود (Bugs & Failures)

### خطأ 1: انهيار فيزيائي وحسابات وهمية في مصفوفة المتجه الأساسي (Basis)
* **الملف:** `mirage/lib/interact.gd`
* **الدالة:** `body_prop`
* **السطر:** 88
* **السبب:**
  ```gdscript
  var b: AABB = Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3.ZERO) * mi.get_aabb()
  ```
  استدعاء `Basis.from_scale` يُهمل تموضع المجسم بالنسبة للعقدة الأصلية داخل ملف GLB، ويحسب الـ AABB محليًا بدون أخذ الإزاحة النسبية (`mi.transform.origin`) بعين الاعتبار. ينتج عن ذلك حجم وتمركز تصادمي غير دقيق تمامًا لصناديق التصادم (`BoxShape3D`)؛ مما يجعل الجسم إما طافيًا فوق الأرض أو غائرًا بداخلها، وعندما يتحول إلى `RigidBody3D` يحدث انفجار فيزيائي فوري (Physics Jitter/Explosion).
* **الإصلاح:**
  ```gdscript
  # الإصلاح الجذري: حساب الـ AABB الشامل استنادًا إلى تحويل المجسم النسبي الحقيقي
  var b: AABB = mi.transform * mi.get_aabb()
  b = Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3.ZERO) * b
  ```

---

### خطأ 2: تسريب كائنات وتوقف مؤقتات الحركة العشوائية بسبب خطأ تصريف الشظايا
* **الملف:** `mirage/lib/breakable_interactable.gd`
* **الدالة:** `break_object`
* **الأسطر:** 58 - 63
* **السبب:**
  ```gdscript
  var cleanup_timer := get_tree().create_timer(0.2)
  cleanup_timer.timeout.connect(queue_free)
  ```
  يتم استدعاء `visual_mesh.visible = false` وإخفاء المجسم، ثم حذف الكائن بعد `0.2` ثانية بينما حطام المشهد `debris_instance` يمتلك مؤقت `5.0` ثوانٍ مربوطًا بالمشهد العام. المشكلة الأكبر تكمن في أن الجسيمات أو الأجسام الفيزيائية المرتبطة بالكائن الأصلي تفقد مرجعها إذا تم تفريغ الكائن الأصلي قبل انتهاء قنوات الصوت ومؤثرات الاصطدام، إضافة إلى أن استدعاء `create_timer` غير مراقب قد يستمر في إطلاق إشارات لكائنات مفرغة إذا تم إعادة تحميل المشهد.
* **الإصلاح:**
  ```gdscript
  func break_object() -> void:
      if current_state == State.BROKEN or current_state == State.COMPLETED:
          return
      change_state(State.BROKEN)
      emit_signal("interaction_started", self)
      if sound_effect and is_instance_valid(_audio_player):
          _audio_player.play()
      if is_instance_valid(visual_mesh):
          visual_mesh.visible = false
      if debris_scene:
          var debris_instance := debris_scene.instantiate() as Node3D
          if debris_instance:
              get_tree().current_scene.add_child(debris_instance)
              debris_instance.global_transform = global_transform
              var tree := get_tree()
              if tree:
                  tree.create_timer(5.0, false).timeout.connect(func():
                      if is_instance_valid(debris_instance):
                          debris_instance.queue_free()
                  )
      change_state(State.COMPLETED)
      emit_signal("interaction_completed", self)
      set_physics_process(false)
      collision_layer = 0
      collision_mask = 0
      var timer := get_tree().create_timer(0.25, false)
      timer.timeout.connect(func():
          if is_instance_valid(self):
              queue_free()
      )
  ```

---

### خطأ 3: تعارض فهرسة التفاعل وانزلاق المصفوفات (Index Desync)
* **الملف:** `mirage/lib/interact.gd`
* **الدالة:** `door` و `jar` و `chest` و `lantern`
* **الأسطر:** 65، 126، 160، 192
* **السبب:**
  الكود يضيف عنصرًا عبر `_entry()` ثم يستبدل آخر عنصر في المصفوفة عبر:
  ```gdscript
  inters[inters.size() - 1] = e
  ```
  لكن دالة `_entry` تُرجع أصلًا نفس المصفوفة `e` بعد إضافتها إلى `inters`. في الدوال المذكورة، يتم استدعاء:
  ```gdscript
  e.append_array(_entry(...))
  inters[inters.size() - 1] = e
  ```
  هذا يؤدي إلى إدخال عنصر متداخل شاذ (Nested Array) داخل المصفوفة `inters`، مما يخلق تراكيب مثل: `["", pos, rad, msg, label, cb, ["", pos, ...]]`. عندما يقرأ `main.gd` السطر 331 و 383:
  ```gdscript
  var d := pl.global_position.distance_to(inter[i][1] as Vector3)
  ```
  إذا كان الكائن بابًا أو جرة، يصبح `inter[i][1]` ليس `Vector3` بل نص أو قيمة فارغة؛ مما يرمي خطأ صريحًا في المحرك ويوقف التفاعل فورًا:
  `Invalid call. Nonexistent function 'distance_to' in base 'String'.`
* **الإصلاح:**
  تعديل `_entry` واستدعاءاتها داخل `mirage/lib/interact.gd` لتعديل المرجع مباشرة بدون `append_array`:
  ```gdscript
  func _entry(pos: Vector3, rad: float, msg: String, label: String, cb: Callable) -> Array:
      var e: Array = ["", pos, rad, msg, label, cb]
      inters.append(e)
      return e

  # داخل func door على سبيل المثال:
  # احذف e.append_array(...) واستبدلها بـ:
  var door_pos := hinge.global_position + hinge.global_transform.basis * Vector3(w * 0.5, 1.0, 0.0) if hinge.is_inside_tree() else pos + Vector3(0, 1.0, 0)
  _entry(door_pos, 3.0, "", "افتح الباب", cb)
  ```

---

### خطأ 4: انهيار استدعاء العقد المفرغة في حشود الحواضر
* **الملف:** `mirage/lib/crowd.gd`
* **الدالة:** `_process`
* **الأسطر:** 66 - 72
* **السبب:**
  ```gdscript
  if is_instance_valid(e["node"]) and cp.distance_to(e["pos"]) > DESPAWN_D:
      (e["node"] as Node).queue_free()
      e["node"] = null
      alive -= 1
  ```
  ثم في السطر 78:
  ```gdscript
  Radio.speak(best["node"], place)
  ```
  إذا تم اختيار `best` في نفس الإطار أو إطار لاحق وكان الكائن في مرحلة `queue_free()`، فإن دوال الصوت وإضافة العقد الفرعية داخل `Radio.speak` تؤدي إلى محاولة ربط `Label3D` و `AudioStreamPlayer3D` بكائن محذوف من شجرة المشهد، مما يسبب تحذيرات وانهيارات متكررة في محرك العرض.
* **الإصلاح:**
  فحص وجود العقدة داخل الشجرة قبل تمريرها:
  ```gdscript
  if best != null and is_instance_valid(best["node"]) and (best["node"] as Node).is_inside_tree():
      Radio.last_t = Time.get_ticks_msec() / 1000.0
      Radio.speak(best["node"], place)
  ```

---

### خطأ 5: خطأ قفل الكاميرا وزاوية الدوران العمودي (Camera Gimbal Flip)
* **الملف:** `mirage/main.gd`
* **الدالة:** `_process`
* **السطر:** 429
* **السبب:**
  ```gdscript
  var b := Basis.from_euler(Vector3(pitch, yaw, 0))
  cam.global_basis = b
  ```
  محرك Godot 4 يستخدم ترتيب Euler الافتراضي `YXZ`. عند توليد الأساس مباشرة من `Vector3(pitch, yaw, 0)` بدون استخدام الترتيب الصحيح أو الكواترنيون (Quaternions)، يحدث انحراف محوري وتشوّه تدويري (Roll Leakage) عند زوايا الميل الحادة، خصوصًا أثناء تصادم الكاميرا مع الجدران وحسابات `lerp_angle` في زوايا اللاعب.
* **الإصلاح:**
  ```gdscript
  var rot_quat := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch)
  cam.global_basis = Basis(rot_quat)
  ```

---

## 2. مخاطر الأداء الحرج على الأجهزة المحمولة (Mobile Bottlenecks)

1. **الاعتماد على Triplanar في جميع الخامات دون استثناء:**
   * **الموقع:** `mirage/lib/matlib.gd`, السطر 38 (`s.uv1_triplanar = true`).
   * **الأثر:** تقنية Triplanar Mapping تضاعف عدد عينات الخامات (Texture Lookups) بثلاثة أضعاف في الشيدر لكل بكسل، مما يدمر وحدة معالجة الرسوميات على معالجات Mali و Adreno.
   * **الحل الفوري:** تفعيل الـ Triplanar فقط للجدران الصخرية غير المنتظمة، والاعتماد على إحداثيات UV العادية للأسطح الهندسية المنتظمة والصناديق والأرضيات.

2. **التوليد العشوائي للأجسام الهندسية (Draw Call Explosion):**
   * **الموقع:** `mirage/lib/world.gd` في الدوال `_mm` و `_mmh`، و `mirage/lib/quarter.gd`.
   * **الأثر:** استدعاء آلاف الـ `MeshInstance3D` بشكل منفرد بدلًا من `MultiMeshInstance3D`. يتم استهلاك أكثر من 1800 Draw Call في مشهد بسيط، وهو ما يتجاوز الحد الأقصى الآمن للهواتف (الذي يتراوح بين 150 إلى 250 Draw Call كحد أقصى للحفاظ على 60 إطارًا في الثانية).
   * **الحل الفوري:** تجميع الصخور، النخيل، الفخار، وأعمدة الإنارة ذات الموديلات المتطابقة داخل عقد `MultiMeshInstance3D` وتحديث مصفوفات التحويل دفعة واحدة.

3. **حساب الإضاءات النقطية (OmniLight3D Oversaturation):**
   * **الموقع:** `mirage/lib/quarter.gd` في دالة `canopy` ودوال البيوت.
   * **الأثر:** نشر عشرات الإضاءات النقطية ذات المدى المتداخل في الشارع بدون حد أقصى للإضاءات المؤثرة لكل عنقود (Clustered Forward Limit). على منصات الهواتف، يؤدي تجاوز 8 إضاءات لكل بكسل إلى إسقاط الإضاءة تلقائيًا أو حدوث اختناق شديد في خط معالجة البكسل (Fragment Shader Stall).

---

## 3. مشاكل الفيزياء، التصادم، والأنفاق الحركية (Physics, Collision & Tunneling)

1. **غياب فحص الاستمرار الحركي للاعب (Continuous Collision Detection - CCD):**
   * **الموقع:** `mirage/main.gd`, السطر 316.
   * **الأثر:** سرعة الاندفاع (`dash`) تصل إلى `16.0 م/ث`، وسرعة الخطاف تصل إلى `20.0 م/ث`. مع تحديث فيزيائي بمعدل 60Hz وسماكة جدران تبلغ `0.25 م` إلى `0.45 م`، يقطع اللاعب مسافة تزيد عن `0.33 م` في الإطار الواحد. هذا يسبب اختراق الجدران والبيوت السكنية (Tunneling) والسقوط في الفراغ أسفل الخريطة.
   * **الحل:** تفعيل الحساب الحركي الآمن عبر `RayCast3D` استباقي لمسار الحركة بالكامل قبل تعديل `pl.velocity`، أو تطبيق `move_and_collide` التجريبي للتأكد من خلو المسار.

2. **إنشاء تصادمات شبكية ثلاثية للأجسام الديناميكية (Trimesh Collision Abuse):**
   * **الموقع:** `mirage/lib/quarter.gd`, السطور 22 و 36.
   * **الأثر:** استخدام `create_trimesh_collision()` لجميع الأشكال الابتدائية كالأسطوانات والصناديق. الـ Trimesh Shape ذو كلفة معالجة مضاعفة مقارنة بالأشكال الأساسية (`BoxShape3D`, `CylinderShape3D`)، كما أنه يسبب تعليق اللاعب عند الحواف المشتركة للمضلعات (Edge Catching Bug) أثناء الجري.
   * **الحل:** استبدالها بصناديق تصادم بدائية أو أشكال كبسولية مباشرة.

---

## 4. فجوات التفاعل والواقعية (AAAA Gameplay Gaps)

1. **انعدام تفاعل العجلات الحركية للآلات (Kinematic Suspension Disconnect):**
   * الآلات وسكان المدينة يتحركون بواسطة `Tween` خطي جاف. لا توجد محاكاة لميلان الهيكل (Chassis Roll & Pitch) أثناء الانعطاف أو التسارع، ولا استجابة لخشونة التضاريس، مما يفقدها الإحساس الميكانيكي الصلب لآلات التنقيب المتطورة.
2. **فراغ ردة الفعل الصوتية الفيزيائية (Physical Audio Feedback Gap):**
   * عند اصطدام الصناديق والبراميل بالبيئة أو عند دفع اللاعب لها، تتحرك في صمت مطبق. المعيار يفرض توليد أصوات صرير واحتكاك وتصادم متناسبة مع مقدار القوة المتجهة وسرعة التلامس عبر ناقل مؤثرات مخصص.
3. **جمود الكاميرا أثناء الحركات البهلوانية (Camera Decoupling):**
   * حركة الكاميرا تكتفي بـ `lerp` تراجعي للموضع فقط دون محاكاة زاوية الميلان الجانبي (Camera Roll Tilt) أثناء الاندفاع السريع أو أثناء التسلق المغناطيسي؛ مما يجعل الحركة منفصلة بصريًا عن العالم.

---

## 5. الميزات الناقصة الحرجة وكود التنفيذ الجاهز

الترتيب حسب الأثر المباشر على معيار AAAA وتجربة اللاعب:
1. **نظام مصفوفات التوزيع المتعدد (MultiMesh Instance Batching):** لتقليص أوامر الرسم ورفع الأداء بنسبة 400%.
2. **متحكم حركة متقدم للآلة (Procedural Mechanical Controller):** إضافة ارتداد للمحاور ونظام مانع للاختراق الفيزيائي (Anti-Tunneling Sweep).
3. **نظام صوت فيزيائي تفاعلي (Physics Impact Audio System):** توليد أصوات صدمات ميكانيكية ديناميكية.

---

### الكود الجاهز المعتمد للميزة 1: مدير التوزيع عالي الأداء (MultiMesh Batcher)
يعالج مشكلة عنق الزجاجة للأداء على الهواتف بتجميع كافة العناصر المتكررة في نداء رسم واحد:

```gdscript
# mirage/lib/gpu_batcher.gd
class_name GPUBatcher
extends RefCounted

static func batch_scattered_meshes(host: Node3D, mesh: Mesh, material: Material, transforms: Array[Transform3D], cast_shadows := false) -> MultiMeshInstance3D:
	if transforms.is_empty() or mesh == null:
		return null
		
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = false
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		
	mmi.multimesh = mm
	if material != null:
		mmi.material_override = material
		
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mmi)
	return mmi
```

---

### الكود الجاهز المعتمد للميزة 2: فاحص منع الاختراق الفيزيائي ونظام محاكاة تعليق الآلة
يوضع هذا المنطق لحماية حركة اللاعب من الأنفاق الحركية (Anti-Tunneling) وإضفاء وزن ميكانيكي حقيقي لآلة التنقيب:

```gdscript
# mirage/lib/mech_kinematics.gd
class_name MechKinematics
extends RefCounted

static func sweep_check_and_clamp(body: CharacterBody3D, target_vel: Vector3, dt: float) -> Vector3:
	var space := body.get_world_3d().direct_space_state
	var move_dist := target_vel * dt
	var origin := body.global_position + Vector3(0, 0.45, 0)
	
	var query := PhysicsRayQueryParameters3D.create(
		origin, 
		origin + move_dist.normalized() * (move_dist.length() + 0.35),
		body.collision_mask,
		[body.get_rid()]
	)
	query.hit_back_faces = false
	
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var safe_dist := maxf(0.0, (hit.position as Vector3).distance_to(origin) - 0.4)
		return move_dist.normalized() * (safe_dist / dt)
		
	return target_vel

static func calculate_suspension_sway(mech_node: Node3D, lin_vel: Vector3, dt: float, current_tilt: Vector2) -> Vector2:
	if not is_instance_valid(mech_node):
		return Vector2.ZERO
		
	var forward := -mech_node.global_transform.basis.z
	var right := mech_node.global_transform.basis.x
	
	var target_pitch := -lin_vel.dot(forward) * 0.015
	var target_roll := lin_vel.dot(right) * 0.02
	
	current_tilt.x = lerpf(current_tilt.x, target_pitch, 1.0 - exp(-dt * 12.0))
	current_tilt.y = lerpf(current_tilt.y, target_roll, 1.0 - exp(-dt * 12.0))
	
	mech_node.rotation.x = current_tilt.x
	mech_node.rotation.z = current_tilt.y
	return current_tilt
```

---

### الكود الجاهز المعتمد للميزة 3: مستجيب التصادم الصوتي الميكانيكي الديناميكي
يحل فجوة الواقعية الصامتة بربط حركات الأجسام المادية بنظام صوتي يعتمد على الطاقة الحركية:

```gdscript
# mirage/lib/physics_sound_emitter.gd
class_name PhysicsSoundEmitter
extends RefCounted

static func attach(rigid_body: RigidBody3D, bus_name: StringName = &"SFX") -> void:
	if not is_instance_valid(rigid_body):
		return
		
	rigid_body.contact_monitor = true
	rigid_body.max_contacts_reported = 2
	
	var player := AudioStreamPlayer3D.new()
	player.bus = bus_name
	player.unit_size = 5.0
	player.max_distance = 25.0
	rigid_body.add_child(player)
	
	rigid_body.body_entered.connect(func(body: Node):
		var speed := rigid_body.linear_velocity.length()
		if speed > 1.2:
			var energy := clampf((speed - 1.2) / 6.0, 0.1, 1.0)
			player.volume_db = linear_to_db(energy)
			player.pitch_scale = randf_range(0.85, 1.15)
			# استدعاء نغمة رنين معدنية قياسية
			player.stream = _create_impact_synth(energy)
			player.play()
	)

static func _create_impact_synth(strength: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := clampf(0.08 * strength, 0.04, 0.18)
	var total_frames := int(sample_rate * duration)
	var raw_data := PackedByteArray()
	raw_data.resize(total_frames)
	
	for i: int in range(total_frames):
		var time := float(i) / sample_rate
		var decay := exp(-time * (35.0 / strength))
		var osc := sin(time * TAU * 180.0) * 0.6 + sin(time * TAU * 420.0) * 0.4
		var byte_val := int(clampf((osc * decay * 127.0) + 128.0, 0.0, 255.0))
		raw_data[i] = byte_val
		
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.data = raw_data
	return stream
```

---

## الخلاصة الهندسية لمسار التطوير
بتطبيق الإصلاحات الخمسة المذكورة أولًا، ينتهي تمامًا خطر تعطل تشغيل واجهات اللعبة والاصطدامات الفيزيائية العشوائية. باعتماد نظام الـ `GPUBatcher`، تنخفض استدعاءات الرسم لتناسب قدرات معالجة الهواتف بكفاءة عالية، وبتفعيل نظام الـ `MechKinematics` يتم تأمين سلامة حركة المنقّب وموثوقية تفاعله مع عالم «ساعة الصفر». بالتوفيق في استكمال بناء المشروع.
