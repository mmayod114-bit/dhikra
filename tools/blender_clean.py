#!/usr/bin/env python3
"""معالجة وتنظيف نماذج 3D عبر Blender بدون واجهة (Headless)
المهام: تقليص المضلعات (LOD للهاتف)، ضبط قنوات PBR، وتوليد كتلة التصادم (-col) لـ Redot.
الاستخدام:
  blender -b -P tools/blender_clean.py -- <input.glb> <output.glb> [target_tris=5000] [generate_col=true]
"""
import sys, os

try:
    import bpy
except ImportError:
    print("خطأ: هذا السكربت مخصص للتشغيل داخل بيئة Blender عبر: blender -b -P blender_clean.py -- ...")
    sys.exit(1)

def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def import_model(filepath):
    ext = os.path.splitext(filepath)[1].lower()
    if ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=filepath)
    elif ext == ".obj":
        if hasattr(bpy.ops.wm, "obj_import"):
            bpy.ops.wm.obj_import(filepath=filepath)
        else:
            bpy.ops.import_scene.obj(filepath=filepath)
    else:
        raise ValueError(f"صيغة غير مدعومة: {ext}")

def count_triangles(mesh_objs):
    total = 0
    for obj in mesh_objs:
        if obj.type == 'MESH':
            mesh = obj.data
            for poly in mesh.polygons:
                total += 1 if len(poly.vertices) == 3 else len(poly.vertices) - 2
    return total

def decimate_mesh(obj, target_tris):
    if obj.type != 'MESH':
        return
    
    current_tris = sum(1 if len(p.vertices) == 3 else len(p.vertices) - 2 for p in obj.data.polygons)
    if current_tris <= target_tris or current_tris == 0:
        return

    ratio = max(0.05, min(1.0, target_tris / float(current_tris)))
    print(f"تقليص {obj.name}: من {current_tris} إلى ~{target_tris} مثلث (نسبة {ratio:.3f})")

    mod = obj.modifiers.new(name="AutoDecimate", type='DECIMATE')
    mod.decimate_type = 'COLLAPSE'
    mod.ratio = ratio
    mod.use_collapse_triangulate = True

    # تطبيق المعدل
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)

def build_collision_hull(base_obj):
    """توليد مجسم تصادم مبسط باصطلاح Redot الرسمي (-col) لإنشاء StaticBody3D تلقائياً."""
    col_name = f"{base_obj.name}-col"
    
    # استنساخ المجسم
    col_obj = base_obj.copy()
    col_obj.data = base_obj.data.copy()
    col_obj.name = col_name
    bpy.context.collection.objects.link(col_obj)
    
    # تطبيق تقليص حاد (Convex Hull أو تقليص لأقل من 150 مثلث للتصادم السريع)
    mod = col_obj.modifiers.new(name="ColDecimate", type='DECIMATE')
    mod.decimate_type = 'COLLAPSE'
    current_tris = max(1, sum(1 if len(p.vertices) == 3 else len(p.vertices) - 2 for p in col_obj.data.polygons))
    mod.ratio = max(0.02, min(1.0, 150.0 / float(current_tris)))
    
    bpy.context.view_layer.objects.active = col_obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    
    # إزالة الخامات من مجسم التصادم لتوفير الحجم
    col_obj.data.materials.clear()
    return col_obj

def audit_pbr_materials():
    """التأكد من التزام الخامات بـ PBR ونظافة شيدر Principled BSDF."""
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nodes = mat.node_tree.nodes
        bsdf = next((n for n in nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if not bsdf:
            continue
        
        # التأكد من عدم وجود قيم انبعاث خاطئة تضيء المجسم في الظلام
        if "Emission Strength" in bsdf.inputs and not bsdf.inputs["Emission Color"].is_linked:
            bsdf.inputs["Emission Strength"].default_value = 0.0

def export_model(filepath):
    os.makedirs(os.path.dirname(os.path.abspath(filepath)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format='GLB',
        use_selection=False,
        export_apply=True,
        export_yup=True,
        export_materials='EXPORT',
        export_colors=False
    )
    print(f"تم تصدير النموذج بنجاح: {filepath} ({os.path.getsize(filepath) // 1024} KB)")

def main():
    args = sys.argv
    if "--" not in args:
        print("خطأ: المعاملات يجب أن تسبق بـ --")
        sys.exit(1)
    
    params = args[args.index("--") + 1:]
    if len(params) < 2:
        print("الاستخدام: blender -b -P blender_clean.py -- <input_file> <output_file> [target_tris] [gen_col]")
        sys.exit(1)
    
    in_file = params[0]
    out_file = params[1]
    target_tris = int(params[2]) if len(params) > 2 else 5000
    gen_col = params[3].lower() in ("true", "1", "yes") if len(params) > 3 else True
    
    print(f"بدء تنظيف النموذج: {in_file} -> {out_file} (حد المثلثات: {target_tris})")
    clean_scene()
    import_model(in_file)
    
    mesh_objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    if not mesh_objs:
        print("تحذير: لا توجد شبكات (Meshes) في الملف المستورد.")
        sys.exit(1)
    
    # دمج الشبكات المتعددة إذا لزم الأمر في شبكة رئيسية واحدة للبيئة
    if len(mesh_objs) > 1:
        bpy.context.view_layer.objects.active = mesh_objs[0]
        for o in mesh_objs:
            o.select_set(True)
        bpy.ops.object.join()
        mesh_objs = [bpy.context.view_layer.objects.active]
    
    main_obj = mesh_objs[0]
    # تطبيق التحويلات لضمان ثبات الإحداثيات والحجم
    bpy.ops.object.select_all(action='DESELECT')
    main_obj.select_set(True)
    bpy.context.view_layer.objects.active = main_obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    
    # تقليص المضلعات للموبايل
    decimate_mesh(main_obj, target_tris)
    
    # توليد مجسم التصادم -col لـ Redot
    if gen_col:
        build_collision_hull(main_obj)
    
    # تدقيق الخامات PBR
    audit_pbr_materials()
    
    # التصدير
    export_model(out_file)

if __name__ == "__main__":
    main()
