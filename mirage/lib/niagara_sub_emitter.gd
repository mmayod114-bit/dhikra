class_name NiagaraSubEmitterManager
extends Node

## Unreal Niagara VFX Modular Sub-Emitter equivalent for Redot 4.5.
## Controls pooled multi-stage particle bursts (primary impact + secondary dust puffs
## + mechanical spark sprays) without runtime node instantiation or Mobile frame drops.

enum EffectType {
	IMPACT_SPARK_DUST,
	EXPLOSION_DEBRIS,
	MECH_FOOTSTEP_DUST,
	ELECTRICAL_SHORT
}

@export var max_pooled_emitters: int = 16

class PooledParticleChain:
	var primary_emitter: GPUParticles3D
	var secondary_emitter: GPUParticles3D
	var active: bool = false
	var age: float = 0.0
	var max_lifetime: float = 1.5

var _pool: Array[PooledParticleChain] = []

func _ready() -> void:
	name = "NiagaraSubEmitterManager"
	_init_pool()

func _init_pool() -> void:
	for i in range(max_pooled_emitters):
		var chain := PooledParticleChain.new()
		
		# Create primary GPU particle emitter
		chain.primary_emitter = GPUParticles3D.new()
		chain.primary_emitter.emitting = false
		chain.primary_emitter.one_shot = true
		chain.primary_emitter.amount = 24
		chain.primary_emitter.lifetime = 0.8
		chain.primary_emitter.explosiveness = 0.9
		add_child(chain.primary_emitter)

		# Create secondary sub-emitter for dust/sparks
		chain.secondary_emitter = GPUParticles3D.new()
		chain.secondary_emitter.emitting = false
		chain.secondary_emitter.one_shot = true
		chain.secondary_emitter.amount = 16
		chain.secondary_emitter.lifetime = 1.2
		chain.secondary_emitter.explosiveness = 0.7
		add_child(chain.secondary_emitter)

		_pool.append(chain)

func _process(delta: float) -> void:
	for chain in _pool:
		if chain.active:
			chain.age += delta
			if chain.age >= chain.max_lifetime:
				chain.active = false
				chain.primary_emitter.emitting = false
				chain.secondary_emitter.emitting = false

func trigger_burst(pos: Vector3, normal: Vector3, type: EffectType = EffectType.IMPACT_SPARK_DUST) -> void:
	var chain: PooledParticleChain = _get_available_chain()
	if not chain:
		return

	chain.active = true
	chain.age = 0.0

	var xform := Transform3D(Basis(), pos)
	chain.primary_emitter.global_transform = xform
	chain.secondary_emitter.global_transform = xform

	# Adjust particle properties based on effect type
	match type:
		EffectType.IMPACT_SPARK_DUST:
			chain.primary_emitter.amount = 24
			chain.secondary_emitter.amount = 16
			chain.max_lifetime = 1.2
		EffectType.MECH_FOOTSTEP_DUST:
			chain.primary_emitter.amount = 12
			chain.secondary_emitter.amount = 8
			chain.max_lifetime = 0.8
		EffectType.EXPLOSION_DEBRIS:
			chain.primary_emitter.amount = 48
			chain.secondary_emitter.amount = 32
			chain.max_lifetime = 2.0
		EffectType.ELECTRICAL_SHORT:
			chain.primary_emitter.amount = 30
			chain.secondary_emitter.amount = 20
			chain.max_lifetime = 1.0

	chain.primary_emitter.restart()
	chain.secondary_emitter.restart()

func _get_available_chain() -> PooledParticleChain:
	for chain in _pool:
		if not chain.active:
			return chain
	# Reuse oldest if pool is fully active
	return _pool[0]
