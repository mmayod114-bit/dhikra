class_name GameplayEffect
extends RefCounted

enum EffectType { INSTANT, DURATION, INFINITE }

var effect_id: String = ""
var effect_type: EffectType = EffectType.INSTANT
var duration: float = 0.0
var period: float = 0.0 # للتأثيرات الدورية

var attribute_modifiers: Dictionary = {} # مفتاح: اسم السم، قيمة: [مقدار, هل_هو_مضاعف]
var granted_tags: Array[String] = []
var removed_tags: Array[String] = []
var required_tags: Array[String] = []

var stack_limit: int = 1
var current_stacks: int = 1
var source_asc: Node = null

# تتبع زمن البقاء والتأثير الدوري
var time_remaining: float = 0.0
var time_since_last_period: float = 0.0

func _init(p_id: String, p_type: EffectType = EffectType.INSTANT, p_duration: float = 0.0) -> void:
	effect_id = p_id
	effect_type = p_type
	duration = p_duration
	time_remaining = p_duration

func add_attribute_modifier(attr_name: String, amount: float, is_multiplier: bool = false) -> void:
	attribute_modifiers[attr_name] = [amount, is_multiplier]

func clone() -> GameplayEffect:
	var new_effect := GameplayEffect.new(effect_id, effect_type, duration)
	new_effect.period = period
	new_effect.attribute_modifiers = attribute_modifiers.duplicate()
	new_effect.granted_tags = granted_tags.duplicate()
	new_effect.removed_tags = removed_tags.duplicate()
	new_effect.required_tags = required_tags.duplicate()
	new_effect.stack_limit = stack_limit
	new_effect.current_stacks = current_stacks
	new_effect.source_asc = source_asc
	new_effect.time_remaining = time_remaining
	return new_effect
