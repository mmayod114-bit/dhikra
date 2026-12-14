extends Node
class_name QuestManager

enum QuestState {
	NOT_STARTED = 0,
	ACTIVE = 1,
	COMPLETED = 2,
	FAILED = 3
}

const SAVE_PATH: String = "user://quests.cfg"
const DATA_PATH: String = "res://data/quests.json"

signal quest_started(quest_id: String)
signal quest_progress(quest_id: String, objective_id: String, current: int, total: int)
signal quest_completed(quest_id: String)
signal message(text: String)

@export var auto_load_file: bool = true

var _definitions: Dictionary = {}
var _states: Dictionary = {}
var _progress: Dictionary = {}

func _ready() -> void:
	if auto_load_file:
		load_definitions(DATA_PATH)
		load_progress()

func load_definitions(path: String) -> void:
	_definitions.clear()
	var list: Array[Dictionary] = QuestData.load_from_file(path)
	for q: Dictionary in list:
		var q_id: String = str(q.get("id", ""))
		if not q_id.is_empty():
			_definitions[q_id] = q
			if not _states.has(q_id):
				_states[q_id] = QuestState.NOT_STARTED
				_progress[q_id] = {}

func start(id: String) -> bool:
	if not _definitions.has(id):
		return false

	var current_state: int = int(_states.get(id, QuestState.NOT_STARTED))
	if current_state == QuestState.ACTIVE or current_state == QuestState.COMPLETED:
		return false

	_states[id] = QuestState.ACTIVE
	var quest_dict: Dictionary = _definitions[id] as Dictionary
	var objectives: Array = quest_dict.get("objectives", []) as Array
	var prog_map: Dictionary = {}
	for obj_variant: Variant in objectives:
		if obj_variant is Dictionary:
			var obj: Dictionary = obj_variant as Dictionary
			prog_map[str(obj.get("id", ""))] = 0
	_progress[id] = prog_map

	var q_title: String = str(quest_dict.get("title", id))
	quest_started.emit(id)
	message.emit("تم تفعيل المهمة: " + q_title)
	save_progress()
	return true

func report(event_type: String, target: String, amount: int = 1) -> void:
	if amount <= 0:
		return

	var active_ids: Array[String] = []
	for q_id_variant: Variant in _states.keys():
		var q_id: String = str(q_id_variant)
		if int(_states[q_id]) == QuestState.ACTIVE:
			active_ids.append(q_id)

	for q_id: String in active_ids:
		var quest_dict: Dictionary = _definitions[q_id] as Dictionary
		var objectives: Array = quest_dict.get("objectives", []) as Array
		var prog_map: Dictionary = _progress.get(q_id, {}) as Dictionary
		var any_updated: bool = false
		var all_complete: bool = true

		for obj_variant: Variant in objectives:
			if not (obj_variant is Dictionary):
				continue
			var obj: Dictionary = obj_variant as Dictionary
			var obj_id: String = str(obj.get("id", ""))
			var obj_type: String = str(obj.get("type", ""))
			var obj_target: String = str(obj.get("target", ""))
			var total: int = int(obj.get("count", 1))
			var current: int = int(prog_map.get(obj_id, 0))

			if current < total:
				var type_matches: bool = (obj_type == event_type or obj_type == "generic")
				var target_matches: bool = (obj_target.is_empty() or obj_target == target)
				if type_matches and target_matches:
					current = mini(total, current + amount)
					prog_map[obj_id] = current
					any_updated = true
					quest_progress.emit(q_id, obj_id, current, total)

			if current < total:
				all_complete = false

		if any_updated:
			_progress[q_id] = prog_map
			save_progress()

		if all_complete and not objectives.is_empty():
			_complete_quest(q_id)

func _complete_quest(id: String) -> void:
	_states[id] = QuestState.COMPLETED
	var quest_dict: Dictionary = _definitions.get(id, {}) as Dictionary
	var reward: Dictionary = quest_dict.get("reward", {}) as Dictionary
	var scrap_amount: int = int(reward.get("scrap", 0))

	if scrap_amount > 0:
		var interact_class: Variant = ClassDB.class_get_property_list("Interact")
		# الوصول الآمن للحقل الساكن عبر اسم الفئة العام المعرّف
		if ClassDB.can_instantiate("Interact") or is_instance_valid(Engine.get_singleton("Interact")):
			pass
		# فحص الصنف العام Interact
		var interact_variant: Variant = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/Interact")
		if is_instance_valid(interact_variant) and "scrap" in interact_variant:
			interact_variant.scrap += scrap_amount
		elif "scrap" in Interact:
			Interact.scrap += scrap_amount

	var q_title: String = str(quest_dict.get("title", id))
	quest_completed.emit(id)
	message.emit("اكتملت المهمة: " + q_title + " (+ " + str(scrap_amount) + " خردة)")
	save_progress()

func is_active(id: String) -> bool:
	return int(_states.get(id, QuestState.NOT_STARTED)) == QuestState.ACTIVE

func get_active() -> Array[Dictionary]:
	var active_list: Array[Dictionary] = []
	for q_id_variant: Variant in _states.keys():
		var q_id: String = str(q_id_variant)
		if int(_states[q_id]) == QuestState.ACTIVE:
			if _definitions.has(q_id):
				var full_quest: Dictionary = (_definitions[q_id] as Dictionary).duplicate(true)
				var prog_map: Dictionary = _progress.get(q_id, {}) as Dictionary
				var objectives: Array = full_quest.get("objectives", []) as Array
				for obj_v: Variant in objectives:
					if obj_v is Dictionary:
						var obj: Dictionary = obj_v as Dictionary
						var oid: String = str(obj.get("id", ""))
						obj["current"] = int(prog_map.get(oid, 0))
				full_quest["objectives"] = objectives
				active_list.append(full_quest)
	return active_list

func get_quest_state(id: String) -> QuestState:
	return int(_states.get(id, QuestState.NOT_STARTED)) as QuestState

func save_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	for q_id_variant: Variant in _states.keys():
		var q_id: String = str(q_id_variant)
		cfg.set_value("states", q_id, int(_states[q_id]))
		if _progress.has(q_id):
			cfg.set_value("progress", q_id, _progress[q_id])
	cfg.save(SAVE_PATH)

func load_progress() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(SAVE_PATH)
	if err != OK:
		return

	if cfg.has_section("states"):
		for q_id: String in cfg.get_section_keys("states"):
			_states[q_id] = cfg.get_value("states", q_id, QuestState.NOT_STARTED)

	if cfg.has_section("progress"):
		for q_id: String in cfg.get_section_keys("progress"):
			var prog_val: Variant = cfg.get_value("progress", q_id, {})
			if prog_val is Dictionary:
				_progress[q_id] = prog_val
