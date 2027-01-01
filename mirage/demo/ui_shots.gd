extends SceneTree
## صور الواجهة: التحميل، التنبيه، القائمة، اللعب، الخريطة، لوحة التحقيق.

func _init() -> void:
	_run()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("SHOT ", n)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	await process_frame
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	var waited := 0
	while m.get("mapui") == null and waited < 2000:
		await process_frame
		waited += 1
	var intro := Intro.new()
	if m.get("combat") != null:
		intro.hud = m.combat._hud
	root.add_child(intro)
	for step in [[1.3, "1_loading"], [3.8, "2_warning"], [6.0, "3_menu"]]:
		while intro._t < step[0]:
			await process_frame
		await _shot(step[1])
	intro._close()
	await _frames(60)
	await _shot("4_game")
	m.obj_open = true
	await _frames(8)
	await _shot("4c_objective")
	m.obj_open = false
	m.pad.set_open(true, m.ui)
	await _frames(20)
	await _shot("4b_radial")
	m.pad.set_open(false, m.ui)
	if m.get("mapui") != null:
		m.mapui.toggle()
		await _frames(40)
		await _frames(10)
		await _shot("5_map")
		m.mapui._show_tab(1)
		await _frames(10)
		await _shot("6_board")
		m.mapui._show_tab(2)
		await _frames(5)
		await _shot("6b_levels")
		m.mapui._show_tab(0)
		m.mapui.region = 1
		m.mapui.progress.coins = 2000
		m.mapui.progress.kills = 99
		m.mapui.progress.level = 9
		m.mapui._unlock()
		await _frames(12)
		await _shot("6c_unlock")
	if m.mapui != null:
		m.mapui.toggle()
	var st: Stealth = m.find_children("*", "Stealth", true, false).pop_front()
	if st != null:
		st._talk.visible = false
		var cam2 := Camera3D.new()
		m.add_child(cam2)
		cam2.current = true
		for i in 4:
			var at: Vector3 = st.spots[i][1]
			cam2.look_at_from_position(at + Vector3(5.5, 3.2, 5.5), at + Vector3.UP)
			await _frames(8)
			await _shot("10_spot_" + str(st.spots[i][0]))
		st.dialog("الختم الذي تبحث عنه لم يخرج من الميناء… خرج من دفاترهم.", [["واجهه بوثيقة الدليل", Callable()], ["اسأله عن قاع المحيط", Callable()], ["اخرج دون إثارة ضجة", Callable()]])
		await _frames(25)
		await _shot("10b_dialog")
		st._talk.visible = false
		var c0: Node3D = st.cases.sites[0]["desk"]
		cam2.look_at_from_position(c0.position + Vector3(3.5, 2.6, 3.5), c0.position + Vector3.UP)
		await _frames(8)
		await _shot("11_case")
		st.cases._hit = [0, 0]
		st.cases.use()
		await _frames(5)
		await _shot("12_clue")
		st._talk.visible = false
		cam2.queue_free()
	var me: Node3D = m.pl
	var eye := Camera3D.new()
	m.add_child(eye)
	eye.current = true
	eye.fov = 50.0
	for side: float in [1.0, -1.0]:
		eye.look_at_from_position(me.global_position + me.global_basis * Vector3(1.4 * side, 1.2, 3.0 * side), me.global_position + Vector3.UP * 0.9)
		await _frames(10)
		await _shot("13_hero%d" % int(side + 1))
	(m.mech as MechRig).strike()
	await _frames(3)
	await _shot("14_strike")
	for i in 3000: # أقرب ماء
		var p := Vector2(me.global_position.x, me.global_position.z) + Vector2.from_angle(i * 2.4) * (i * 0.15)
		if BiomeWorld.h_at(p.x, p.y) < BiomeWorld.WL - 0.8:
			var to := Vector3(p.x, BiomeWorld.WL, p.y)
			var back := (Vector3(me.global_position.x, to.y, me.global_position.z) - to).normalized()
			eye.look_at_from_position(to + back * 14.0 + Vector3.UP * 4.0, to)
			await _frames(12)
			await _shot("15_water")
			break
	eye.queue_free()
	var look := Camera3D.new()
	m.add_child(look)
	for u: Dictionary in m.combat.units.duplicate():
		if u["kind"] == "boss" and u.get("model", "") in ["turret", "drill", "resonator", "hex"]:
			var b := u["n"] as Node3D
			look.global_position = b.position + Vector3(6, 4.5, 11)
			look.look_at(b.position + Vector3.UP * 2.8)
			look.current = true
			await _frames(30)
			await _shot("16_" + str(u["model"]))
	look.queue_free()
	var tr: Node = m.find_child("Training", true, false)
	if tr != null:
		var cam := Camera3D.new()
		m.add_child(cam)
		var seen := {}
		for p: Node3D in tr.get_children():
			var kind := "climb" if p.name.begins_with("climb") else ("valve" if p.name.begins_with("valve") else ("ring" if p.name.begins_with("grapple") else ""))
			if kind == "" or seen.has(kind):
				continue
			seen[kind] = true
			var aim := p.global_position + Vector3.UP * (2.5 if kind == "climb" else 0.6)
			cam.global_position = aim + (p.global_basis.z.normalized() * (7.0 if kind == "climb" else 3.5)) + Vector3.UP * 0.8
			cam.look_at(aim)
			cam.current = true
			await _frames(20)
			await _shot("7_" + kind)
		print("TRAINING ", tr.get_child_count(), " ", seen.keys())
	var cp: Node = m.find_child("Compound", true, false)
	if cp != null and not cp.spots.is_empty():
		var view := Camera3D.new()
		m.add_child(view)
		for off: Array in [["8_block", Vector3(-19, 11, 17)], ["9_alley", Vector3(0.3, 2.2, 15)]]:
			view.global_position = cp.spots[0] + off[1]
			view.look_at(cp.spots[0] + Vector3(0, 3.0, 0))
			view.current = true
			await _frames(20)
			await _shot(off[0])
	await _stress(m)
	quit()

# لعب آلي: يكشف أخطاء التشغيل وأثقل إطارات المعالج في كل حركة
func _stress(m: Node) -> void:
	for c in m.get_children():
		if c is Camera3D and c != m.cam:
			c.queue_free()
	m.cam.current = true
	var acts := ["walk", "sprint", "jump", "slash", "dash", "fire", "transform", "climb", "fight"]
	for act: String in acts:
		var worst := 0.0
		var total := 0.0
		print("STRESS ", act)
		if act == "climb" and not m.climb_pts.is_empty():
			m.pl.global_position = (m.climb_pts[0] as Vector3) + Vector3(1.2, -1.5, 0)
		if act == "fight" and not m.combat.units.is_empty():
			var at: Vector3 = (m.combat.units[0]["n"] as Node3D).position
			m.pl.global_position = at + Vector3(3, 1, 0)
		for i in 120:
			m.in_vec = Vector2(0, 1.0 if act != "walk" else 0.5)
			if act == "jump" and i % 30 == 0:
				m.jump_q = true
			if act in ["slash", "fight"] and i % 14 == 0:
				m._slash()
			if act == "dash" and i % 60 == 0:
				m._dash()
			if act == "fire" and i % 12 == 0:
				m.combat.fire(m.pl.global_position, m._face())
			if act == "transform" and i % 55 == 0:
				(m.mech as MechRig).toggle()
			await physics_frame
			var ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			total += ms
			worst = maxf(worst, ms)
		print("STRESS %s physics_ms avg=%.2f worst=%.2f nodes=%d" % [act, total / 120.0, worst, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	m.in_vec = Vector2.ZERO
