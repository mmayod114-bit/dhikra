extends CharacterBody3D
class_name Actor
# مقاتل: لاعب أو آلي. لا دماء؛ عند الإصابة الكاملة يُعطَّل ويسقط.

var team := 0
var hp := 100.0
var alive := true
var is_player := false
var g: Node
var role := "A"
var path: Array = []
var goal := Vector3.ZERO
var goal_t := 0.0
var think_t := 0.0
var target: Actor = null
var react_t := 0.0
var shoot_cd := 0.0
var act_t := 0.0
var body_mesh: MeshInstance3D
var speed := 4.4
var nm := ""

func setup(t: int, game: Node, player: bool) -> void:
	team = t
	g = game
	is_player = player
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	if not player:
		var col := Color(0.95, 0.55, 0.2) if team == 0 else Color(0.2, 0.7, 0.8)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = col
		body_mesh = MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.33
		cm.height = 1.5
		body_mesh.mesh = cm
		body_mesh.material_override = mt
		body_mesh.position.y = 0.8
		add_child(body_mesh)
		var head := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.2
		sm.height = 0.4
		head.mesh = sm
		var hm := StandardMaterial3D.new()
		hm.albedo_color = col.lightened(0.35)
		head.material_override = hm
		head.position.y = 1.62
		add_child(head)
		var gun := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 0.1, 0.55)
		gun.mesh = bm
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.12, 0.12, 0.14)
		gun.material_override = gm
		gun.position = Vector3(0.28, 1.05, -0.35)
		add_child(gun)

func eye() -> Vector3:
	return global_position + Vector3(0, 1.55, 0)

func chest() -> Vector3:
	return global_position + Vector3(0, 1.1, 0)

func reset_round(pos: Vector3, hp0 := 100.0) -> void:
	alive = true
	hp = hp0
	global_position = pos
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	collision_layer = 2
	path = []
	target = null
	act_t = 0.0
	goal_t = 0.0
	if body_mesh:
		visible = true

func hurt(dmg: float, from: Actor) -> void:
	if not alive:
		return
	hp -= dmg
	if is_player:
		g.hud_hit()
	if hp <= 0.0:
		die(from)

func die(from: Actor) -> void:
	alive = false
	collision_layer = 0
	if not is_player:
		var tw := create_tween()
		tw.tween_property(self, "rotation:x", -PI / 2.0, 0.4)
	g.on_death(self, from)

func _physics_process(dt: float) -> void:
	if is_player or not alive or g.state == 0:
		return
	shoot_cd -= dt
	think_t -= dt
	goal_t -= dt
	if think_t <= 0.0:
		think_t = 0.25
		_think()
	var dir := Vector3.ZERO
	if target != null and is_instance_valid(target) and target.alive:
		var to: Vector3 = target.global_position - global_position
		rotation.y = atan2(-to.x, -to.z)
		react_t -= dt
		if react_t <= 0.0 and shoot_cd <= 0.0:
			shoot_cd = 0.3 + randf() * 0.15
			var d := to.length()
			g.shoot(self, target, d)
	else:
		dir = _follow(dt)
	velocity = dir * speed
	move_and_slide()
	position.y = 0.0

func _follow(_dt: float) -> Vector3:
	while path.size() > 0:
		var p: Vector3 = path[0]
		if Vector2(p.x - global_position.x, p.z - global_position.z).length() < 0.45:
			path.pop_front()
		else:
			break
	if path.size() == 0:
		return Vector3.ZERO
	var q: Vector3 = path[0]
	var v := Vector3(q.x - global_position.x, 0, q.z - global_position.z).normalized()
	rotation.y = atan2(-v.x, -v.z)
	return v

func _set_goal(p: Vector3) -> void:
	goal = p
	path = g.find_path(global_position, p)

func _think() -> void:
	# أقرب خصم ظاهر
	var best: Actor = null
	var bd := 26.0
	for a in g.actors:
		var e: Actor = a
		if e.team == team or not e.alive:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < bd and g.los(eye(), e.chest(), self):
			bd = d
			best = e
	if best != null:
		if target != best:
			react_t = 0.4 + randf() * 0.25
		target = best
		act_t = 0.0
		return
	target = null
	var near_goal := Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 1.6
	if team == 0:
		if not g.planted:
			var sp: Vector3 = g.site_pos(role)
			if goal_t <= 0.0 and path.size() == 0 and not near_goal:
				_set_goal(sp + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)))
				goal_t = 3.0
			if Vector2(sp.x - global_position.x, sp.z - global_position.z).length() < 3.0:
				act_t += 0.25
				if act_t >= 4.0:
					g.plant(self)
		else:
			if goal_t <= 0.0:
				var bp: Vector3 = g.bomb_pos
				_set_goal(bp + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
				goal_t = 6.0
	else:
		if not g.planted:
			if goal_t <= 0.0:
				var sp2: Vector3 = g.site_pos(role)
				_set_goal(sp2 + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
				goal_t = 7.0
		else:
			var bp2: Vector3 = g.bomb_pos
			if goal_t <= 0.0 and Vector2(bp2.x - global_position.x, bp2.z - global_position.z).length() > 1.8:
				_set_goal(bp2 + Vector3(1.0, 0, 0))
				goal_t = 2.0
			if Vector2(bp2.x - global_position.x, bp2.z - global_position.z).length() < 2.2:
				act_t += 0.25
				if act_t >= 5.0:
					g.defuse(self)
