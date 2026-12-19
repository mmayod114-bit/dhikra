class_name BiomeManager
extends RefCounted

# مدير الأقاليم والبيئات التكيفي (Scalable Biome & Ecosystem Manager)
# يحدد نوع البيئة، كثافة ولون العشب، والنباتات بناءً على الإحداثيات والمسافة من الحي والواحات.

enum BiomeType {
	URBAN_ALLEY,   # أزقة وقرارات المدينة (أعشاب بين الشقوق)
	OASIS_DENSE,   # الواحة الغناء (عشب أخضر كثيف، قصب، ونخيل)
	MEADOW_MEDIUM, # المروج والبساتين (عشب متوسط دافئ مع أزهار بيئية)
	STEPPE_DRY,    # السهول الجافة (عشب ذهبي جاف وشجيرات شوكية)
	DESERT_DUNES   # الكثبان الصخرية البعيدة (صخور وركام وأتربة)
}

struct BiomeData:
	var name: String
	var grass_color: Color
	var grass_density: float # عدد المجسمات لكل 10 متر مربع
	var grass_scale_range: Vector2
	var height_mult: float
	var noise_freq: float

static func get_biome_at(pos: Vector3, rect: Rect2) -> BiomeType:
	# فحص القرب من الحي الرئيسي
	if rect.has_point(Vector2(pos.x, pos.z)):
		return BiomeType.URBAN_ALLEY
		
	var dist_from_center := Vector2(pos.x, pos.z).distance_to(rect.get_center())
	
	# ضفاف الواحات والبحيرات التفاعلية
	if dist_from_center > 40.0 and dist_from_center < 160.0:
		var noise_val := sin(pos.x * 0.05) * cos(pos.z * 0.05)
		if noise_val > 0.2:
			return BiomeType.OASIS_DENSE
		elif noise_val > -0.3:
			return BiomeType.MEADOW_MEDIUM
			
	# السهول الجافة والكثبان المفتوحة
	if dist_from_center < 320.0:
		return BiomeType.STEPPE_DRY
	else:
		return BiomeType.DESERT_DUNES

static func get_biome_data(btype: BiomeType) -> Dictionary:
	match btype:
		BiomeType.URBAN_ALLEY:
			return {
				"name": "أزقة الحي القديم",
				"color": Color(0.65, 0.62, 0.42),
				"density": 4.0,
				"scale": Vector2(0.6, 1.0),
				"wind_speed": 1.0
			}
		BiomeType.OASIS_DENSE:
			return {
				"name": "الواحة الغناء",
				"color": Color(0.28, 0.62, 0.22), # أخضر زاهٍ يانع
				"density": 32.0,
				"scale": Vector2(1.2, 2.2),
				"wind_speed": 2.5
			}
		BiomeType.MEADOW_MEDIUM:
			return {
				"name": "المروج والبساتين",
				"color": Color(0.55, 0.68, 0.30), # أخضر دافئ متوسط
				"density": 18.0,
				"scale": Vector2(0.9, 1.6),
				"wind_speed": 1.8
			}
		BiomeType.STEPPE_DRY:
			return {
				"name": "السهول الجافة",
				"color": Color(0.82, 0.72, 0.38), # عشب ذهبي صحراوي
				"density": 8.0,
				"scale": Vector2(0.7, 1.2),
				"wind_speed": 1.4
			}
		_:
			return {
				"name": "الكثبان البعيدة",
				"color": Color(0.88, 0.76, 0.48),
				"density": 2.0,
				"scale": Vector2(0.5, 0.9),
				"wind_speed": 1.0
			}
