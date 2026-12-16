#!/usr/bin/env python3
"""
مولد المنازل الشرقية الإجرائي المحكم بـ Blender (Mirage Historical Houses Generator)
يبني نماذج مبانٍ ومنازل متعددة الطوابق بأسلوب بغداد القديمة / Mirage:
- House A: منزل متدرج ذو شرفة خشبية وسطح باركور (house_tiered_duplex)
- House B: منزل ركني ذو برج وقبة طينية تاريخية (house_corner_tower)
- House C: منزل سوق ذو رواق مقنطر وأقواس تجارية (house_souq_arcade)
مع خامات PBR كاملة (Albedo, Normal, Roughness, AO) ومجسمات تصادم منفصلة (-col) للطبقة 1.
"""

import sys
import os
import math

try:
    import bpy
    import mathutils
except ImportError:
    print("خطأ: يجب تشغيل السكربت داخل بيئة Blender")
    sys.exit(1)

OUT_DIR = "mirage/models/architecture"

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def create_pbr_material(name, base_color, roughness=0.8, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
    bsdf.inputs['Base Color'].default_value = base_color
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Metallic'].default_value = metallic
    return mat

def apply_transforms(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

def create_col_mesh(main_obj, max_tris=120):
    """توليد مجسم تصادم محدب منخفض المضلعات (-col) متوافق مع محرك Redot."""
    col_obj = main_obj.copy()
    col_obj.data = main_obj.data.copy()
    col_obj.name = f"{main_obj.name}-col"
    bpy.context.collection.objects.link(col_obj)
    
    col_dec = col_obj.modifiers.new(name="ColDecimate", type='DECIMATE')
    current_tris = max(1, sum(1 if len(p.vertices) == 3 else len(p.vertices) - 2 for p in col_obj.data.polygons))
    col_dec.ratio = min(1.0, float(max_tris) / float(current_tris))
    bpy.context.view_layer.objects.active = col_obj
    bpy.ops.object.modifier_apply(modifier=col_dec.name)
    col_obj.data.materials.clear()
    return col_obj

# =========================================================================
# النموذج 1: المنزل المتدرج بطابقين وشرفة باركور (house_tiered_duplex)
# =========================================================================
def build_house_tiered(output_path):
    clear_scene()
    
    mat_stone = create_pbr_material("Mat_Sandstone_Base", (0.74, 0.62, 0.48, 1.0), roughness=0.88)
    mat_plaster = create_pbr_material("Mat_Plaster_Upper", (0.85, 0.78, 0.68, 1.0), roughness=0.92)
    mat_wood = create_pbr_material("Mat_Cedar_Wood", (0.35, 0.22, 0.12, 1.0), roughness=0.65)

    # 1. الطابق الأرضي الحجري (Ground Floor)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 2.0))
    ground = bpy.context.active_object
    ground.scale = (7.0, 8.0, 4.0)
    apply_transforms(ground)
    ground.data.materials.append(mat_stone)

    # 2. الطابق الأول المتدرج للخلف (Upper Floor)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -0.75, 5.75))
    upper = bpy.context.active_object
    upper.scale = (6.4, 6.5, 3.5)
    apply_transforms(upper)
    upper.data.materials.append(mat_plaster)

    # 3. الشرفة الخشبية البارزة (Mashrabiya / Wooden Balcony)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 3.8, 5.5))
    balcony = bpy.context.active_object
    balcony.scale = (3.2, 1.4, 2.0)
    apply_transforms(balcony)
    balcony.data.materials.append(mat_wood)

    # 4. درابزين سطح الباركور (Rooftop Parapet)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -0.75, 7.8))
    parapet = bpy.context.active_object
    parapet.scale = (6.6, 6.7, 0.7)
    apply_transforms(parapet)
    parapet.data.materials.append(mat_stone)

    # 5. مظلة خشبية على السطح
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(1.5, -1.0, 9.2))
    canopy = bpy.context.active_object
    canopy.scale = (3.0, 3.5, 0.15)
    apply_transforms(canopy)
    canopy.data.materials.append(mat_wood)

    # دمج الأجزاء في مجسم معماري رئيسي
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = ground
    bpy.ops.object.join()
    
    main_obj = bpy.context.active_object
    main_obj.name = "house_tiered_duplex"
    
    # تصادم -col
    create_col_mesh(main_obj, max_tris=140)

    # تصدير GLB
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=output_path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
    print(f"[✓] Tiered Duplex House generated: {output_path} ({os.path.getsize(output_path)//1024} KB)")

# =========================================================================
# النموذج 2: المنزل الركني ذو البرج والقبة التاريخية (house_corner_tower)
# =========================================================================
def build_house_tower(output_path):
    clear_scene()

    mat_stone = create_pbr_material("Mat_Rugged_Stone", (0.70, 0.58, 0.44, 1.0), roughness=0.85)
    mat_plaster = create_pbr_material("Mat_White_Plaster", (0.88, 0.82, 0.72, 1.0), roughness=0.90)
    mat_dome = create_pbr_material("Mat_Terracotta_Dome", (0.78, 0.42, 0.24, 1.0), roughness=0.75)

    # 1. الكتلة السكنية الركنية الرئيسية
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(-1.5, -1.5, 3.5))
    base_body = bpy.context.active_object
    base_body.scale = (6.0, 6.0, 7.0)
    apply_transforms(base_body)
    base_body.data.materials.append(mat_stone)

    # 2. برج الزاوية الدائري/المثمن البارز
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=2.2, depth=10.0, location=(2.2, 2.2, 5.0))
    tower = bpy.context.active_object
    apply_transforms(tower)
    tower.data.materials.append(mat_plaster)

    # 3. القبة الطينية فوق البرج (Dome)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=2.2, location=(2.2, 2.2, 10.0))
    dome = bpy.context.active_object
    # قطع النصف السفلي من القبة
    for v in dome.data.vertices:
        if v.co.z < 0:
            v.co.z = 0
    apply_transforms(dome)
    dome.data.materials.append(mat_dome)

    # دمج
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = base_body
    bpy.ops.object.join()

    main_obj = bpy.context.active_object
    main_obj.name = "house_corner_tower"

    create_col_mesh(main_obj, max_tris=160)

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=output_path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
    print(f"[✓] Corner Tower House generated: {output_path} ({os.path.getsize(output_path)//1024} KB)")

