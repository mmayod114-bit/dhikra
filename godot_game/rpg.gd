extends Node
# نظام التقدّم (RPG): مستوى وخبرة ومهارات، مهام جانبية، خريطة كبرى باللمس، خريطة مصغّرة
var m: Node
var xp := 0
var lvl := 1
var pts := 0
var skills := {"spd": 0, "jmp": 0, "hook": 0, "lamp": 0}
var skin := 0
var shake := 0.0
var punch := 0.0
var combo := 0
var combo_t := 0.0
var grade: ColorRect
var combo_l: Label
var flash: ColorRect
var press := 100.0
var press_max := 100.0
var ink_got: Array = []
var ink_nodes: Array = []
var pads: Array = []
var pad_cd := 0.0
var last_safe := Vector3(0, 1.3, -6)
var press_bar: ColorRect
var press_bg: ColorRect
var press_l: Label
var marks_got: Array = []
var mark_nodes: Array = []
var season_t := 0.0
var season_hi := false
var card_layer: CanvasLayer
var jr_layer: CanvasLayer
var hazards: Array = []
var hz_cd := 0.0
var pulse_cd := 0.0
var pulse_btn: Button
var sq_done: Array = []
var disc: Array = []
var prev_done: Array = []
var sq_active := -1
var sq_step := 0
var sq_t := 0.0
var sq_cool := 0.0
var sq_marks: Array = []
var ring: Node3D
var ring2: Node3D
var hud: Label
var bar: ColorRect
var barbg: ColorRect
var sql: Label
var mini: Control
var toast: Label
var toast_t := 0.0
var map_layer: CanvasLayer
var sk_layer: CanvasLayer
var map_c := Vector2(130, -215)
var map_z := 0.9
var map_sel := -1
var map_info: Control
var ui_theme: Theme
var rest: Node
var rest_saved: Array = []

const SK_NAMES := {"spd": "السرعة", "jmp": "القفز", "hook": "مدى الخطاف", "lamp": "ضوء القنديل"}
const SQ := [
	{"id": "street_race", "name": "سباق الشارع الكبير", "start": Vector3(0, 0, -148), "rings": [Vector3(0, 1.3, -162), Vector3(0, 1.3, -175), Vector3(0, 1.3, -188), Vector3(0, 1.3, -201), Vector3(0, 1.3, -214), Vector3(0, 1.3, -227)], "time": 24.0, "xp": 60},
	{"id": "street_zig", "name": "التعرّج بين المكابس", "start": Vector3(0, 0, -150), "rings": [Vector3(7, 1.3, -160), Vector3(-7, 1.3, -170), Vector3(7, 1.3, -180), Vector3(-7, 1.3, -190), Vector3(7, 1.3, -200), Vector3(-7, 1.3, -210), Vector3(0, 1.3, -222)], "time": 30.0, "xp": 70},
	{"id": "street_jump", "name": "قفزات الأضواء", "start": Vector3(-10, 0, -156), "rings": [Vector3(-6, 2.1, -164), Vector3(6, 2.1, -176), Vector3(-6, 2.1, -188), Vector3(6, 2.1, -200), Vector3(-6, 2.1, -212)], "time": 38.0, "xp": 90},
	{"id": "hall_loop", "name": "جولة قاعة الوراقين", "start": Vector3(0, 0, -6), "rings": [Vector3(9, 1.3, -14), Vector3(9, 1.3, -30), Vector3(-9, 1.3, -30), Vector3(-9, 1.3, -14), Vector3(0, 1.3, -22)], "time": 42.0, "xp": 50},
	{"id": "up_tour", "name": "طواف الساحة العليا", "start": Vector3(0, 14.2, -272), "rings": [Vector3(10, 15.4, -280), Vector3(10, 15.4, -300), Vector3(-10, 15.4, -300), Vector3(-10, 15.4, -280), Vector3(0, 15.4, -290)], "time": 40.0, "xp": 80},
	{"id": "up_race", "name": "سباق المدينة العليا", "start": Vector3(0, 14.2, -274), "rings": [Vector3(0, 15.4, -284), Vector3(0, 15.4, -296), Vector3(0, 15.4, -308), Vector3(0, 15.4, -318)], "time": 20.0, "xp": 70},
	{"id": "up_jump", "name": "قفزة الأسطح", "start": Vector3(-12, 14.2, -276), "rings": [Vector3(-6, 16.3, -284), Vector3(6, 16.3, -294), Vector3(-6, 16.3, -304)], "time": 30.0, "xp": 90},
	{"id": "gear_run", "name": "عدو التروس الكبرى", "start": Vector3(0, 0, -152), "rings": [Vector3(-8, 4.5, -164), Vector3(8, 4.5, -178), Vector3(-8, 4.5, -192), Vector3(8, 4.5, -206), Vector3(0, 4.5, -220)], "time": 34.0, "xp": 110},
	{"id": "pipe_run", "name": "ممر الأنابيب", "start": Vector3(-14, 14.2, -276), "rings": [Vector3(-8, 15.4, -284), Vector3(-2, 17.0, -292), Vector3(4, 15.4, -300), Vector3(10, 17.0, -308), Vector3(4, 15.4, -316)], "time": 30.0, "xp": 100},
	{"id": "plaza_circle", "name": "دوّامة الساحة", "start": Vector3(10, 14.2, -290), "rings": [Vector3(7.1, 15.4, -282.9), Vector3(0.0, 15.4, -280.0), Vector3(-7.1, 15.4, -282.9), Vector3(-10.0, 15.4, -290.0), Vector3(-7.1, 15.4, -297.1), Vector3(-0.0, 15.4, -300.0), Vector3(7.1, 15.4, -297.1), Vector3(10, 15.4, -290)], "time": 36.0, "xp": 120},
	{"id": "hall_zig", "name": "تعرّج الوراقين", "start": Vector3(0, 0, -8), "rings": [Vector3(-6, 1.3, -14), Vector3(6, 1.3, -20), Vector3(-6, 1.3, -26), Vector3(6, 1.3, -32), Vector3(-6, 1.3, -38), Vector3(0, 1.3, -44)], "time": 28.0, "xp": 60},
	{"id": "street_sprint", "name": "عدو الشارع الأخير", "start": Vector3(0, 0, -150), "rings": [Vector3(0, 1.3, -170), Vector3(0, 1.3, -195), Vector3(0, 1.3, -220), Vector3(0, 1.3, -232)], "time": 14.0, "xp": 130},
	{"id": "machine_arena", "name": "ساحة الآلات", "start": Vector3(0, 0, -98), "rings": [Vector3(0, 1.3, -106), Vector3(0, 1.3, -113), Vector3(0, 1.3, -120), Vector3(0, 1.3, -127), Vector3(0, 1.3, -134)], "time": 45.0, "xp": 150},
	{"id": "disc_fort", "name": "اكتشاف حصن الأصول", "start": Vector3(-40, 14.2, -312), "rings": [Vector3(-60, 15.4, -312)], "time": 0.0, "xp": 40},
	{"id": "disc_falaj", "name": "اكتشاف قاعة الأفلاج", "start": Vector3(40, 14.2, -312), "rings": [Vector3(60, 15.4, -312)], "time": 0.0, "xp": 40},
	{"id": "disc_mir", "name": "اكتشاف محطة المرايا", "start": Vector3(112, 14.2, -338), "rings": [Vector3(112, 15.4, -362)], "time": 0.0, "xp": 40},
	{"id": "disc_plates", "name": "اكتشاف جبال الصمت", "start": Vector3(130, 14.2, -390), "rings": [Vector3(150, 15.4, -390)], "time": 0.0, "xp": 40},
	{"id": "disc_lib", "name": "اكتشاف مكتبة الحكمة", "start": Vector3(222, 14.2, -390), "rings": [Vector3(240, 15.4, -390)], "time": 0.0, "xp": 40},
]
const RECTS := [
	[-15.0, 8.0, 15.0, -48.0, "قاعة الوراقين", Color(0.55, 0.4, 0.2)],
	[-17.0, -48.0, 17.0, -236.0, "الشارع الكبير", Color(0.45, 0.45, 0.5)],
	[-46.0, -236.0, 46.0, -343.0, "المدينة العليا", Color(0.5, 0.45, 0.3)],
	[-16.0, -324.0, 16.0, -353.0, "المسجد", Color(0.2, 0.5, 0.35)],
	[-136.0, -281.5, -46.0, -342.5, "حصن الأصول", Color(0.5, 0.35, 0.3)],
	[46.0, -281.5, 136.0, -342.5, "قاعة الأفلاج", Color(0.25, 0.5, 0.55)],
	[46.0, -343.0, 136.0, -434.0, "محطة المرايا", Color(0.6, 0.55, 0.3)],
	[137.0, -343.0, 227.0, -434.0, "جبال الصمت", Color(0.45, 0.4, 0.45)],
	[228.0, -343.0, 318.0, -434.0, "مكتبة الحكمة", Color(0.4, 0.3, 0.5)],
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	from_dict(m.rpg_saved)
	var par: Node = m.quest.get_parent()
	hud = Label.new()
	hud.add_theme_font_override("font", Gov.font)
	hud.add_theme_font_size_override("font_size", 17)
	hud.add_theme_color_override("font_color", Color(0.9, 0.95, 0.85))
	hud.position = Vector2(14, 49)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	par.add_child(hud)
	barbg = ColorRect.new()
	barbg.color = Color(0, 0, 0, 0.5)
	barbg.size = Vector2(300, 5)
	barbg.position = Vector2(14, 76)
	par.add_child(barbg)
	bar = ColorRect.new()
	bar.color = Color(0.95, 0.78, 0.35)
	bar.size = Vector2(0, 5)
	bar.position = Vector2(14, 76)
	par.add_child(bar)
	m.quest.position.y = 86.0
	sql = Label.new()
	sql.add_theme_font_override("font", Gov.font)
	sql.add_theme_font_size_override("font_size", 22)
	sql.add_theme_color_override("font_color", Color(0.7, 0.95, 1.0))
	sql.visible = false
	sql.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.panel_style(sql, Color(0.4, 0.8, 1.0))
	par.add_child(sql)
	toast = Label.new()
	toast.add_theme_font_override("font", Gov.font)
	toast.add_theme_font_size_override("font_size", 34)
	toast.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	toast.add_theme_constant_override("outline_size", 8)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.custom_minimum_size = Vector2(700, 0)
	toast.modulate.a = 0.0
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	par.add_child(toast)
	mini = Control.new()
	mini.size = Vector2(150, 150)
	mini.mouse_filter = Control.MOUSE_FILTER_STOP
	mini.draw.connect(func(): _mini_draw())
	mini.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			open_map())
	par.add_child(mini)
	_build_theme()
	rest = load("res://restore.gd").new()
	rest.done = rest_saved.duplicate()
	add_child(rest)
	rest.setup(self)
	var up: Node = get_tree().root.get_node_or_null("Updater")
	if up != null:
		up.m = m
	_style_menu()
	_build_marks()
	_build_juice(par)
	_build_world(par)
	pulse_btn = Button.new()
	pulse_btn.text = "نبضة"
	pulse_btn.add_theme_font_override("font", Gov.font)
	pulse_btn.add_theme_font_size_override("font_size", 22)
	pulse_btn.custom_minimum_size = Vector2(96, 96)
	pulse_btn.position = Vector2(16, m.get_viewport().get_visible_rect().size.y - 175.0)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.1, 0.08, 0.05, 0.8)
	psb.border_color = Color(0.5, 0.85, 1.0)
	psb.set_border_width_all(3)
	psb.set_corner_radius_all(48)
	pulse_btn.add_theme_stylebox_override("normal", psb)
	pulse_btn.add_theme_stylebox_override("pressed", psb)
	pulse_btn.add_theme_stylebox_override("disabled", psb)
	pulse_btn.pressed.connect(fire_pulse)
	par.add_child(pulse_btn)
	apply_skills()
	apply_skin()
	_refresh_hud()
	if "--uishots" in OS.get_cmdline_user_args():
		_ui_shots()

