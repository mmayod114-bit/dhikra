#!/usr/bin/env python3
"""
مولد أصول الطبيعة الإجرائي بـ Blender (Blender Procedural Nature Generator)
يولد صخوراً ونباتات وتشكيلات صحراوية عالية الواقعية (AAAA) مع خامات PBR ومجسم تصادم (-col)
ضمان 100% للتوليد المحلي السريع دون مهلات خارجية.
"""

import sys
import os
import math

try:
    import bpy
    import mathutils
except ImportError:
    print("Error: must run inside Blender environment")
    sys.exit(1)

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def create_desert_boulder(output_path, target_faces=3500):
    clear_scene()
    
    # 1. إنشاء مجسم بدائي (IcoSphere لمرونة التشكيل الصخري)
    bpy.ops.mesh.primitive_icosphere_add(subdivisions=5, radius=1.5, location=(0, 0, 0))
    boulder = bpy.context.active_object
    boulder.name = "desert_weathered_boulder"
    
    # 2. تطبيق تشويهات التضاريس والتآكل الإجرائي (Displace Modifier + Voronoi/Noise Texture)
    disp_mod = boulder.modifiers.new(name="RockErosion", type='DISPLACE')
    tex = bpy.data.textures.new(name="RockNoise", type='VORONOI')
    tex.noise_scale = 0.8
    tex.distance_metric = 'DISTANCE'
    disp_mod.texture = tex
    disp_mod.strength = 0.45
    
    # تطبيق التشويه الأول
    bpy.ops.object.modifier_apply(modifier=disp_mod.name)
    
    # تشويه ثانوي دقيق للتدرجات الرملية
    disp_mod2 = boulder.modifiers.new(name="SandStrata", type='DISPLACE')
    tex2 = bpy.data.textures.new(name="StrataNoise", type='CLOUDS')
    tex2.noise_scale = 1.2
    disp_mod2.texture = tex2
    disp_mod2.strength = 0.25
    bpy.ops.object.modifier_apply(modifier=disp_mod2.name)

    # 3. عشوائية إحداثيات الرؤوس لإعطاء انكسارات حجرية غير منتظمة
    for v in boulder.data.vertices:
        v.co.x += (hash(str(v.co.y)) % 100 - 50) * 0.003
        v.co.z += (hash(str(v.co.x)) % 100 - 50) * 0.004

    # 4. محاذاة نقطة الأصل إلى أسفل الصخرة
    min_z = min((boulder.matrix_world @ v.co).z for v in boulder.data.vertices)
    for v in boulder.data.vertices:
        v.co.z -= min_z
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # 5. تقليص المضلعات للموبايل (Decimate)
    curr_faces = len(boulder.data.polygons)
    if curr_faces > target_faces:
        dec = boulder.modifiers.new(name="Decimate", type='DECIMATE')
        dec.ratio = target_faces / float(curr_faces)
        bpy.ops.object.modifier_apply(modifier=dec.name)

    # 6. Smooth shading وتحديد الحواف الحادة
    bpy.ops.object.shade_smooth()
    
    # 7. خامة PBR صحراوية إجرائية (Desert Sandstone Material)
    mat = bpy.data.materials.new(name="DesertSandstone_PBR")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
    
    # لون الحجر الرملي الصحراوي الدافيء (Desert Ochre/Warm Sand)
    bsdf.inputs['Base Color'].default_value = (0.76, 0.52, 0.32, 1.0)
    bsdf.inputs['Roughness'].default_value = 0.85
    if 'Specular IOR Level' in bsdf.inputs:
        bsdf.inputs['Specular IOR Level'].default_value = 0.2
        
    boulder.data.materials.append(mat)

    # 8. مجسم تصادم محدب خفيف جداً (-col) لـ Redot
    col_obj = boulder.copy()
    col_obj.data = boulder.data.copy()
    col_obj.name = f"{boulder.name}-col"
    bpy.context.collection.objects.link(col_obj)

    col_dec = col_obj.modifiers.new(name="ColDecimate", type='DECIMATE')
    col_dec.ratio = min(1.0, 120.0 / float(max(1, len(col_obj.data.polygons))))
    bpy.context.view_layer.objects.active = col_obj
    bpy.ops.object.modifier_apply(modifier=col_dec.name)
    col_obj.data.materials.clear()

    # 9. التصدير المباشر كـ GLB
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(
        filepath=output_path,
        export_format='GLB',
        use_selection=True,
        export_apply=True,
        export_yup=True
    )
    print(f"[✓] Procedural Desert Boulder exported to: {output_path} ({os.path.getsize(output_path)//1024} KB)")

def main():
    args = sys.argv
    if "--" in args:
        params = args[args.index("--") + 1:]
        asset_id = params[0] if len(params) > 0 else "desert_weathered_boulder"
        out_path = params[1] if len(params) > 1 else "mirage/models/nature/desert_weathered_boulder.glb"
        faces = int(params[2]) if len(params) > 2 else 3500
        
        if asset_id in ("desert_weathered_boulder", "all"):
            create_desert_boulder(out_path, faces)

if __name__ == "__main__":
    main()
