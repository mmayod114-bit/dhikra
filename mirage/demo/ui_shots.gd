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
	m.pad.set_open(true, m.ui)
	await _frames(20)
	await _shot("4b_radial")
	m.pad.set_open(false, m.ui)
	if m.get("mapui") != null:
		m.mapui.toggle()
		await _frames(40)
		await _frames(10)
		await _shot("5_map")
		m.mapui._web.visible = true
		m.mapui._map.visible = false
		m.mapui._web.queue_redraw()
		await _frames(10)
		await _shot("6_board")
	quit()