func _sb(bg: Color, border: Color, bw: int, rad: int, mx := 14, my := 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	return sb

func _build_theme() -> void:
	var th := Theme.new()
	th.default_font = Gov.font
	var brass := Color(0.82, 0.62, 0.3)
	th.set_stylebox("normal", "Button", _sb(Color(0.15, 0.1, 0.055, 0.96), brass, 2, 10))
	th.set_stylebox("hover", "Button", _sb(Color(0.24, 0.16, 0.08, 0.98), Color(1.0, 0.82, 0.45), 2, 10))
	th.set_stylebox("pressed", "Button", _sb(Color(0.08, 0.055, 0.03, 1.0), Color(1.0, 0.9, 0.6), 3, 10))
	th.set_stylebox("disabled", "Button", _sb(Color(0.1, 0.09, 0.08, 0.85), Color(0.4, 0.36, 0.3), 2, 10))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color(0.97, 0.9, 0.72))
	th.set_color("font_hover_color", "Button", Color(1, 1, 1))
	th.set_color("font_disabled_color", "Button", Color(0.55, 0.5, 0.42))
	th.set_stylebox("panel", "PanelContainer", _sb(Color(0.065, 0.047, 0.032, 0.98), brass, 3, 16, 18, 14))
	th.set_constant("separation", "VBoxContainer", 8)
	ui_theme = th
	m.get_tree().root.theme = th
	m.menu_panel.theme = th
	m.menu_panel.z_index = 60

func _frame(bg: Control) -> void:
	var f := Panel.new()
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.offset_left = 8
	f.offset_top = 8
	f.offset_right = -8
	f.offset_bottom = -8
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_stylebox_override("panel", _sb(Color(0, 0, 0, 0), Color(0.82, 0.62, 0.3), 3, 14, 0, 0))
	bg.add_child(f)
	var f2 := Panel.new()
	f2.set_anchors_preset(Control.PRESET_FULL_RECT)
	f2.offset_left = 16
	f2.offset_top = 16
	f2.offset_right = -16
	f2.offset_bottom = -16
	f2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f2.add_theme_stylebox_override("panel", _sb(Color(0, 0, 0, 0), Color(0.5, 0.36, 0.17), 1, 10, 0, 0))
	bg.add_child(f2)

func _style_menu() -> void:
	var mp: PanelContainer = m.menu_panel
	mp.offset_left = -300
	mp.offset_right = 300
	mp.offset_top = -200
	mp.offset_bottom = 200
	var vb: Control = mp.get_child(0)
	mp.remove_child(vb)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mp.add_child(sc)
	sc.add_child(vb)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ch in vb.get_children():
		if ch is Button:
			(ch as Button).custom_minimum_size = Vector2(0, 46)

func _ui_shots() -> void:
	await get_tree().create_timer(2.0).timeout
	var steps := [["map", open_map], ["menu", func(): close_map(); m.menu_panel.visible = true], ["journal", func(): m.menu_panel.visible = false; open_journal()], ["skills", func(): jr_layer.queue_free(); jr_layer = null; open_skills()]]
	for st in steps:
		st[1].call()
		await get_tree().create_timer(0.8).timeout
		m.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/ui_%s.png" % st[0]))
	get_tree().quit()

