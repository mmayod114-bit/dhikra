extends RefCounted
class_name QuestData

static func load_from_file(path: String = "res://data/quests.json") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return result

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not is_instance_valid(file):
		return result

	var content: String = file.get_as_text()
	file.close()

	var test_json_conv: JSON = JSON.new()
	var error: Error = test_json_conv.parse(content)
	if error != OK:
		return result

	var data: Variant = test_json_conv.data
	if data is Array:
		var raw_array: Array = data as Array
		for item: Variant in raw_array:
			if item is Dictionary:
				result.append(_normalize_quest(item as Dictionary))
	elif data is Dictionary:
		var raw_dict: Dictionary = data as Dictionary
		if raw_dict.has("quests") and raw_dict["quests"] is Array:
			var quest_list: Array = raw_dict["quests"] as Array
			for item: Variant in quest_list:
				if item is Dictionary:
					result.append(_normalize_quest(item as Dictionary))
		else:
			for key: Variant in raw_dict.keys():
				var val: Variant = raw_dict[key]
				if val is Dictionary:
					var dict_val: Dictionary = val as Dictionary
					if not dict_val.has("id"):
						dict_val["id"] = str(key)
					result.append(_normalize_quest(dict_val))

	return result

static func _normalize_quest(raw: Dictionary) -> Dictionary:
	var q_id: String = str(raw.get("id", ""))
	var q_title: String = str(raw.get("title", ""))
	var q_desc: String = str(raw.get("desc", raw.get("description", "")))

	var raw_objectives: Variant = raw.get("objectives", raw.get("steps", []))
	var normalized_objectives: Array[Dictionary] = []

	if raw_objectives is Array:
		var obj_array: Array = raw_objectives as Array
		for i: int in range(obj_array.size()):
			var item: Variant = obj_array[i]
			if item is Dictionary:
				var obj_dict: Dictionary = item as Dictionary
				normalized_objectives.append({
					"id": str(obj_dict.get("id", str(i))),
					"type": str(obj_dict.get("type", "generic")),
					"target": str(obj_dict.get("target", "")),
					"count": maxi(1, int(obj_dict.get("count", 1))),
					"text": str(obj_dict.get("text", obj_dict.get("desc", "")))
				})

	var raw_reward: Variant = raw.get("reward", {})
	var scrap_amount: int = 0
	if raw_reward is Dictionary:
		var rew_dict: Dictionary = raw_reward as Dictionary
		scrap_amount = maxi(0, int(rew_dict.get("scrap", 0)))
	elif raw_reward is int or raw_reward is float:
		scrap_amount = maxi(0, int(raw_reward))

	return {
		"id": q_id,
		"title": q_title,
		"desc": q_desc,
		"objectives": normalized_objectives,
		"reward": {
			"scrap": scrap_amount
		}
	}
