class_name Arsenal
extends Node3D
## ترسانة الآلة: بيانات الأسلحة ومواردها وشكلها في اليد. المجسمات W_* من Blender (tools/blender/town.py).

# kind: arc ضربة قوسية، ring سحق دائري، thrust طعنة مخترقة، bolt مقذوف
const ALL := {
	"sword": {"name": "السيف المنحني", "kind": "arc", "dmg": 40.0, "reach": 3.8, "dot": 0.2, "cool": 0.42, "heat": 4.0, "col": Color(1.0, 0.78, 0.3)},
	"launcher": {"name": "قاذف المسامير", "kind": "bolt", "dmg": 14.0, "shots": 1, "cool": 0.18, "heat": 3.0, "col": Color(0.3, 0.9, 1.0)},
	"axe": {"name": "الفأس الهندسية", "kind": "arc", "dmg": 85.0, "reach": 4.2, "dot": 0.1, "cool": 0.85, "heat": 10.0, "col": Color(1.0, 0.6, 0.2)},
	"lance": {"name": "الرمح النبضي", "kind": "thrust", "dmg": 55.0, "reach": 6.5, "dot": 0.85, "cool": 0.6, "heat": 8.0, "col": Color(0.4, 0.8, 1.0)},
	"hammer": {"name": "المطرقة السداسية", "kind": "ring", "dmg": 70.0, "reach": 6.0, "dot": -1.0, "cool": 1.2, "heat": 18.0, "col": Color(1.0, 0.45, 0.15)},
	"saw": {"name": "منشار القطع", "kind": "arc", "dmg": 16.0, "reach": 3.0, "dot": 0.5, "cool": 0.12, "heat": 2.5, "col": Color(1.0, 0.55, 0.1)},
	"cannon": {"name": "مدفع القذائف", "kind": "bolt", "dmg": 30.0, "shots": 3, "cool": 0.9, "heat": 22.0, "col": Color(1.0, 0.35, 0.1)},
	"shears": {"name": "مقص التفكيك", "kind": "arc", "dmg": 32.0, "reach": 3.4, "dot": 0.35, "cool": 0.28, "heat": 4.0, "col": Color(0.3, 0.95, 0.9)},
	"plow": {"name": "الدرع الكاسح", "kind": "thrust", "dmg": 65.0, "reach": 4.5, "dot": 0.6, "cool": 1.0, "heat": 14.0, "col": Color(1.0, 0.7, 0.25)},
	"tuner": {"name": "مطرقة التردد", "kind": "ring", "dmg": 45.0, "reach": 8.5, "dot": -1.0, "cool": 1.1, "heat": 20.0, "col": Color(0.3, 0.95, 1.0)},
	"stake": {"name": "دافع الأوتاد", "kind": "thrust", "dmg": 130.0, "reach": 3.2, "dot": 0.8, "cool": 1.6, "heat": 30.0, "col": Color(1.0, 0.25, 0.05)},
}
const REWARDS := [["axe", "lance", "shears"], ["hammer", "saw", "plow"], ["cannon", "tuner", "stake"], []] # مكافأة كل زعيم بترتيب BASES

var owned: Array = ["sword", "launcher"]
var melee := "sword"
var ranged := "launcher"
var heat := 0.0 # 0..100
var combo := 0
var cooling := 1.0
var _combo_t := 0.0
var _model: Node3D
var _shield: Node3D
var _swing := 0.0
var guard_t := 0.0
var guard_age := 9.0

func _ready() -> void:
	_model = Node3D.new()
	add_child(_model)
	_shield = _mesh("W_shield")
	add_child(_shield)
	_show(melee)

func _mesh(n: String) -> Node3D:
	var mi := MeshInstance3D.new()
	var kit := Towns.kit()
	if kit.has(n):
		mi.mesh = kit[n]
	mi.visibility_range_end = 120.0
	return mi

func _show(id: String) -> void:
	for c in _model.get_children():
		c.queue_free()
	_model.add_child(_mesh("W_" + id))

## يبدّل بين الأسلحة القريبة المملوكة
func cycle() -> String:
	var near := owned.filter(func(i): return ALL[i]["kind"] != "bolt")
	melee = near[(near.find(melee) + 1) % near.size()]
	_show(melee)
	return ALL[melee]["name"]

func unlock(base_index: int) -> String:
	var got: PackedStringArray = []
	for id: String in REWARDS[base_index % REWARDS.size()]:
		if not owned.has(id):
			owned.append(id)
			got.append(ALL[id]["name"])
			if ALL[id]["kind"] == "bolt":
				ranged = id
	return "، ".join(got)

func ready_for(id: String) -> bool:
	return heat + float(ALL[id]["heat"]) <= 100.0

func spend(id: String) -> void:
	heat += float(ALL[id]["heat"])
	if ALL[id]["kind"] != "bolt":
		combo = (combo + 1) % 3 if _combo_t > 0.0 else 0
		_combo_t = 0.9
		_swing = 0.22

func guard() -> void:
	if guard_t <= 0.0:
		guard_t = 0.9
		guard_age = 0.0

func follow(dt: float, at: Vector3, fwd: Vector3) -> void:
	heat = maxf(0.0, heat - 14.0 * cooling * dt)
	_combo_t -= dt
	guard_t -= dt
	guard_age += dt
	_swing = maxf(0.0, _swing - dt)
	var yaw := atan2(fwd.x, fwd.z)
	var right := Vector3(-fwd.z, 0, fwd.x)
	var k := 1.0 - _swing / 0.22 if _swing > 0.0 else 0.0
	var side := 1.0 if combo % 2 == 0 else -1.0
	_model.global_position = at + right * 0.75 + fwd * (0.15 + sin(k * PI) * 0.9) + Vector3.UP * 0.15
	_model.rotation = Vector3(0.35 + sin(k * PI) * 1.5, yaw + sin(k * PI * 2.0) * 0.9 * side, -0.15 * side)
	var up := guard_t > 0.0
	_shield.global_position = at - right * (0.3 if up else 0.8) + fwd * (0.95 if up else 0.0) + Vector3.UP * (0.45 if up else 0.1)
	_shield.rotation = Vector3(0, yaw if up else yaw - PI * 0.5, 0)