func _build_juice(par: Node) -> void:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float pulse = 0.0;\nvoid fragment(){ vec2 u = UV - 0.5; float v = smoothstep(0.35, 0.95, length(u) * 1.25); vec3 tint = vec3(1.0, 0.72, 0.4); COLOR = vec4(mix(vec3(0.02,0.01,0.0), tint, pulse), v * 0.5 + pulse * 0.12); }"
	var gm := ShaderMaterial.new()
	gm.shader = sh
	grade = ColorRect.new()
	grade.material = gm
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	par.add_child(grade)
	par.move_child(grade, 0)
	flash = ColorRect.new()
	flash.color = Color(1, 0.9, 0.55, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	par.add_child(flash)
	combo_l = Label.new()
	combo_l.add_theme_font_override("font", Gov.font)
	combo_l.add_theme_font_size_override("font_size", 46)
	combo_l.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	combo_l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	combo_l.add_theme_constant_override("outline_size", 8)
	combo_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_l.modulate.a = 0.0
	par.add_child(combo_l)

func _build_world(par: Node) -> void:
	press_bg = ColorRect.new()
	press_bg.color = Color(0, 0, 0, 0.5)
	press_bg.size = Vector2(300, 9)
	press_bg.position = Vector2(14, 82)
	par.add_child(press_bg)
	press_bar = ColorRect.new()
	press_bar.color = Color(0.45, 0.85, 1.0)
	press_bar.size = Vector2(300, 9)
	press_bar.position = Vector2(14, 82)
	par.add_child(press_bar)
	press_l = Label.new()
	press_l.add_theme_font_override("font", Gov.font)
	press_l.add_theme_font_size_override("font_size", 14)
	press_l.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	press_l.position = Vector2(14, 90)
	press_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	par.add_child(press_l)
	m.quest.position.y = 112.0
	m.mlbl.position.y = 250.0
	var ink_pts: Array = []
	for i in 14:
		ink_pts.append(Vector3(-9.0 if i % 2 == 0 else 9.0, 1.1, -62.0 - 12.0 * float(i)))
	for i in 8:
		ink_pts.append(Vector3(-8.0 + 16.0 * float(i % 2), 15.3, -262.0 - 8.0 * float(i)))
	ink_pts += [Vector3(-12, 1.1, -20), Vector3(12, 1.1, -34), Vector3(-6, 1.1, -12), Vector3(-60, 15.3, -312), Vector3(60, 15.3, -312), Vector3(112, 15.3, -380)]
	var im := StandardMaterial3D.new()
	im.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	im.albedo_color = Color(0.5, 0.9, 1.0)
	for i in ink_pts.size():
		var n := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		sm.radial_segments = 12
		sm.rings = 6
		n.mesh = sm
		n.material_override = im
		n.position = ink_pts[i]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = not ink_got.has(i)
		m.add_child(n)
		ink_nodes.append(n)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_color = Color(1.0, 0.7, 0.3)
	for i in 8:
		var pd := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 0.08
		pd.mesh = cm
		pd.material_override = pm.duplicate()
		pd.position = Vector3(0.0 if i % 2 == 0 else (-4.0 if i % 4 == 1 else 4.0), 0.06, -72.0 - 19.0 * float(i))
		m.add_child(pd)
		pads.append(pd)

const MARKS := [Vector3(-14.2, 1.6, -30), Vector3(14.2, 1.6, -44), Vector3(-16.4, 1.6, -100), Vector3(16.4, 1.6, -128), Vector3(-16.4, 1.6, -158), Vector3(16.4, 1.6, -190), Vector3(-16.4, 1.6, -224), Vector3(-44, 15.6, -300), Vector3(44, 15.6, -318), Vector3(136, 15.6, -380)]

func _build_marks_plaques() -> void:
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(0.95, 0.7, 0.3)
	for i in MARKS.size():
		var n := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.5, 0.06)
		n.mesh = bm
		n.material_override = mm
		n.position = MARKS[i]
		n.rotation.z = PI / 4.0
		n.visible = not marks_got.has(i)
		m.add_child(n)
		mark_nodes.append(n)

func _skin_col() -> Color:
	return SKINS[skin][2]

func _build_hazards() -> void:
	var specs := [[-108.0, 1.4, "arm"], [-120.0, -1.9, "arm"], [-113.0, 3.5, "bar"], [-127.0, 4.2, "bar"]]
	for sp in specs:
		var n := MeshInstance3D.new()
		var mt := StandardMaterial3D.new()
		mt.albedo_color = _skin_col().darkened(0.25)
		mt.metallic = 0.8
		mt.roughness = 0.35
		mt.emission_enabled = true
		mt.emission = _skin_col()
		mt.emission_energy_multiplier = 0.35
		var bm := BoxMesh.new()
		if sp[2] == "arm":
			bm.size = Vector3(12.0, 0.4, 0.5)
		else:
			bm.size = Vector3(4.0, 1.4, 0.5)
		bm.material = mt
		n.mesh = bm
		n.position = Vector3(0.0, 1.0 if sp[2] == "arm" else 0.7, sp[0])
		m.add_child(n)
		hazards.append({"ph": 0.0, "fz": 0.0, "n": n, "z": sp[0], "v": sp[1], "k": sp[2], "mt": mt})
		if sp[2] == "arm":
			var hub := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.5
			cm.bottom_radius = 0.5
			cm.height = 2.0
			cm.material = mt
			hub.mesh = cm
			hub.position = Vector3(0.0, 1.0, sp[0])
			m.add_child(hub)

func fire_pulse() -> void:
	if pulse_cd > 0.0 or press < 9.0 or Gov.is_locked():
		return
	var p: CharacterBody3D = m.player
	if p.in_sacred(p.global_position):
		say("لا يُستعمل هنا احترامًا للمكان")
		return
	pulse_cd = 2.5
	press -= 8.0
	var from: Vector3 = p.cam.global_position
	var dirv: Vector3 = -p.cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dirv * 30.0)
	q.exclude = [p.get_rid()]
	var r := p.get_world_3d().direct_space_state.intersect_ray(q)
	var endp: Vector3 = r.position if not r.is_empty() else from + dirv * 30.0
	for i in 10:
		burst(from + dirv * (3.0 + 2.6 * float(i)) + Vector3(0, -0.3, 0), _skin_col(), 4)
	burst(endp, Color(1, 0.9, 0.6), 30)
	hit(0.3, _skin_col())
	m.sfx("pump", Vector3.INF, -2.0)
	var froze := 0
	for h in hazards:
		var n: MeshInstance3D = h["n"]
		var rel: Vector3 = n.global_position - from
		var along := rel.dot(dirv)
		if along > 0.0 and along < 31.0 and (rel - dirv * along).length() < 4.5:
			h["fz"] = 7.0
			froze += 1
	if froze > 0:
		say("نبضة البخار عطّلت الآلات 7 ثوانٍ")

func _hazards(dt: float) -> void:
	pulse_cd = maxf(pulse_cd - dt, 0.0)
	if pulse_btn != null:
		pulse_btn.disabled = pulse_cd > 0.0
		pulse_btn.text = "نبضة" if pulse_cd <= 0.0 else str(int(ceil(pulse_cd)))
	if hazards.is_empty():
		_build_hazards()
	var t := Time.get_ticks_msec() / 1000.0
	var pp: Vector3 = m.player.global_position
	hz_cd = maxf(hz_cd - dt, 0.0)
	var active: bool = sq_active >= 0 and str(SQ[sq_active]["id"]) == "machine_arena"
	for h in hazards:
		var n: MeshInstance3D = h["n"]
		(h["mt"] as StandardMaterial3D).albedo_color = _skin_col().darkened(0.25)
		(h["mt"] as StandardMaterial3D).emission = _skin_col()
		var hit_it := false
		h["fz"] = maxf(float(h["fz"]) - dt, 0.0)
		if float(h["fz"]) <= 0.0:
			h["ph"] = float(h["ph"]) + dt
		var tt: float = float(h["ph"])
		(h["mt"] as StandardMaterial3D).emission_energy_multiplier = 1.4 if float(h["fz"]) > 0.0 else 0.35
		if h["k"] == "arm":
			n.rotation.y = tt * float(h["v"])
			var a: float = n.rotation.y
			var d := Vector3(cos(a), 0, -sin(a))
			var rel := Vector3(pp.x - n.position.x, 0, pp.z - n.position.z)
			var along := rel.dot(d)
			var perp := (rel - d * along).length()
			hit_it = absf(along) < 6.0 and perp < 0.7 and absf(pp.y - n.position.y) < 1.6
		else:
			n.position.x = sin(tt * 0.4 * float(h["v"])) * 8.0
			hit_it = absf(pp.x - n.position.x) < 2.3 and absf(pp.z - n.position.z) < 0.7 and pp.y < 2.2
		if hit_it and active and hz_cd <= 0.0:
			hz_cd = 0.9
			press = maxf(press - 15.0, 1.0)
			var push: Vector3 = (pp - n.position)
			push.y = 0.0
			m.player.velocity += push.normalized() * 9.0 + Vector3(0, 3.0, 0)
			hit(0.7, Color(1.0, 0.4, 0.3))
			burst(pp + Vector3(0, 1, 0), _skin_col(), 20)
			m.sfx("pump", Vector3.INF, -4.0)
			say("ارتطمتَ بآلة: -15 ضغط")