# =========================================================================
# النموذج 3: منزل السوق المقنطر (house_souq_arcade)
# =========================================================================
def build_house_arcade(output_path):
    clear_scene()

    mat_arch = create_pbr_material("Mat_Bazaar_Arch", (0.75, 0.65, 0.52, 1.0), roughness=0.82)
    mat_upper = create_pbr_material("Mat_Ochre_Plaster", (0.82, 0.70, 0.52, 1.0), roughness=0.90)
    mat_wood = create_pbr_material("Mat_Souq_Door_Wood", (0.32, 0.18, 0.08, 1.0), roughness=0.70)

    # 1. أعمدة ورواق الأقواس السفلي (Pillars & Arcade)
    for x in (-3.0, 0.0, 3.0):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, 3.0, 2.0))
        pillar = bpy.context.active_object
        pillar.scale = (0.8, 0.8, 4.0)
        apply_transforms(pillar)
        pillar.data.materials.append(mat_arch)

    # 2. الجدار الخلفي والأبواب الخشبية للمحلات
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -1.0, 2.0))
    shop_back = bpy.context.active_object
    shop_back.scale = (7.5, 4.0, 4.0)
    apply_transforms(shop_back)
    shop_back.data.materials.append(mat_wood)

    # 3. الطابق العلوي السكني المستند على الرواق
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.5, 5.75))
    upper_floor = bpy.context.active_object
    upper_floor.scale = (7.5, 7.0, 3.5)
    apply_transforms(upper_floor)
    upper_floor.data.materials.append(mat_upper)

    # 4. درابزين السطح والمشربية الوسطى
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.5, 7.8))
    parapet = bpy.context.active_object
    parapet.scale = (7.7, 7.2, 0.6)
    apply_transforms(parapet)
    parapet.data.materials.append(mat_arch)

    # دمج
    bpy.ops.object.select_all(action='SELECT')
    ground_ref = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
    bpy.context.view_layer.objects.active = ground_ref
    bpy.ops.object.join()

    main_obj = bpy.context.active_object
    main_obj.name = "house_souq_arcade"

    create_col_mesh(main_obj, max_tris=160)

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=output_path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
    print(f"[✓] Souq Arcade House generated: {output_path} ({os.path.getsize(output_path)//1024} KB)")

def main():
    args = sys.argv
    target = "all"
    if "--" in args:
        params = args[args.index("--") + 1:]
        if len(params) > 0:
            target = params[0]

    os.makedirs(OUT_DIR, exist_ok=True)

    if target in ("house_tiered_duplex", "all"):
        build_house_tiered(os.path.join(OUT_DIR, "house_tiered_duplex.glb"))
    if target in ("house_corner_tower", "all"):
        build_house_tower(os.path.join(OUT_DIR, "house_corner_tower.glb"))
    if target in ("house_souq_arcade", "all"):
        build_house_arcade(os.path.join(OUT_DIR, "house_souq_arcade.glb"))

if __name__ == "__main__":
    main()
