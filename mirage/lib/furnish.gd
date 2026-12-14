class_name Furnish
extends RefCounted
# فرش المنازل بأثاث المستخدم (mirage_furniture_batch_*): أنماط غرف مرتّبة على الجدران والزوايا

static var _idx: Dictionary = {}

static func _index() -> void:
	if not _idx.is_empty():
		return
	for d in DirAccess.get_directories_at("res://assets/lib"):
		if not d.begins_with("mirage_furniture_batch"):
			continue
		for sub in DirAccess.get_directories_at("res://assets/lib/" + d):
			var base := "res://assets/lib/%s/%s" % [d, sub]
			for f in DirAccess.get_files_at(base):
				var ff := f.replace(".remap", "").replace(".import", "")
				if ff.ends_with(".glb"):
					_idx[ff.get_basename().replace("aaaa_", "")] = base + "/" + ff

# أنماط: [اسم, موضع x(-1..1), موضع z(-1..1), دوران(درجات)] والنسب من نصف الأبعاد
const STYLES := {
	"majlis": [["crimson_gold_carpet", 0, 0, 0], ["majlis_daybed_frame", 0, -0.75, 0], ["majlis_cushion_bench", -0.8, 0, 90], ["majlis_cushion_bench", 0.8, 0, -90], ["copper_ebony_lantern", 0.8, -0.8, 0], ["glazed_amphora_stand", -0.8, -0.8, 0]],
	"library": [["olive_gold_runner", 0, 0, 0], ["scroll_library_rack", -0.82, -0.3, 90], ["scroll_library_rack", 0.82, -0.3, -90], ["walnut_writing_desk", 0, -0.75, 0], ["rosewood_brass_cabinet", 0.7, 0.8, 180], ["copper_pedestal_lamp", -0.7, 0.8, 0]],
	"workshop": [["artisan_workbench", 0, -0.55, 0], ["guild_workbench", 0, 0.45, 180], ["copper_tool_chest", -0.8, -0.8, 0], ["pewter_workshop_stand", 0.8, -0.8, 0], ["ebony_copper_rack", 0.85, 0.2, -90], ["iron_brazier_cauldron", -0.75, 0.75, 0]],
	"dining": [["olive_gold_runner", 0, 0, 0], ["teak_turquoise_table", 0, 0, 0], ["abbasid_credenza", 0, -0.85, 0], ["slate_wood_cabinet", -0.85, 0.5, 90], ["brass_basalt_brazier", 0.8, 0.75, 0], ["terracotta_amphora_cluster", -0.8, -0.8, 0]],
}

static func fill(room: Node3D, w: float, d: float, style: String, rng: RandomNumberGenerator) -> void:
	_index()
	var sc := 1.0 if w > 6.0 and d > 6.0 else 0.8
	for it in STYLES.get(style, STYLES["majlis"]):
		var path: String = _idx.get(it[0], "")
		if path == "":
			continue
		var ps := load(path) as PackedScene
		if ps == null:
			continue
		var n: Node3D = ps.instantiate()
		n.position = Vector3(float(it[1]) * (w * 0.5 - 0.9), 0.08, float(it[2]) * (d * 0.5 - 0.9))
		n.rotation.y = deg_to_rad(float(it[3]) + rng.randf_range(-3, 3))
		n.scale = Vector3.ONE * sc
		room.add_child(n)