func _world(dt: float) -> void:
	_hazards(dt)
	if mark_nodes.is_empty():
		_build_marks_plaques()
	season_t += dt
	var hi := fmod(season_t, 240.0) > 180.0
	if hi != season_hi:
		season_hi = hi
		say("بدأ موسم الضغط العالي: الاستهلاك أسرع والمكافآت مضاعفة" if hi else "انتهى موسم الضغط العالي")
		hit(0.4, Color(1.0, 0.5, 0.3))
	for i in mark_nodes.size():
		var mn: MeshInstance3D = mark_nodes[i]
		if mn.visible and mn.global_position.distance_to(m.player.global_position + Vector3(0, 1.0, 0)) < 1.6:
			mn.visible = false
			marks_got.append(i)
			burst(mn.global_position, Color(1, 0.8, 0.4), 20)
			m.sfx("gear", Vector3.INF, -8.0)
			if marks_got.size() >= MARKS.size():
				say("إنجاز «المؤرخ»: جمعتَ علامات الصنّاع كلها")
				add_xp(300)
				pts += 1
			else:
				say("علامة صانع %d/%d" % [marks_got.size(), MARKS.size()])
				add_xp(20)
	var p: CharacterBody3D = m.player
	var pp: Vector3 = p.global_position
	var sacred: bool = p.in_sacred(pp)
	var started: bool = m.gate_open
	if started and not sacred and not Gov.is_locked():
		var rate := (1.6 if season_hi else 1.0) * 0.9 + (0.5 if Vector2(p.velocity.x, p.velocity.z).length() > 4.5 else 0.0)
		press = maxf(press - rate * dt, 0.0)
	for l in m.lamps_lit:
		if l < m.lamps.size() and (m.lamps[l][0] as Vector3).distance_to(pp) < 3.0:
			press = minf(press + 25.0 * dt, press_max)
			last_safe = (m.lamps[l][0] as Vector3) + Vector3(1.5, 1.3, 0)
	if sacred:
		press = minf(press + 20.0 * dt, press_max)
	if pp.distance_to(Vector3(0, 1.3, -6)) < 12.0:
		press = minf(press + 20.0 * dt, press_max)
	for i in ink_nodes.size():
		var n: MeshInstance3D = ink_nodes[i]
		if n.visible:
			n.position.y += sin(Time.get_ticks_msec() / 300.0 + float(i)) * 0.004
			if n.global_position.distance_to(pp + Vector3(0, 1.0, 0)) < 1.4:
				n.visible = false
				ink_got.append(i)
				press = minf(press + (44.0 if season_hi else 22.0), press_max)
				burst(n.global_position, Color(0.5, 0.9, 1.0), 14)
				m.sfx("water", Vector3.INF, -10.0)
				if ink_got.size() % 5 == 0:
					press_max += 10.0
					say("سعة الضغط زادت إلى %d" % int(press_max))
				add_xp(5)
	pad_cd = maxf(pad_cd - dt, 0.0)
	var ph := fmod(Time.get_ticks_msec() / 1000.0, 3.0)
	for pd in pads:
		var on: bool = ph < 1.0
		(pd.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.85, 0.4) if on else Color(0.35, 0.25, 0.12)
		if on and pad_cd <= 0.0 and Vector2(pd.position.x - pp.x, pd.position.z - pp.z).length() < 1.1 and absf(pp.y - pd.position.y) < 1.2:
			p.boost = 13.0
			pad_cd = 1.0
			burst(pd.position + Vector3(0, 0.2, 0), Color(1, 0.9, 0.6), 24)
			hit(0.25)
			m.sfx("pump", Vector3.INF, -6.0)
	if press <= 0.0 and started:
		press = press_max
		say("نفد الضغط: أُعيد تشغيل النظام عند آخر مصباح")
		hit(0.8, Color(0.5, 0.8, 1.0))
		p.global_position = last_safe
		p.velocity = Vector3.ZERO
	press_bar.size.x = 300.0 * press / press_max
	press_bar.color = Color(0.45, 0.85, 1.0) if press > press_max * 0.3 else Color(1.0, 0.45, 0.3)
	press_l.text = "الضغط الجوي %d/%d    قطرات الحبر %d    العلامات %d/%d%s" % [int(press), int(press_max), ink_got.size(), marks_got.size(), MARKS.size(), "   ★ موسم الضغط العالي" if season_hi else ""]

func burst(pos: Vector3, col: Color, n := 28) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = n
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -6, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.14)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.albedo_color = col
	qm.material = mt
	p.mesh = qm
	p.position = pos
	m.add_child(p)
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

func hit(power: float, col := Color(1.0, 0.85, 0.4)) -> void:
	shake = maxf(shake, power)
	punch = maxf(punch, power * 6.0)
	flash.color = Color(col.r, col.g, col.b, 0.22)

func combo_add() -> void:
	combo = combo + 1 if combo_t > 0.0 else 1
	combo_t = 3.0
	if combo >= 2:
		combo_l.text = "×%d  تتابع!" % combo
		combo_l.modulate.a = 1.0
		combo_l.scale = Vector2(1.4, 1.4)
		combo_l.pivot_offset = Vector2(100, 24)

func _juice(dt: float) -> void:
	var p: CharacterBody3D = m.player
	var cam: Camera3D = p.cam
	shake = maxf(shake - dt * 1.6, 0.0)
	punch = maxf(punch - dt * 40.0, 0.0)
	combo_t = maxf(combo_t - dt, 0.0)
	if combo_t <= 0.0:
		combo = 0
	combo_l.modulate.a = clampf(combo_t, 0.0, 1.0) if combo >= 2 else 0.0
	combo_l.scale = combo_l.scale.lerp(Vector2.ONE, 0.2)
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	combo_l.position = Vector2(vs.x * 0.5 - 100.0, 210.0)
	flash.color.a = maxf(flash.color.a - dt * 0.8, 0.0)
	var sp := Vector2(p.velocity.x, p.velocity.z).length()
	var tf := 68.0 + clampf((sp - 3.0) * 2.2, 0.0, 6.0) + punch * 0.4
	if not m.get("fov_zoom"):
		cam.fov = lerpf(cam.fov, tf, 0.12)
	cam.h_offset = randf_range(-1.0, 1.0) * shake * 0.12
	cam.v_offset = randf_range(-1.0, 1.0) * shake * 0.12
	(grade.material as ShaderMaterial).set_shader_parameter("pulse", clampf(flash.color.a * 1.5, 0.0, 0.4))

func to_dict() -> Dictionary:
	return {"xp": xp, "lvl": lvl, "pts": pts, "sk": skills, "sq": sq_done, "disc": disc, "skin": skin, "ink": ink_got, "marks": marks_got, "rest": rest.done if rest != null else []}

func from_dict(d: Variant) -> void:
	if not (d is Dictionary):
		return
	xp = int(d.get("xp", 0))
	lvl = int(d.get("lvl", 1))
	pts = int(d.get("pts", 0))
	var sk: Variant = d.get("sk", {})
	if sk is Dictionary:
		for k in skills.keys():
			skills[k] = int(sk.get(k, 0))
	sq_done = d.get("sq", [])
	disc = d.get("disc", [])
	skin = int(d.get("skin", 0))
	ink_got = d.get("ink", [])
	marks_got = d.get("marks", [])
	rest_saved = d.get("rest", [])
	press_max = 100.0 + 10.0 * float(ink_got.size() / 5)
	press = press_max

func need(l: int) -> int:
	return int(80.0 * pow(float(l), 1.4))

func add_xp(n: int, why := "") -> void:
	xp += n
	while xp >= need(lvl):
		xp -= need(lvl)
		lvl += 1
		pts += 1
		say("ارتقيتَ إلى المستوى %d  ✦  نقطة مهارة جديدة" % lvl)
		hit(0.8, Color(1, 0.95, 0.6))
		burst(m.player.global_position + Vector3(0, 1.2, 0), Color(1, 0.9, 0.4), 60)
		m.sfx("gear", Vector3.INF, -4.0)
	if why != "" and toast_t <= 0.0:
		say("+%d خبرة  %s" % [n, why])
	_refresh_hud()
	m.save_game()

