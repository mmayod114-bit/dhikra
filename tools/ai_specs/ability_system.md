وحدة: نظام قدرات مستوحى من Gameplay Ability System لآلة اللاعب (اندفاع، خطاف، تبريد، طاقة/زيت). بلا دم/بشر.
أنشئ في mirage/lib/ (كلها class_name):
1) gameplay_attribute.gd (GameplayAttribute extends RefCounted): قيمة base وcurrent وmin/max، إشارة changed(old,new)، تعديلات مؤقتة (additive/multiplicative) بمعرّفات.
2) gameplay_effect.gd (GameplayEffect extends RefCounted): مدة (instant/duration/infinite)، تعديلات سمات، وسوم منح/حجب، تكديس stack_limit، مصدر.
3) ability.gd (Ability extends RefCounted): id، cooldown، كلفة سمة، وسوم مطلوبة/محجوبة، دوال can_activate(asc)/activate(asc)/end(asc) قابلة للتجاوز، حالات IDLE/ACTIVE/COOLDOWN مع قفل أفعال (لا تفعيل مزدوج).
4) ability_system_component.gd (AbilitySystemComponent extends Node): سمات بالاسم، منح قدرات، try_activate(id)->bool، apply_effect/remove_effect، وسوم (Dictionary عدّاد)، Timer واحد 0.1ث لتحديث المدد والتبريد (لا _process)، إشارات attribute_changed/ability_activated/ability_failed(id,reason) بأسباب عربية.
قيود: بلا تخصيصات في المسارات الساخنة، تعامل مع null بأمان، لا اعتماد على أصناف لعبتنا.
