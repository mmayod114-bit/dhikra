وحدة: بث العالم على خلايا (بديل World Partition) لـ Redot 4.5 Compatibility على الهاتف. آلات فقط.
أنشئ في mirage/lib/ الملف stream_manager.gd (class_name StreamManager extends Node):
1) شبكة خلايا Grid بحجم export cell_size=96.0 على المحورين x,z؛ تسجيل عناصر عالم: register(pos:Vector3, scene_path:String, xform:Transform3D) و register_node(node:Node3D) للعقد الجاهزة (تُخفى/تُعطَّل ولا تُحذف).
2) تتبّع هدف (Node3D export target) كل 0.25 ث بـ Timer (لا _process): خلايا ضمن load_radius=2 خلايا تُحمَّل، وخارج unload_radius=3 تُفرَّغ. تحميل عبر ResourceLoader.load_threaded_request ثم load_threaded_get_status في Timer، مع سقف: خلية واحدة تُلحق لكل إطار (طابور Array)، والتفريغ بـ queue_free على دفعات.
3) للعقد المسجلة: process_mode = PROCESS_MODE_DISABLED وvisible=false خارج النطاق، وإعادتها داخله.
4) إشارات cell_loaded(key)/cell_unloaded(key)، وget_stats()->Dictionary (loaded, queued).
5) لا تخصيصات في أي دالة دورية؛ مفاتيح Vector2i؛ تعامل مع is_instance_valid والمسارات الناقصة بأمان (push_warning لا انهيار).
لا تعتمد على أصناف لعبتنا. لا get_node بمسارات مخترعة.
