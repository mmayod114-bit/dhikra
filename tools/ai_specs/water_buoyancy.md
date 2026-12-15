وحدة: ماء بموجات Gerstner مع طفو فيزيائي، متوافق مع Compatibility (بلا شيدر حجمي).
أنشئ في mirage/lib/:
1) water_surface.gd (class_name WaterSurface extends MeshInstance3D): شبكة PlaneMesh قابلة للضبط (حجم، subdivisions≤96)، ShaderMaterial بشيدر spatial مكتوب كنص داخل الملف (Shader.new() و shader.code) يطبق 3 موجات Gerstner في vertex() مع معاملات uniform (اتجاه، سعة، طول موجة، سرعة)، لون ماء صحراوي صافٍ، fresnel بسيط، رغوة عند القمم بدالة من ارتفاع الموجة، بلا قراءة depth_texture/screen_texture.
2) دالة get_height(world_xz:Vector2, time:float)->float تطابق رياضيًا شيدر الرؤوس تمامًا (نفس المعاملات والمعادلات).
3) buoyant_body.gd (class_name BuoyantBody extends Node): يُضاف لـ RigidBody3D، يحسب 4-8 نقاط طفو محلية (export Array[Vector3])، يطبّق apply_force عند نقطة لكل نقطة تحت السطح بنسبة الغمر، مع damping خطي/زاوي، داخل _physics_process دون تخصيصات.
لا تخترع أصناف. تعامل مع null بأمان.
