extends Node3D
# اختبار نظام العالم الحيوي والإضاءة بلا أصول الحي: يلتقط صورًا ويطبع الإحصاءات.
var fr := 0
var shots := []
var dc: DayCycle
func _ready() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	sky.sky_material = pm
	en.sky = sky
	en.background_mode = Environment.BG_SKY
	en.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	en.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = en
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)
	dc = DayCycle.new()
	dc.day_minutes = 0.0
	dc.auto_weather = false
	add_child(dc)
	dc.setup(we, sun)
	var t0 := Time.get_ticks_msec()
	var st := BiomeWorld.build(self, Rect2(-60, -60, 120, 120))
	print("BIOME_STATS ", st, " ms=", Time.get_ticks_msec() - t0)
	print("H ", BiomeWorld.height(0, 0), " ", BiomeWorld.height(200, 100), " ", BiomeWorld.height(-300, 250), " ", BiomeWorld.height(500, -400))
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.far = 1500
	cam.fov = 70
	add_child(cam)
	shots = [
		[Vector3(70, BiomeWorld.h_at(70, 75) + 12.0, 75), Vector3(112, BiomeWorld.h_at(112, 117) + 1.0, 117), 10.0, "b_town"],
		[Vector3(0, 220, 420), Vector3(0, 0, 0), 12.0, "b_aerial"],
		[Vector3(90, BiomeWorld.h_at(90, 90) + 1.7, 90), Vector3(130, BiomeWorld.h_at(130, 130) + 1.0, 140), 9.0, "b_ground"],
		[Vector3(-140, BiomeWorld.h_at(-140, 160) + 1.5, 160), Vector3(-200, BiomeWorld.h_at(-200, 220) + 2.0, 240), 7.5, "b_dawn"],
		[Vector3(180, 60, 220), Vector3(0, 0, 0), 18.3, "b_dusk"],
		[Vector3(60, BiomeWorld.h_at(60, 60) + 0.6, 60), Vector3(80, BiomeWorld.h_at(80, 80) + 0.2, 90), 10.0, "b_close"],
		[Vector3(0, 90, 150), Vector3(0, 40, -450), 11.0, "b_mount"],
		[Vector3(150, 40, 180), Vector3(0, 0, 0), 23.0, "b_night"],
		[Vector3(-95, 16, 150), Vector3(-150, -4, 95), 17.0, "b_lake"],
		[Vector3(85, BiomeWorld.h_at(85, 90) + 9.0, 90), Vector3(110, BiomeWorld.h_at(110, 115) + 1.5, 115), 20.5, "b_lamps"],
		[Vector3(90, 60, 150), Vector3(90, 0, 225), 10.0, "b_farm"],
	]
	if st.has("places"):
		var p: Dictionary = st["places"]
		var f := Vector2(p["farm"][0], p["farm"][1])
		var cv := Vector2(p["cave"][0], p["cave"][1])
		shots[-1] = [Vector3(f.x + 38, BiomeWorld.h_at(f.x, f.y) + 22.0, f.y + 42), Vector3(f.x, BiomeWorld.h_at(f.x, f.y), f.y), 10.0, "b_farm"]
		shots.insert(0, [Vector3(cv.x + 12, BiomeWorld.h_at(cv.x + 12, cv.y) + 2.2, cv.y), Vector3(cv.x - 12, BiomeWorld.h_at(cv.x, cv.y) + 1.0, cv.y), 12.0, "b_cave"])
		shots.insert(0, shots.pop_at(shots.size() - 1))
		var k := 0
		for at: Array in p["sites"].slice(0, 2):
			var v := Vector2(at[0], at[1])
			var h := BiomeWorld.h_at(v.x, v.y)
			shots.insert(k, [Vector3(v.x + 45, h + (48.0 if k == 0 else 28.0), v.y + 70), Vector3(v.x, h, v.y), 10.0, "b_city%d" % k])
			k += 1
		var s := Vector2(p["sites"][0][0], p["sites"][0][1])
		shots.insert(2, [Vector3(s.x - 40, BiomeWorld.h_at(s.x - 40, s.y - 13) + 2.2, s.y - 13), Vector3(s.x + 20, BiomeWorld.h_at(s.x, s.y - 13) + 2.0, s.y - 13), 17.0, "b_street"])
	var g: Vector2 = BiomeWorld._rect.get_center() + Highlands.AT
	var kc: Vector2 = BiomeWorld._rect.get_center() + Karst.AT
	var zn := Zones.new()
	zn.centre = BiomeWorld._rect.get_center()
	zn.dc = dc
	add_child(zn)
	shots.insert(0, [Vector3(kc.x + 110, BiomeWorld.h_at(kc.x, kc.y) + 24.0, kc.y + 120), Vector3(kc.x, BiomeWorld.h_at(kc.x, kc.y) + 14.0, kc.y), 8.0, "b_china"])
	shots.insert(0, [Vector3(g.x - 250, 75, g.y + 60), Vector3(g.x + 20, 12, g.y - 60), 10.0, "b_hl_cliff"])
	shots.insert(1, [Vector3(g.x + 40, 42, g.y - 75), Vector3(g.x - 30, -2, g.y + 90), 9.0, "b_hl_lake"])
	shots.insert(2, [Vector3(g.x - 185, BiomeWorld.h_at(g.x - 185, g.y - 40) + 9.0, g.y - 45), Vector3(g.x - 90, 0, g.y + 40), 11.0, "b_hl_stream"])

func _process(_d: float) -> void:
	fr += 1
	var idx := fr / 12 - 1
	if idx >= shots.size():
		get_tree().quit()
		return
	if idx < 0:
		return
	var cam: Camera3D = get_node("Cam")
	if fr % 12 == 0:
		cam.global_position = shots[idx][0]
		cam.look_at(shots[idx][1], Vector3.UP)
		dc.set_time(shots[idx][2])
	if fr % 12 == 10:
		get_viewport().get_texture().get_image().save_png("/tmp/%s.png" % shots[idx][3])
