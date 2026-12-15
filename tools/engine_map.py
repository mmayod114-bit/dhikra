#!/usr/bin/env python3
"""خريطة المحرك من مصدر Redot المستنسخ (/tmp/re) → ai/engine_map.txt: كل الأصناف + خصائص الأصناف المهمة + قيود المصيّرات + الوحدات."""
import os, re, glob
R = "/tmp/re"; out = []
def rd(p):
    try: return open(p, encoding="utf-8", errors="ignore").read()
    except Exception: return ""
cls = {}
for p in sorted(glob.glob(R + "/doc/classes/*.xml")) + sorted(glob.glob(R + "/modules/*/doc_classes/*.xml")):
    t = rd(p); m = re.search(r'<class name="([^"]+)"(?: inherits="([^"]+)")?', t)
    if not m: continue
    b = re.search(r"<brief_description>\s*(.*?)\s*</brief_description>", t, re.S)
    cls[m.group(1)] = (m.group(2) or "", (b.group(1) if b else "").replace("\n", " ")[:110], t)
out.append("##### الأصناف (اسم < أب : وصف)\n" + "\n".join(f"{k} < {v[0]} : {v[1]}" for k, v in cls.items()))
KEY = """Environment WorldEnvironment Sky ProceduralSkyMaterial PhysicalSkyMaterial Light3D DirectionalLight3D OmniLight3D SpotLight3D GeometryInstance3D MeshInstance3D MultiMeshInstance3D GPUParticles3D CPUParticles3D ParticleProcessMaterial Decal FogVolume VoxelGI LightmapGI ReflectionProbe OccluderInstance3D CharacterBody3D RigidBody3D SoftBody3D PhysicsServer3D Skeleton3D SkeletonModifier3D SkeletonIK3D LookAtModifier3D AnimationTree AnimationPlayer Camera3D CameraAttributesPractical CameraAttributesPhysical ShaderMaterial StandardMaterial3D BaseMaterial3D RenderingServer Viewport RenderingDevice NavigationServer3D NavigationAgent3D AudioServer AudioEffectReverb AudioStreamPlayer3D Compositor CompositorEffect HeightMapShape3D ConvexPolygonShape3D Terrain3D Curve3D Path3D GridMap""".split()
out.append("\n##### خصائص وطرائق الأصناف المهمة")
for k in KEY:
    if k not in cls: out.append(f"{k}: غير موجود في هذا المحرك"); continue
    t = cls[k][2]
    mem = re.findall(r'<member name="([^"]+)" type="([^"]*)"', t)
    met = re.findall(r'<method name="([^"]+)"', t)
    out.append(f"{k} < {cls[k][0]}\n  خصائص: " + ", ".join(f"{a}:{b}" for a, b in mem)[:1800] + "\n  طرائق: " + ", ".join(met)[:900])
out.append("\n##### قيود المصيّرات الموثّقة (Compatibility/Mobile/Forward+)")
n = 0
for k, v in cls.items():
    for l in re.findall(r"[^\n.]*(?:Compatibility|Forward\+|Mobile) (?:renderer|rendering method)[^\n]*", v[2]):
        if n < 260: out.append(f"{k}: " + l.strip()[:240]); n += 1
out.append("\n##### وحدات المحرك\n" + ", ".join(sorted(os.listdir(R + "/modules"))) if os.path.isdir(R + "/modules") else "")
out.append("\n##### شيدرات gles3 (Compatibility)\n" + ", ".join(sorted(os.listdir(R + "/drivers/gles3/shaders"))) if os.path.isdir(R + "/drivers/gles3/shaders") else "")
out.append("\n##### ملفات مصيّر RD\n" + ", ".join(sorted(os.listdir(R + "/servers/rendering/renderer_rd/shaders"))[:150]) if os.path.isdir(R + "/servers/rendering/renderer_rd/shaders") else "")
out.append("\n##### scene/3d\n" + ", ".join(sorted(os.listdir(R + "/scene/3d"))) if os.path.isdir(R + "/scene/3d") else "")
s = "\n".join(out)
open("ai/engine_map.txt", "w", encoding="utf-8").write(s[:230000]); print(len(s))
