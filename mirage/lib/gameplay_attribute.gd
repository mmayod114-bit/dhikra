class_name GameplayAttribute
extends RefCounted

signal changed(old_value: float, new_value: float)

var base_value: float = 0.0
var current_value: float = 0.0
var min_value: float = 0.0
var max_value: float = 100.0

class AttributeModifier:
	var id: String = ""
	var amount: float = 0.0
	var is_multiplier: bool = false
	var duration: float = -1.0 # -1 دائم، أكثر من صفر مؤقت

	func _init(p_id: String, p_amount: float, p_multiplier: bool, p_duration: float) -> void:
		id = p_id
		amount = p_amount
		is_multiplier = p_multiplier
		duration = p_duration

var _modifiers: Dictionary = {} # مفتاح: id، قيمة: AttributeModifier

func _init(p_base: float = 0.0, p_min: float = 0.0, p_max: float = 100.0) -> void:
	min_value = p_min
	max_value = p_max
	base_value = clampf(p_base, min_value, max_value)
	current_value = base_value

func set_base(value: float) -> void:
	var old = current_value
	base_value = clampf(value, min_value, max_value)
	recalculate()
	if current_value != old:
		changed.emit(old, current_value)

func add_modifier(mod_id: String, amount: float, is_multiplier: bool = false, duration: float = -1.0) -> void:
	var mod := AttributeModifier.new(mod_id, amount, is_multiplier, duration)
	_modifiers[mod_id] = mod
	recalculate()

func remove_modifier(mod_id: String) -> void:
	if _modifiers.has(mod_id):
		_modifiers.erase(mod_id)
		recalculate()

func update_modifiers(delta: float) -> void:
	if _modifiers.is_empty():
		return
	var to_remove: Array = []
	for mod_id in _modifiers:
		var mod: AttributeModifier = _modifiers[mod_id]
		if mod.duration > 0.0:
			mod.duration -= delta
			if mod.duration <= 0.0:
				to_remove.append(mod_id)
	
	if not to_remove.is_empty():
		for mod_id in to_remove:
			_modifiers.erase(mod_id)
		recalculate()

func recalculate() -> void:
	var old = current_value
	var additive_sum: float = 0.0
	var mult_product: float = 1.0

	for mod_id in _modifiers:
		var mod: AttributeModifier = _modifiers[mod_id]
		if mod.is_multiplier:
			mult_product *= (1.0 + mod.amount)
		else:
			additive_sum += mod.amount

	var computed = (base_value + additive_sum) * mult_product
	current_value = clampf(computed, min_value, max_value)
	
	if current_value != old:
		changed.emit(old, current_value)
