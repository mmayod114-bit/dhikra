# تسليم النائب

## الحالة الراهنة
تم حل مشكلة "الصيغ غير المدعومة" (CAD, DCC, Alembic, USD) عبر بناء **«جسر السحاب» (Cloud Bridge)**، وهو نظام آلي يحول الأصول التجارية الثقيلة إلى أصول محسنة لـ Redot Mobile:

1. **سكربت الجسر (`tools/cloud_bridge.py`)**: يستخدم Blender CLI لتحويل صيغ (USD, Alembic, FBX, OBJ, BVH) مع تطبيق **Decimation** (تقليل المضلعات) و **Triangulation** و **Draco Compression** لضمان جودة AAAA وأداء 60 إطارًا.
2. **سير عمل الأتمتة (`.github/workflows/cloud-bridge.yml`)**: يسمح للمستخدم برفع أي ملف خام وتشغيل التحويل بنقرة واحدة من GitHub Actions، ليتم دمج النتيجة المحسنة `.glb` تلقائيًا في المستودع.
3. **شيدر VAT (`lib/vat_shader_material.gd`)**: بديل Unreal Alembic للموبايل؛ يسمح بتشغيل محاكاة انهيار المباني أو السوائل المعقدة عبر "Vertex Animation Textures" بكلفة معالجة شبه معدومة.

## المخطط القادم
توسيع الجسر لدعم **Substance (.sbsar)** عبر Baker آلي يحولها إلى خرائط PBR متوافقة مع `MatLib.gd`.
