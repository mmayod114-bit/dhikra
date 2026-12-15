class_name Ability
extends RefCounted

enum State { IDLE, ACTIVE, COOLDOWN }

var ability_id: String = ""
var state: State = State.IDLE
var cooldown_duration: float = 1.0
var cooldown_timer: float = 0.0

var attribute_costs: Dictionary = {} # مفتاح: اسم السمة، قيمة: المقدار المطلوب
var required_tags: Array[String] = []
var blocked_tags: Array[String] = []

func _init(p_id: String, p_cooldown: float = 1.0) -> void:
	ability_id = p_id
	cooldown_duration = p_cooldown

func can_activate(asc: Node) -> bool:
	if state != State.IDLE:
		return false
	if asc == null:
		return false

	# تحقق من الوسوم المطلوبة والمحظورة عبر مرجع asc
	for tag in required_tags:
		if not asc.has_tag(tag):
			return false
	for tag in blocked_tags:
		if asc.has_tag(tag):
			return false

	# تحقق من كلفة السمات
	for attr_name in attribute_costs:
		var cost: float = attribute_costs[attr_name]
		if asc.get_attribute_value(attr_name) < cost:
			return false

	return true

func activate(asc: Node) -> bool:
	if not can_activate(asc):
		return false

	state = State.ACTIVE

	# خصم كلفة السمات
	for attr_name in attribute_costs:
		var cost: float = attribute_costs[attr_name]
		asc.modify_attribute_base(attr_name, -cost)

	return true

func end(asc: Node) -> void:
	if state != State.ACTIVE:
		return
	
	state = State.COOLDOWN
	cooldown_timer = cooldown_duration

func update_timers(delta: float) -> void:
	if state == State.COOLDOWN:
		cooldown_timer -= delta
		if cooldown_timer <= 0.0:
			cooldown_timer = 0.0
			state = State.IDLE