func say(t: String) -> void:
	toast.text = t
	toast_t = 3.0

func apply_skills() -> void:
	var p: Node = m.player
	if p == null:
		return
	p.set("spd_mul", 1.0 + 0.05 * float(skills["spd"]))
	p.set("jump_mul", 1.0 + 0.07 * float(skills["jmp"]))
	p.set("hook_rng", 24.0 + 5.0 * float(skills["hook"]))
	if m.lamp != null:
		m.lamp.omni_range = 11.0 + 3.0 * float(skills["lamp"])

const SKINS := [
	["نحاسي", 1, Color(0.85, 0.5, 0.25), Color(0.12, 0.07, 0.04, 0.82), Color(0, 0, 0, 0.5), 3],
	["فضي", 3, Color(0.82, 0.88, 0.95), Color(0.07, 0.09, 0.12, 0.85), Color(0.5, 0.7, 1.0, 0.45), 4],
	["ذهبي مزخرف", 6, Color(1.0, 0.82, 0.3), Color(0.16, 0.1, 0.03, 0.88), Color(1.0, 0.75, 0.2, 0.7), 5],
]

func skin_ok(i: int) -> bool:
	return lvl >= int(SKINS[i][1]) or Gov.admin

func apply_skin() -> void:
	var sk: Array = SKINS[skin]
	var par: Node = m.quest.get_parent()
	for kk in m.act_btns.keys():
		var b: Button = m.act_btns[kk]
		var sb := StyleBoxFlat.new()
		sb.bg_color = sk[3]
		sb.border_color = sk[2]
		sb.set_border_width_all(int(sk[5]))
		sb.set_corner_radius_all(33)
		sb.shadow_color = sk[4]
		sb.shadow_size = 8 if skin > 0 else 6
		if skin == 2:
			sb.border_blend = true
		var sp := sb.duplicate() as StyleBoxFlat
		sp.bg_color = (sk[2] as Color).darkened(0.55)
		for st in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.add_theme_stylebox_override("pressed", sp)

func _refresh_hud() -> void:
	if hud == null:
		return
	hud.text = "المستوى %d    خبرة %d/%d%s" % [lvl, xp, need(lvl), ("    ✦ نقاط: %d" % pts) if pts > 0 else ""]
	bar.size.x = 300.0 * float(xp) / float(need(lvl))

const MAIN_NAMES := ["فتح بوابة الورّاقين", "ضبط إشارات الإذاعة", "ضبط الأسطرلاب", "إصلاح إشارات الشارع", "صعود المدينة العليا", "فتح القاعة الثالثة", "قاعة الأفلاج", "محطة المرايا", "جبال الصمت", "مكتبة الحكمة"]
const CHAPTERS := {0: "الفصل ١ · سكون النحاس", 1: "الفصل ٢ · أبجدية الحبر", 2: "الفصل ٣ · أنفاس البخار", 3: "الفصل ٤ · تروس الذاكرة", 4: "الفصل ٥ · ظل القنديل", 5: "الفصل ٦ · صمت المحراب", 9: "الفصل ٧ · النبض الأخير"}
const MAIN_STORY := ["انفتح الممر، وعادت المدينة تتنفّس من تحت الأرض.", "بُثّت أول إشارة منذ زمن بعيد، وتردّد صداها في المعدن.", "دار الأسطرلاب حتى استقرّ على اتجاهه الأول.", "تناغمت الإشارات، وتحرّكت العربات على القضبان.", "ارتفعتَ فوق الشارع، فانكشفت المدينة العليا كلها.", "تحرّكت أحجار القاعة الثالثة بلا يد تدفعها.", "جرى الماء في الأفلاج مرة أخرى.", "التقت الأشعة على المرايا فأضاءت المحطة.", "أصغى الصمت أخيرًا لما حملتَه معك.", "فُتحت المكتبة، ووجد العلم من يحفظه."]
const SQ_STORY := {"street_race": "يقال إن الشارع الكبير بُني ليُقطع في نفَس واحد.", "street_zig": "كل مكبس هنا يحفظ إيقاعه، فاحفظه قبل أن تعبر.", "street_jump": "أضواء معلّقة تعلو كل قفزة قليلًا.", "hall_loop": "دار الورّاقون حول القاعة ألف مرة قبل أن يكتبوا سطرًا.", "up_tour": "من الساحة العليا ترى كل ما حفظته المدينة.", "up_race": "طريق مستقيم بين الأسطح، بلا أعذار.", "up_jump": "الأسطح هنا لا تلتقي إلا لمن يقفز.", "gear_run": "التروس الكبرى تدور فوق رأسك، فاتبع حلقاتها.", "pipe_run": "الأنابيب تحمل الصدى كما تحمل الماء.", "plaza_circle": "دُر حول الساحة كما تدور الساعة.", "hall_zig": "بين رفوف الورّاقين ممرّ يعرفه من يراوغ.", "machine_arena": "آلات الاختبار تدور وتنزلق بلا رحمة؛ اعبر بين أذرعها دون أن تلمسها.", "street_sprint": "آخر الشارع قريب لمن لا يتوقف."}

func card(title: String, line: String) -> void:
	if card_layer != null and is_instance_valid(card_layer):
		card_layer.queue_free()
	card_layer = CanvasLayer.new()
	card_layer.layer = 80
	m.add_child(card_layer)
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	var top := ColorRect.new()
	var bot := ColorRect.new()
	for b in [top, bot]:
		b.color = Color(0, 0, 0, 0.92)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_layer.add_child(b)
	top.size = Vector2(vs.x, vs.y * 0.12)
	bot.size = Vector2(vs.x, vs.y * 0.12)
	top.position = Vector2(0, -vs.y * 0.12)
	bot.position = Vector2(0, vs.y)
	var t := Label.new()
	t.text = title
	t.add_theme_font_override("font", Gov.font)
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	t.add_theme_constant_override("outline_size", 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(vs.x, 60)
	t.position = Vector2(0, vs.y * 0.80)
	t.modulate.a = 0.0
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_layer.add_child(t)
	var l := Label.new()
	l.text = line
	l.add_theme_font_override("font", Gov.font)
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color(0.9, 0.85, 0.75))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(vs.x, 40)
	l.position = Vector2(0, vs.y * 0.80 + 52)
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_layer.add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(top, "position:y", 0.0, 0.5)
	tw.tween_property(bot, "position:y", vs.y * 0.88, 0.5)
	tw.tween_property(t, "modulate:a", 1.0, 0.6).set_delay(0.3)
	tw.tween_property(l, "modulate:a", 1.0, 0.6).set_delay(0.7)
	var tw2 := create_tween()
	tw2.tween_interval(4.2)
	tw2.set_parallel(true)
	tw2.tween_property(top, "position:y", -vs.y * 0.12, 0.5)
	tw2.tween_property(bot, "position:y", vs.y, 0.5)
	tw2.tween_property(t, "modulate:a", 0.0, 0.4)
	tw2.tween_property(l, "modulate:a", 0.0, 0.4)
	tw2.chain().tween_callback(func():
		if is_instance_valid(card_layer):
			card_layer.queue_free())

