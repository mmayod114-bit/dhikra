وحدة: أحداث عالم ديناميكية (آلات فقط، بلا دم/بشر/حيوان/موسيقى).
أنشئ في mirage/lib/:
1) world_events.gd (class_name WorldEvents extends Node): مجدول أحداث عشوائي مرجّح بفواصل 90-240 ثانية (Timer واحد لا _process)، يدير حدثًا واحدًا فقط في الوقت، وإشارة event_started(id)/event_finished(id) وmessage(text) عربية. تُمرَّر له مراجع export: environment:WorldEnvironment وsun:DirectionalLight3D (قد تكون null: تعامل بأمان).
2) أحداث: «عاصفة رمل» (تدرّج fog_density وfog_light_color وإخفات الشمس تدريجيًا ثم عودة سلسة بـ Tween مدة 40-70 ث)، «عطل آلة» (عقدة Node3D اختيارية export ينفجر منها دخان GPUParticles3D بسيط ويظهر تنبيه؛ يُصلح باستدعاء repair() فيمنح خردة عبر Interact.scrap الساكن)، «دورية تفتيش» (رسالة تحذيرية فقط، بلا أعداء فعليين)، «ومضة كهربائية» (تومض Light3D اختيارية).
3) قيود الأداء للهاتف: لا تخصيصات في _process، أعد استخدام العقد، حرّر كل ما يُنشأ عند انتهاء الحدث، اختبر is_instance_valid.
لا تعتمد على أصناف أخرى سوى Interact.scrap. لا get_node بمسارات مخترعة.
