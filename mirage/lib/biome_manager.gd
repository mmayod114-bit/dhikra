class_name BiomeManager
extends RefCounted

# مدير الأقاليم والتنوع البيئي التكيفي (Unreal PCG & Dynamic Biome System)
# يحدد نوع البيئة، كثافة ولون العشب، والنباتات، والمؤثرات الجوية بناءً على الموقع والارتفاع.

enum BiomeType {
	URBAN_ALLEY,   # أزقة وقرارات المدينة (أعشاب زاحفة بين الشقوق)
	OASIS_DENSE,   # الواحة الغناء (عشب أخضر يانع كثيف، قصب، ونخيل)
	MEADOW_MEDIUM, # المروج والبساتين (عشب متوسط دافئ زاهٍ مع أزهار بيئية)
	STEPPE_DRY,    # السهول الجافة (عشب ذهبي جاف وشجيرات شوكية)
	DESERT_DUNES   # الكثبان الصخرية البعيدة (صخور وركام وأتربة)
}

static func get_biome_at(pos: Vector3, rect: Rect2) -> BiomeType:
	# فحص القرب من الحي الرئيسي
	if rect.has_point(Vector2(pos.x, pos.z)):
		return BiomeType.URBAN_ALLEY
		
	var dist_from_center := Vector2(pos.x, pos.z).distance_to(rect.get_center())
	
	# ضفاف الواحات والبحيرات التفاعلية
	if dist_from_center > 35.0 and dist_from_center < 180.0:
		var noise_val := sin(pos.x * 0.04) * cos(pos.z * 0.04)
		if noise_val > 0.15:
			return BiomeType.OASIS_DENSE
		elif noise_val > -0.35:
			return BiomeType.MEADOW_MEDIUM
			
	# السهول الجافة والكثبان المفتوحة
	if dist_from_center < 380.0:
		return BiomeType.STEPPE_DRY
	else:
		return BiomeType.DESERT_DUNES

static func get_biome_data(btype: BiomeType) -> Dictionary:
	match btype:
		BiomeType.URBAN_ALLEY:
			return {
				"name": "أزقة الحي القديم",
				"color": Color(0.68, 0.65, 0.45), # عشب حجري دافئ
				"density": 6.0,
				"scale": Vector2(0.5, 0.9),
				"wind_speed": 1.0,
				"color_variation": Color(0.1, 0.1, 0.05)
			}
		BiomeType.OASIS_DENSE:
			return {
				"name": "الواحة الغناء",
				"color": Color(0.15, 0.75, 0.12), # أخضر أكثر حيوية
				"density": 120.0, # تكثيف حاد (3 أضعاف)
				"scale": Vector2(1.4, 2.8),
				"wind_speed": 2.8,
				"color_variation": Color(0.1, 0.2, 0.05)
			}
		BiomeType.MEADOW_MEDIUM:
			return {
				"name": "المروج والبساتين",
				"color": Color(0.52, 0.78, 0.25), 
				"density": 75.0, # تكثيف
				"scale": Vector2(1.0, 1.8),
				"wind_speed": 2.0,
				"color_variation": Color(0.12, 0.12, 0.06)
			}
		BiomeType.STEPPE_DRY:
			return {
				"name": "السهول الجافة",
				"color": Color(0.85, 0.74, 0.35), # عشب ذهبي صحراوي خفيف
				"density": 10.0, # كثافة خفيفة
				"scale": Vector2(0.6, 1.2),
				"wind_speed": 1.4,
				"color_variation": Color(0.05, 0.05, 0.02)
			}
		_:
			return {
				"name": "الكثبان البعيدة",
				"color": Color(0.88, 0.78, 0.48), # شجيرات صحراوية متفرقة
				"density": 3.0,
				"scale": Vector2(0.4, 0.8),
				"wind_speed": 1.0,
				"color_variation": Color(0.02, 0.02, 0.01)
			}