func open_journal() -> void:
	if jr_layer != null and is_instance_valid(jr_layer):
		return
	jr_layer = CanvasLayer.new()
	jr_layer.layer = 91
	jr_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(jr_layer)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.055, 0.04, 0.028, 1.0)
	bg.theme = ui_theme
	jr_layer.add_child(bg)
	_frame(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 40
	sc.offset_right = -40
	sc.offset_top = 30
	sc.offset_bottom = -30
	bg.add_child(sc)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(860, 0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	sc.add_child(vb)
	var d: Array = m.guide_done()
	var add := func(txt: String, size: int, col: Color):
		var l := Label.new()
		l.text = txt
		l.add_theme_font_override("font", Gov.font)
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", col)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if size < 30 else HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	add.call("سجل المهام", 36, Color(1.0, 0.88, 0.5))
	add.call("المهام الرئيسية", 28, Color(0.95, 0.75, 0.4))
	for i in MAIN_NAMES.size():
		var ok: bool = d[i] if i < d.size() else false
		add.call(("✓ " if ok else "○ ") + MAIN_NAMES[i] + ("\n    " + MAIN_STORY[i] if ok else ""), 22, Color(0.7, 0.9, 0.6) if ok else Color(0.85, 0.8, 0.7))
	add.call("المهام الجانبية (%d/%d)" % [sq_done.size(), SQ.size()], 28, Color(0.95, 0.75, 0.4))
	for q in SQ:
		var ok2: bool = sq_done.has(q["id"])
		add.call(("✓ " if ok2 else "○ ") + str(q["name"]) + "   (%d خبرة)" % int(q["xp"]), 22, Color(0.7, 0.9, 0.6) if ok2 else Color(0.85, 0.8, 0.7))
	add.call("علامات الصنّاع %d/%d    قطرات الحبر %d" % [marks_got.size(), MARKS.size(), ink_got.size()], 22, Color(0.6, 0.85, 1.0))
	var c := Button.new()
	c.text = "إغلاق"
	c.add_theme_font_override("font", Gov.font)
	c.add_theme_font_size_override("font_size", 26)
	c.pressed.connect(func():
		jr_layer.queue_free()
		jr_layer = null
		m.get_tree().paused = m.menu_panel.visible or Gov.is_locked())
	vb.add_child(c)
	m.get_tree().paused = true

func _build_marks() -> void:
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.4, 0.85, 1.0, 0.3)
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in SQ.size():
		var s: Vector3 = SQ[i]["start"]
		var n := Node3D.new()
		n.position = s
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.45
		cm.bottom_radius = 0.45
		cm.height = 7.0
		mi.mesh = cm
		mi.material_override = sm
		mi.position = Vector3(0, 3.5, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		var fl := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 1.3
		fm.bottom_radius = 1.3
		fm.height = 0.03
		fl.mesh = fm
		fl.material_override = sm
		fl.position = Vector3(0, 0.05, 0)
		n.add_child(fl)
		n.visible = not sq_done.has(SQ[i]["id"])
		m.add_child(n)
		sq_marks.append(n)
	ring = _make_ring(Color(1.0, 0.85, 0.3, 0.9))
	ring2 = _make_ring(Color(0.5, 0.8, 1.0, 0.35))
	ring.visible = false
	ring2.visible = false

func _make_ring(col: Color) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.2
	mi.mesh = tm
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = col
	mi.material_override = mt
	mi.rotation.x = PI / 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	m.add_child(n)
	return n

func _face(n: Node3D, from: Vector3, to: Vector3) -> void:
	var d := to - from
	n.rotation.y = atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.1 else 0.0

func _process(dt: float) -> void:
	if m.player == null:
		return
	var pp: Vector3 = m.player.global_position
	toast_t -= dt
	_juice(dt)
	_world(dt)
	if rest != null:
		rest.tick(dt)
	toast.modulate.a = clampf(toast_t, 0.0, 1.0)
	toast.position = Vector2(m.get_viewport().get_visible_rect().size.x * 0.5 - 350.0, 150.0)
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	mini.position = Vector2(vs.x - 160.0, 100.0)
	mini.queue_redraw()
	# تقدّم الفصول يمنح خبرة
	var d: Array = m.guide_done()
	if prev_done.is_empty():
		prev_done = d.duplicate()
	for i in d.size():
		if d[i] and not prev_done[i]:
			add_xp(120, "إنجاز مهمة رئيسية")
			card(str(CHAPTERS.get(i, "إنجاز: " + MAIN_NAMES[i])), MAIN_STORY[i])
	prev_done = d.duplicate()
	# اكتشاف الأحياء
	for i in m.DISTRICTS.size():
		if not disc.has(i) and Vector2(pp.x - m.DISTRICTS[i][2].x, pp.z - m.DISTRICTS[i][2].z).length() < 16.0 and absf(pp.y - m.DISTRICTS[i][2].y) < 6.0:
			disc.append(i)
			add_xp(25, "اكتشاف: " + str(m.DISTRICTS[i][0]))
	# المهام الجانبية
	sq_cool = maxf(sq_cool - dt, 0.0)
	if sq_active < 0:
		sql.visible = false
		ring.visible = false
		ring2.visible = false
		if sq_cool <= 0.0 and not Gov.is_locked():
			for i in SQ.size():
				if sq_done.has(SQ[i]["id"]):
					continue
				var s: Vector3 = SQ[i]["start"]
				if Vector2(pp.x - s.x, pp.z - s.z).length() < 2.4 and absf(pp.y - s.y) < 3.0:
					sq_active = i
					sq_step = 0
					sq_t = float(SQ[i]["time"])
					m.sfx("lever", Vector3.INF, -4.0)
					card(str(SQ[i]["name"]), str(SQ_STORY.get(SQ[i]["id"], "")))
					break
		return
	var q: Dictionary = SQ[sq_active]
	var rings: Array = q["rings"]
	var tgt: Vector3 = rings[sq_step]
	var prevp: Vector3 = (q["start"] as Vector3) if sq_step == 0 else (rings[sq_step - 1] as Vector3)
	ring.visible = true
	ring.position = tgt
	_face(ring, prevp, tgt)
	ring.scale = Vector3.ONE * (1.0 + 0.06 * sin(Time.get_ticks_msec() / 160.0))
	if sq_step + 1 < rings.size():
		ring2.visible = true
		ring2.position = rings[sq_step + 1]
		_face(ring2, tgt, rings[sq_step + 1])
	else:
		ring2.visible = false
	sql.visible = true
	var tl := ""
	if float(q["time"]) > 0.0:
		sq_t -= dt
		tl = "   ⏱ %d ث" % int(ceil(maxf(sq_t, 0.0)))
	sql.text = "%s: حلقة %d/%d%s" % [str(q["name"]), sq_step + 1, rings.size(), tl]
	sql.position = Vector2(12.0, m.quest.position.y + m.quest.size.y + 50.0)
	m.g_target_override = tgt
	if (pp + Vector3(0, 1.0, 0)).distance_to(tgt) < 2.3:
		sq_step += 1
		m.sfx("clock", Vector3.INF, -2.0)
		burst(tgt, Color(1.0, 0.85, 0.35))
		hit(0.35)
		combo_add()
		if float(q["time"]) > 0.0:
			sq_t += 2.0
		if sq_step >= rings.size():
			sq_done.append(q["id"])
			sq_marks[sq_active].visible = false
			var rw: int = int(q["xp"])
			sq_active = -1
			m.g_target_override = Vector3.INF
			say("✓ أنجزتَ المهمة  +%d خبرة" % rw)
			add_xp(rw)
	elif float(q["time"]) > 0.0 and sq_t <= 0.0:
		say("انتهى الوقت: أعد المحاولة من نقطة البداية")
		sq_active = -1
		sq_cool = 3.0
		m.g_target_override = Vector3.INF
		m.sfx("pump", Vector3.INF, -8.0)

# ===== الخرائط =====
func _w2s(w: Vector3, c: Vector2, ctr: Vector2, z: float) -> Vector2:
	return ctr + Vector2((w.x - c.x) * z, (w.z - c.y) * z)

func _marks() -> Array:
	var out: Array = []
	for i in m.DISTRICTS.size():
		var dp: Vector3 = m.DISTRICTS[i][2]
		out.append({"k": "d", "p": dp, "n": str(m.DISTRICTS[i][0]), "h": str(m.DISTRICTS[i][1]), "i": i, "ok": disc.has(i)})
	for i in m.lamps.size():
		out.append({"k": "l", "p": m.lamps[i][0], "n": "مصباح المدينة", "h": "أضئه بزر التفاعل", "i": i, "ok": m.lamps_lit.has(i)})
	for i in m.SEAL_AT.size():
		out.append({"k": "s", "p": m.SEAL_AT[i], "n": "ختم ذهبي", "h": "اجمع الأختام لتنال الخطاف", "i": i, "ok": m.seal_got.has(i)})
	for i in SQ.size():
		out.append({"k": "q", "p": SQ[i]["start"], "n": str(SQ[i]["name"]), "h": "مهمة جانبية: %d خبرة" % int(SQ[i]["xp"]), "i": i, "ok": sq_done.has(SQ[i]["id"])})
	return out

func _icon(cv: Control, k: String, p: Vector2, ok: bool, r := 1.0) -> void:
	var gold := Color(0.95, 0.8, 0.35)
	var dim := Color(0.55, 0.5, 0.45, 0.9)
	match k:
		"d":
			var c := gold if ok else Color(1.0, 0.95, 0.7)
			var pts4 := PackedVector2Array([p + Vector2(0, -9) * r, p + Vector2(9, 0) * r, p + Vector2(0, 9) * r, p + Vector2(-9, 0) * r])
			cv.draw_colored_polygon(pts4, c)
			cv.draw_polyline(PackedVector2Array([pts4[0], pts4[1], pts4[2], pts4[3], pts4[0]]), Color(0.2, 0.12, 0.05), 2.0)
		"l":
			cv.draw_circle(p, 5.0 * r, Color(1.0, 0.85, 0.3) if ok else dim)
		"s":
			cv.draw_circle(p, 4.5 * r, Color(0.9, 0.6, 0.2) if not ok else dim)
		"q":
			cv.draw_rect(Rect2(p - Vector2(5, 5) * r, Vector2(10, 10) * r), Color(0.4, 0.85, 1.0) if not ok else dim)

func _mini_draw() -> void:
	var cv := mini
	var ctr := Vector2(75, 75)
	cv.draw_circle(ctr, 74.0, Color(0.05, 0.05, 0.06, 0.78))
	cv.draw_arc(ctr, 74.0, 0.0, TAU, 48, Color(0.9, 0.7, 0.36), 3.0, true)
	var pp: Vector3 = m.player.global_position
	var yaw: float = m.player.rotation.y
	var z := 1.1
	for r in RECTS:
		var pts4 := PackedVector2Array()
		for cr in [Vector3(r[0], 0, r[1]), Vector3(r[2], 0, r[1]), Vector3(r[2], 0, r[3]), Vector3(r[0], 0, r[3])]:
			var rel := Vector2(cr.x - pp.x, cr.z - pp.z).rotated(yaw)
			pts4.append(ctr + rel * z)
		var col: Color = r[5]
		col.a = 0.55
		cv.draw_colored_polygon(pts4, col)
	for mk in _marks():
		var pw: Vector3 = mk["p"]
		var rel2 := Vector2(pw.x - pp.x, pw.z - pp.z).rotated(yaw) * z
		if rel2.length() < 68.0 and absf(pw.y - pp.y) < 8.0:
			_icon(cv, str(mk["k"]), ctr + rel2, bool(mk["ok"]), 0.7)
	var tg: Array = m.guide_current()
	if tg.size() > 0:
		var tp: Vector3 = tg[0]
		var rl := Vector2(tp.x - pp.x, tp.z - pp.z).rotated(yaw) * z
		var dir := rl.normalized()
		var ep := ctr + (rl if rl.length() < 66.0 else dir * 66.0)
		cv.draw_circle(ep, 6.0, Color(1.0, 0.5, 0.25))
	cv.draw_colored_polygon(PackedVector2Array([ctr + Vector2(0, -9), ctr + Vector2(6, 7), ctr + Vector2(-6, 7)]), Color(1, 1, 1))

func open_map() -> void:
	if map_layer != null and is_instance_valid(map_layer):
		return
	map_layer = CanvasLayer.new()
	map_layer.layer = 90
	map_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(map_layer)
	var cv := Control.new()
	cv.theme = ui_theme
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_layer.add_child(cv)
	map_c = Vector2(90.0, -215.0)
	map_z = 0.88
	map_sel = -1
	var state := {"down": false, "moved": 0.0}
	cv.draw.connect(func(): _map_draw(cv))
	cv.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				map_z = clampf(map_z * 1.15, 0.35, 8.0)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				map_z = clampf(map_z / 1.15, 0.35, 8.0)
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					state["down"] = true
					state["moved"] = 0.0
				else:
					state["down"] = false
					if float(state["moved"]) < 10.0:
						_map_tap(mb.position, cv.size * 0.5)
		elif ev is InputEventMouseMotion and bool(state["down"]):
			var mm := ev as InputEventMouseMotion
			map_c -= mm.relative / map_z
			state["moved"] = float(state["moved"]) + mm.relative.length()
		elif ev is InputEventMagnifyGesture:
			map_z = clampf(map_z * (ev as InputEventMagnifyGesture).factor, 0.35, 8.0)
		cv.queue_redraw())
	var close := Button.new()
	close.text = "إغلاق الخريطة"
	close.add_theme_font_override("font", Gov.font)
	close.add_theme_font_size_override("font_size", 24)
	close.position = Vector2(14, 12)
	close.custom_minimum_size = Vector2(190, 56)
	close.theme = ui_theme
	close.pressed.connect(close_map)
	map_layer.add_child(close)
	for sgn in [1, -1]:
		var zb := Button.new()
		zb.text = "+" if sgn > 0 else "−"
		zb.add_theme_font_size_override("font_size", 34)
		zb.custom_minimum_size = Vector2(62, 62)
		zb.position = Vector2(14, 90 if sgn > 0 else 160)
		zb.theme = ui_theme
		zb.pressed.connect(func():
			map_z = clampf(map_z * (1.35 if sgn > 0 else 0.74), 0.35, 8.0)
			cv.queue_redraw())
		map_layer.add_child(zb)
	map_info = Control.new()
	map_info.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_info.theme = ui_theme
	map_layer.add_child(map_info)
	m.get_tree().paused = true

func close_map() -> void:
	if map_layer != null and is_instance_valid(map_layer):
		map_layer.queue_free()
	map_layer = null
	m.get_tree().paused = m.menu_panel.visible or Gov.is_locked()

func _map_draw(cv: Control) -> void:
	var ctr: Vector2 = cv.size * 0.5
	var ink := Color(0.22, 0.13, 0.06)
	cv.draw_rect(Rect2(Vector2.ZERO, cv.size), Color(0.80, 0.69, 0.48))
	for k in 6:
		var rr := cv.size.length() * (0.62 - 0.07 * float(k))
		cv.draw_arc(ctr, rr, 0.0, TAU, 64, Color(0.35, 0.22, 0.1, 0.07), 60.0, true)
	for gx in range(-400, 401, 50):
		var a := _w2s(Vector3(gx, 0, -600), map_c, ctr, map_z)
		var b := _w2s(Vector3(gx, 0, 100), map_c, ctr, map_z)
		cv.draw_line(a, b, Color(0.3, 0.2, 0.1, 0.13), 1.0)
	for gz in range(-600, 101, 50):
		var a2 := _w2s(Vector3(-400, 0, gz), map_c, ctr, map_z)
		var b2 := _w2s(Vector3(400, 0, gz), map_c, ctr, map_z)
		cv.draw_line(a2, b2, Color(0.3, 0.2, 0.1, 0.13), 1.0)
	var font: Font = Gov.font
	for r in RECTS:
		var p0 := _w2s(Vector3(r[0], 0, r[1]), map_c, ctr, map_z)
		var p1 := _w2s(Vector3(r[2], 0, r[3]), map_c, ctr, map_z)
		var rc := Rect2(p0, p1 - p0).abs()
		var col: Color = r[5]
		col = col.darkened(0.15)
		col.a = 0.55
		cv.draw_rect(rc, col)
		cv.draw_rect(rc, ink, false, 2.0)
		if rc.size.x > 50.0:
			cv.draw_string(font, rc.position + Vector2(0, rc.size.y * 0.5 + 6.0), str(r[4]), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, 17, ink)
	var mks := _marks()
	for i in mks.size():
		var mk: Dictionary = mks[i]
		var sp := _w2s(mk["p"], map_c, ctr, map_z)
		cv.draw_circle(sp, 10.0 if str(mk["k"]) != "d" else 13.0, Color(0.18, 0.1, 0.04, 0.55))
		_icon(cv, str(mk["k"]), sp, bool(mk["ok"]), 1.2)
	var tg: Array = m.guide_current()
	if tg.size() > 0:
		var tp := _w2s(tg[0], map_c, ctr, map_z)
		var pr := 16.0 + 4.0 * sin(Time.get_ticks_msec() / 200.0)
		cv.draw_arc(tp, pr, 0.0, TAU, 24, Color(0.85, 0.25, 0.1), 4.0, true)
	var pp: Vector3 = m.player.global_position
	var ps := _w2s(pp, map_c, ctr, map_z)
	var yaw: float = m.player.rotation.y
	var f := Vector2(-sin(yaw), -cos(yaw))
	var rt := Vector2(-f.y, f.x)
	var arrow := PackedVector2Array([ps + f * 15.0, ps - f * 10.0 + rt * 9.0, ps - f * 10.0 - rt * 9.0])
	cv.draw_colored_polygon(arrow, Color(1, 1, 1))
	cv.draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[0]]), ink, 2.5)
	if map_sel >= 0 and map_sel < mks.size():
		var sp2 := _w2s(mks[map_sel]["p"], map_c, ctr, map_z)
		cv.draw_arc(sp2, 20.0, 0.0, TAU, 24, Color(0.1, 0.1, 0.6), 3.5, true)
	# إطار وعنوان وبوصلة ومفتاح
	cv.draw_rect(Rect2(Vector2(6, 6), cv.size - Vector2(12, 12)), Color(0.35, 0.2, 0.08), false, 6.0)
	cv.draw_rect(Rect2(Vector2(14, 14), cv.size - Vector2(28, 28)), Color(0.55, 0.36, 0.14), false, 2.0)
	cv.draw_string(font, Vector2(0, 46), "خريطة المدينة", HORIZONTAL_ALIGNMENT_CENTER, cv.size.x, 34, ink)
	var cc := Vector2(cv.size.x - 70.0, cv.size.y - 70.0)
	for k in 2:
		var ang := PI / 4.0 * float(k)
		cv.draw_colored_polygon(PackedVector2Array([cc + Vector2(0, -34).rotated(ang), cc + Vector2(7, 0).rotated(ang), cc + Vector2(0, 34).rotated(ang), cc + Vector2(-7, 0).rotated(ang)]), Color(0.3, 0.17, 0.07, 0.85) if k == 0 else Color(0.55, 0.36, 0.14, 0.8))
	cv.draw_arc(cc, 40.0, 0.0, TAU, 32, ink, 2.0, true)
	cv.draw_string(font, cc + Vector2(-8, -42), "ش", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	var lg := Vector2(34, cv.size.y - 30.0)
	var items := [["d", "حي"], ["l", "مصباح"], ["s", "ختم"], ["q", "مهمة"]]
	for it in items:
		_icon(cv, str(it[0]), lg + Vector2(0, -6), false, 0.9)
		cv.draw_string(font, lg + Vector2(14, 0), str(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
		lg.x += 86.0
	cv.queue_redraw()

func _map_tap(pos: Vector2, ctr: Vector2) -> void:
	var mks := _marks()
	var best := -1
	var bd := 34.0
	for i in mks.size():
		var sp := _w2s(mks[i]["p"], map_c, ctr, map_z)
		var d := sp.distance_to(pos)
		if d < bd:
			bd = d
			best = i
	map_sel = best
	for ch in map_info.get_children():
		ch.queue_free()
	if best < 0:
		return
	var mk: Dictionary = mks[best]
	var box := PanelContainer.new()
	box.position = Vector2(230, 12)
	var vb := VBoxContainer.new()
	box.add_child(vb)
	var t := Label.new()
	t.text = "%s\n%s" % [str(mk["n"]), str(mk["h"])]
	t.add_theme_font_override("font", Gov.font)
	t.add_theme_font_size_override("font_size", 22)
	vb.add_child(t)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var b1 := Button.new()
	b1.text = "اجعله هدفي"
	b1.add_theme_font_override("font", Gov.font)
	b1.add_theme_font_size_override("font_size", 22)
	b1.pressed.connect(func():
		m.guide_custom = mk["p"]
		m.guide_custom_name = str(mk["n"])
		say("هدفك الآن: " + str(mk["n"]))
		close_map())
	hb.add_child(b1)
	if str(mk["k"]) == "d" and (bool(mk["ok"]) or Gov.admin):
		var b2 := Button.new()
		b2.text = "انتقال سريع"
		b2.add_theme_font_override("font", Gov.font)
		b2.add_theme_font_size_override("font_size", 22)
		b2.pressed.connect(func():
			close_map()
			m.travel_to((mk["p"] as Vector3) + Vector3(0, 1.0, 0), str(mk["n"])))
		hb.add_child(b2)
	map_info.add_child(box)

# ===== المهارات =====
func open_skills() -> void:
	if sk_layer != null and is_instance_valid(sk_layer):
		return
	sk_layer = CanvasLayer.new()
	sk_layer.layer = 91
	sk_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(sk_layer)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.055, 0.04, 0.028, 1.0)
	bg.theme = ui_theme
	sk_layer.add_child(bg)
	_skills_ui(bg)
	m.get_tree().paused = true

func _skills_ui(bg: Control) -> void:
	for ch in bg.get_children():
		ch.queue_free()
	_frame(bg)
	var vb := VBoxContainer.new()
	var scs := ScrollContainer.new()
	scs.set_anchors_preset(Control.PRESET_FULL_RECT)
	scs.offset_left = 30
	scs.offset_right = -30
	scs.offset_top = 26
	scs.offset_bottom = -26
	bg.add_child(scs)
	vb.custom_minimum_size = Vector2(860, 0)
	vb.add_theme_constant_override("separation", 8)
	scs.add_child(vb)
	var t := Label.new()
	t.text = "المستوى %d   ·   خبرة %d/%d   ·   نقاط المهارة: %d" % [lvl, xp, need(lvl), pts]
	t.add_theme_font_override("font", Gov.font)
	t.add_theme_font_size_override("font_size", 28)
	t.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	for k in ["spd", "jmp", "hook", "lamp"]:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 16)
		var l := Label.new()
		l.text = "%s   %d/5" % [SK_NAMES[k], int(skills[k])]
		l.custom_minimum_size = Vector2(440, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_theme_font_override("font", Gov.font)
		l.add_theme_font_size_override("font_size", 26)
		var b := Button.new()
		b.text = "ترقية"
		b.add_theme_font_override("font", Gov.font)
		b.add_theme_font_size_override("font_size", 24)
		b.disabled = pts <= 0 or int(skills[k]) >= 5
		b.pressed.connect(func():
			pts -= 1
			skills[k] = int(skills[k]) + 1
			apply_skills()
			_refresh_hud()
			m.save_game()
			_skills_ui(bg))
		hb.add_child(b)
		hb.add_child(l)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(hb)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 12)
	for si in SKINS.size():
		var sbt := Button.new()
		var okk := skin_ok(si)
		sbt.text = str(SKINS[si][0]) + ("" if okk else "  🔒 م%d" % int(SKINS[si][1]))
		sbt.disabled = not okk
		sbt.add_theme_font_override("font", Gov.font)
		sbt.add_theme_font_size_override("font_size", 22)
		if si == skin:
			sbt.add_theme_color_override("font_color", SKINS[si][2])
		sbt.pressed.connect(func():
			skin = si
			apply_skin()
			m.save_game()
			_skills_ui(bg))
		sh.add_child(sbt)
	var sl := Label.new()
	sl.text = "مظهر الأدوات:"
	sl.add_theme_font_override("font", Gov.font)
	sl.add_theme_font_size_override("font_size", 24)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(sl)
	vb.add_child(sh)
	var done := Label.new()
	done.text = "المهام الجانبية المنجزة: %d/%d    ·    الأحياء المكتشفة: %d/%d" % [sq_done.size(), SQ.size(), disc.size(), m.DISTRICTS.size()]
	done.add_theme_font_override("font", Gov.font)
	done.add_theme_font_size_override("font_size", 20)
	done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(done)
	var c := Button.new()
	c.text = "إغلاق"
	c.add_theme_font_override("font", Gov.font)
	c.add_theme_font_size_override("font_size", 26)
	c.pressed.connect(func():
		sk_layer.queue_free()
		sk_layer = null
		m.get_tree().paused = m.menu_panel.visible or Gov.is_locked())
	vb.add_child(c)
