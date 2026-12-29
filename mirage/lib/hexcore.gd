class_name Hexcore
extends Node3D
## الزعيم الأخير «مُجَمِّع الطاقة السداسي»: يتحول على خمس مراحل من زاحفة مجنزرة إلى هيئة ماشية.

var ready_to_fight := false
var rig: BossRig
var _crawl: BossRig
var _core: StandardMaterial3D

func _ready() -> void:
	_core = Combat._mat(Color(1.0, 0.3, 0.08), 0.0, 0.4, 3.0)
	var plate := CylinderMesh.new()
	plate.top_radius = 3.6
	plate.bottom_radius = 4.0
	plate.height = 0.4
	plate.radial_segments = 6
	var base := MeshInstance3D.new()
	base.mesh = plate
	base.material_override = Combat._mat(Color(0.16, 0.13, 0.1), 0.85, 0.4)
	base.position.y = -1.0
	add_child(base)
	_crawl = BossRig.make("hexcrawler", 1.5)
	_crawl.position.y = -6.0
	add_child(_crawl)
	rig = BossRig.make("hex", 1.5)
	rig.visible = false
	add_child(rig)
	# 1: الصفيحة  2: الزاحفة تخرج  3: تنضغط  4: الهيئة الماشية تنهض  5: الاستقرار وضربة
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(base, "position:y", 0.2, 0.6)
	tw.tween_property(_crawl, "position:y", 0.3, 1.0)
	tw.tween_interval(0.7)
	tw.tween_property(_crawl, "scale", Vector3(1.25, 0.45, 1.25), 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_crawl.visible = false
		rig.visible = true
		rig.scale = Vector3(1.2, 0.4, 1.2)
		React.ring(self, global_position + Vector3.UP * 0.5, 9.0, Color(1.0, 0.45, 0.1, 0.95), 0.6))
	tw.tween_property(rig, "scale", Vector3.ONE, 0.8)
	tw.tween_callback(func():
		rig.strike()
		ready_to_fight = true)
