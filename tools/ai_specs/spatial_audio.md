وحدة: صوت مكاني تفاعلي (انسداد + ارتداد حسب البيئة).
أنشئ في mirage/lib/spatial_audio.gd (class_name SpatialAudio extends Node):
1) إدارة قائمة مصادر AudioStreamPlayer3D مسجّلة register(player) مع أولوية؛ Timer كل 0.2ث يفحص أقرب 8 مصادر فقط: PhysicsRayQueryParameters3D.create من المصدر إلى المستمع (Camera3D export listener) بقناع collision_mask export، فإن اعترضه جسم يُخفض attenuation_filter_cutoff_hz تدريجيًا (lerp) إلى ~1200 وvolume_db بمقدار ثابت، وإلا يعود.
2) كشف نوع الفضاء حول المستمع (خارجي/ساحة/داخل مبنى) بـ 6 أشعة قصيرة (أعد استخدام كائن الاستعلام) وتبديل AudioEffectReverb على ناقل اسمه export reverb_bus (أنشئه إن لم يوجد عبر AudioServer) بين 3 بروفايلات room_size/damping/wet محسوبة مسبقًا مع تنعيم.
3) لا تخصيصات في الدوال الدورية، تعامل مع is_instance_valid والمصادر المحذوفة.
لا تعتمد على أصناف لعبتنا.
