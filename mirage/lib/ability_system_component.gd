class_name AbilitySystemComponent
extends Node

signal attribute_changed(attr_name: String, old_value: float, new_value: float)
signal ability_activated(ability_id: String)
signal ability_failed(ability_id: String, reason: String)
signal effect_applied(effect_id: String)
signal effect_removed(effect_id: String)

@export var tick_interval: float = 0.1

var _attributes: Dictionary = {} # مفتاح: اسم السمة، قيمة: GameplayAttribute
var _abilities: Dictionary = {} # مفتاح: id، قيمة: Ability
var _active_effects: Array[GameplayEffect] = []
var _tags: Dictionary = {} # مفتاح: اسم الوسم، قيمة: int (عداد التكرار)
var _update_timer: Timer = null

func _ready() -> void:
	_setup_timer()

func _setup_timer() -> void:
	_update_timer = Timer.new()
	_update_timer.wait_time = tick_interval
	_update_timer.one_shot = false
	_update_timer.autostart = true
	_update_timer.timeout.connect(_on_tick)
	add_child(_update_timer)

func register_attribute(attr_name: String, attr: GameplayAttribute) -> void:
	if attr == null:
		return
	_attributes[attr_name] = attr
	attr.changed.connect(func(old_v, new_v): attribute_changed.emit(attr_name, old_v, new_v))

func get_attribute_value(attr_name: String) -> float:
	if _attributes.has(attr_name):
		var attr: GameplayAttribute = _attributes[attr_name]
		return attr.current_value
	return 0.0

func modify_attribute_base(attr_name: String, delta: float) -> void:
	if _attributes.has(attr_name):
		var attr: GameplayAttribute = _attributes[attr_name]
		attr.set_base(attr.base_value + delta)

func grant_ability(ability: Ability) -> void:
	if ability == null:
		return
	_abilities[ability.ability_id] = ability

func try_activate(ability_id: String) -> bool:
	if not _abilities.has(ability_id):
		ability_failed.emit(ability_id, "القدرة غير موجودة في سجل الآلة")
		return false

	var ability: Ability = _abilities[ability_id]
	if not ability.can_activate(self):
		ability_failed.emit(ability_id, "شروط تفعيل القدرة غير مستوفاة أو قيد التبريد")
		return false

	if ability.activate(self):
		ability_activated.emit(ability_id)
		return true

	ability_failed.emit(ability_id, "فشل تفعيل القدرة داخلياً")
	return false

func end_ability(ability_id: String) -> void:
	if _abilities.has(ability_id):
		var ability: Ability = _abilities[ability_id]
		ability.end(self)

func apply_effect(effect: GameplayEffect) -> void:
	if effect == null:
		return

	# تحقق من الوسوم المطلوبة للتأثير إن وجدت
	for req_tag in effect.required_tags:
		if not has_tag(req_tag):
			return

	# التحقق من تكديس التأثيرات المماثلة
	var existing_effect: GameplayEffect = null
	for eff in _active_effects:
		if eff.effect_id == effect.effect_id:
			existing_effect = eff
			break

	if existing_effect != null:
		if existing_effect.current_stacks < existing_effect.stack_limit:
			existing_effect.current_stacks += 1
			existing_effect.time_remaining = existing_effect.duration # إعادة ضبط المدة
		return

	var cloned_effect := effect.clone()
	cloned_effect.source_asc = self
	_active_effects.append(cloned_effect)

	# تطبيق التعديلات الفورية أو منح الوسوم فوراً
	_apply_effect_payload(cloned_effect)
	effect_applied.emit(cloned_effect.effect_id)

func remove_effect(effect_id: String) -> void:
	var index_to_remove: int = -1
	for i in range(_active_effects.size()):
		if _active_effects[i].effect_id == effect_id:
			index_to_remove = i
			break
	
	if index_to_remove != -1:
		var eff: GameplayEffect = _active_effects[index_to_remove]
		_revert_effect_payload(eff)
		_active_effects.remove_at(index_to_remove)
		effect_removed.emit(effect_id)

func _apply_effect_payload(effect: GameplayEffect) -> void:
	for attr_name in effect.attribute_modifiers:
		var data: Array = effect.attribute_modifiers[attr_name]
		var amount: float = data[0] * float(effect.current_stacks)
		var is_mult: bool = data[1]
		if _attributes.has(attr_name):
			var attr: GameplayAttribute = _attributes[attr_name]
			attr.add_modifier("effect_" + effect.effect_id, amount, is_mult, effect.duration if effect.effect_type == GameplayEffect.EffectType.DURATION else -1.0)

	for tag in effect.granted_tags:
		add_tag(tag)
	for tag in effect.removed_tags:
		remove_tag(tag)

func _revert_effect_payload(effect: GameplayEffect) -> void:
	for attr_name in effect.attribute_modifiers:
		if _attributes.has(attr_name):
			var attr: GameplayAttribute = _attributes[attr_name]
			attr.remove_modifier("effect_" + effect.effect_id)

	for tag in effect.granted_tags:
		remove_tag(tag)

func add_tag(tag: String) -> void:
	if not _tags.has(tag):
		_tags[tag] = 0
	_tags[tag] += 1

func remove_tag(tag: String) -> void:
	if _tags.has(tag):
		_tags[tag] -= 1
		if _tags[tag] <= 0:
			_tags.erase(tag)

func has_tag(tag: String) -> bool:
	return _tags.has(tag) and _tags[tag] > 0

func _on_tick() -> void:
	var delta: float = tick_interval

	# تحديث السمات ومعدلاتها المؤقتة
	for attr_name in _attributes:
		var attr: GameplayAttribute = _attributes[attr_name]
		attr.update_modifiers(delta)

	# تحديث القدرات وقفل الأفعال والتبريد
	for ability_id in _abilities:
		var ability: Ability = _abilities[ability_id]
		ability.update_timers(delta)

	# تحديث التأثيرات الزمنية
	var expired_effects: Array[GameplayEffect] = []
	for eff in _active_effects:
		if eff.effect_type == GameplayEffect.EffectType.DURATION:
			eff.time_remaining -= delta
			if eff.time_remaining <= 0.0:
				expired_effects.append(eff)
		elif eff.effect_type == GameplayEffect.EffectType.INFINITE:
			pass

	if not expired_effects.is_empty():
		for eff in expired_effects:
			remove_effect(eff.effect_id)
