class_name Spring
extends RefCounted
## نابض مخمَّد (على طريقة Spring-It-On لدانيال هولدن): حركة لها وزن وتجاوز ثم استقرار.

var x := 0.0
var v := 0.0
var hz: float
var damp: float # 1 بلا ارتداد، أقل من 1 يرتد

func _init(frequency := 3.0, damping := 0.6) -> void:
	hz = frequency
	damp = damping

func step(target: float, dt: float) -> float:
	var w := TAU * hz
	var h := minf(dt, 0.05)
	v += (w * w * (target - x) - 2.0 * damp * w * v) * h
	x += v * h
	return x
