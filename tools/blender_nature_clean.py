import bpy
import sys
import os

def process_nature_asset(input_path, output_path, target_faces=4000):
    # مسح المشهد الافتراضي
    bpy.ops.wm.read_factory_settings(use_empty=True)
    
    # استيراد الملف
    bpy.ops.import_scene.gltf(filepath=input_path)
    
    # جمع كل الشبكات
    mesh_objs = [obj for obj in bpy.context.scene.objects if obj.type == 'MESH']
    if not mesh_objs:
        print(f"Error: No meshes found in {input_path}")
        return False
        
    # دمج الشبكات في مجسم رئيسي واحد إذا كانت متعددة
    bpy.ops.object.select_all(action='DESELECT')
    for obj in mesh_objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_objs[0]
    if len(mesh_objs) > 1:
        bpy.ops.object.join()
        
    main_obj = bpy.context.view_layer.objects.active
    main_obj.name = os.path.splitext(os.path.basename(output_path))[0]
    
    # ضبط نقطة الأصل إلى أسفل المجسم في المنتصف (لتثبيتها بسهولة على الأرض)
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
    min_z = min([(main_obj.matrix_world @ v.co).z for v in main_obj.data.vertices])
    bpy.context.scene.cursor.location = (main_obj.location.x, main_obj.location.y, min_z)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.context.scene.cursor.location = (0, 0, 0)
    main_obj.location = (0, 0, 0)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    
    # تقليص المضلعات للأداء المستهدف على الموبايل
    curr_faces = len(main_obj.data.polygons)
    if curr_faces > target_faces:
        ratio = target_faces / float(curr_faces)
        dec_mod = main_obj.modifiers.new(name="Decimate", type='DECIMATE')
        dec_mod.ratio = max(0.05, min(ratio, 1.0))
        bpy.ops.object.modifier_apply(modifier=dec_mod.name)
        print(f"Decimated {main_obj.name} from {curr_faces} to {len(main_obj.data.polygons)} faces")
        
    # تفعيل Smooth Shading مع زاوية محددة للحواف الحادة
    bpy.ops.object.shade_smooth()
    main_obj.data.use_auto_smooth = True
    main_obj.data.auto_smooth_angle = 1.0472 # 60 degrees
    
    # إنشاء هيكل تصادم مبسط (Convex Hull) يلتزم بتسمية Redot (-col)
    col_obj = main_obj.copy()
    col_obj.data = main_obj.data.copy()
    col_obj.name = f"{main_obj.name}-col"
    bpy.context.collection.objects.link(col_obj)
    
    bpy.ops.object.select_all(action='DESELECT')
    col_obj.select_set(True)
    bpy.context.view_layer.objects.active = col_obj
    
    # تحويل التصادم إلى Convex Hull خفيف جداً (أقل من 60 وجه)
    remesh_mod = col_obj.modifiers.new(name="DecimateCol", type='DECIMATE')
    remesh_mod.decimate_type = 'COLLAPSE'
    remesh_mod.ratio = max(0.02, min(50.0 / max(len(col_obj.data.polygons), 1), 1.0))
    bpy.ops.object.modifier_apply(modifier=remesh_mod.name)
    
    # تعطيل تصدير الخامات على مجسم التصادم
    col_obj.data.materials.clear()
    
    # تحديد الجميع للتصدير
    bpy.ops.object.select_all(action='SELECT')
    
    # تصدير GLB نهائي منضبط
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=output_path,
        export_format='GLB',
        use_selection=True,
        export_apply=True,
        export_yup=True
    )
    print(f"Exported clean asset to: {output_path}")
    return True

if __name__ == "__main__":
    argv = sys.argv
    if "--" in argv:
        args = argv[argv.index("--") + 1:]
        if len(args) >= 2:
            in_file = args[0]
            out_file = args[1]
            faces = int(args[2]) if len(args) >= 3 else 4000
            process_nature_asset(in_file, out_file, faces)
