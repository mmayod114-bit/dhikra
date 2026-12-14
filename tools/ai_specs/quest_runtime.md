وحدة: مشغّل المهام (Quest runtime) للعبة mirage «المنقِّب» (آلات، ساعة الصفر).
البيانات: res://data/quests.json موجود. اقرأ بنيته بمرونة: قد يكون قاموسًا أو مصفوفة؛ لكل مهمة غالبًا id وtitle وsteps/objectives وreward. تعامل بأمان مع غياب الحقول (get بقيم افتراضية) ولا تخترع حقولًا إجبارية.
أنشئ في mirage/lib/:
1) quest_data.gd (class_name QuestData extends RefCounted): تحميل وتطبيع quests.json إلى Array من Dictionary موحدة {id,title,desc,objectives:[{id,type,target,count,text}],reward:{scrap:int}}.
2) quest_manager.gd (class_name QuestManager extends Node): حالات NOT_STARTED/ACTIVE/COMPLETED/FAILED لكل مهمة، دوال start(id) وreport(event_type,target,amount=1) وis_active(id) وget_active()->Array، حفظ/استعادة التقدم بـ ConfigFile في user://quests.cfg، إشارات quest_started/quest_progress/quest_completed ورسالة message(text) عربية، ومنح المكافأة عبر Interact.scrap (ساكن int موجود).
3) quest_hud.gd (class_name QuestHud extends CanvasLayer): قائمة المهمة النشطة أعلى اليمين بخط res://font.ttf إن وُجد مع RTL عربي، تتحدث بالإشارات فقط (بلا _process)، تُخفي نفسها عند عدم وجود مهمة.
قيود: بلا اعتماد على أصناف أخرى سوى Interact.scrap، لا get_node بمسارات مخترعة، لا تخصيصات في _process.
