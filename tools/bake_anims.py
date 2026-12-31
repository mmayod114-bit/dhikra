#!/usr/bin/env python3
"""يحوّل حركات بشرية (Quaternius UAL، رخصة CC0) إلى دورانات مفاصل الآلة.
الاستعمال: python3 tools/bake_anims.py UAL1_Standard.fbx mirage/lib/anim_data.gd
المصدر: https://github.com/IAFahim/quaternius.universalAnimationLibrary.standard"""
import sys, bpy
from mathutils import Vector, Matrix

src, out = sys.argv[1], sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
W = arm.matrix_world
rest = {b.name: (W @ b.matrix_local).to_3x3().normalized() for b in arm.data.bones}
head0 = {b.name: W @ b.head_local for b in arm.data.bones}
f = head0["ball_r"] - head0["foot_r"]; f.z = 0; f.normalize()
up = Vector((0, 0, 1)); right = f.cross(up)
# إطار الآلة: معكوس يسارًا ويمينًا، فيصير السيف (جهة +X) بحركة اليد اليمنى
M = Matrix((right, up, f)); Mi = M.inverted()
DOWN = Vector((0, -1, 0))

def pos(n): return W @ arm.pose.bones[n].head
def vec(a, b): return (M @ (pos(b) - pos(a))).normalized()
def delta(n): return M @ ((W @ arm.pose.bones[n].matrix).to_3x3().normalized() @ rest[n].inverted()) @ Mi
def arc(v): return DOWN.rotation_difference(v)

def sample():
    chest = delta("spine_03"); inv = chest.inverted()
    row = [(pos("pelvis").z - head0["pelvis"].z) / head0["pelvis"].z * 0.93]
    qs = [chest.to_quaternion(), (inv @ delta("Head")).to_quaternion()]
    for s in "rl":
        sh = arc(inv @ vec("upperarm_" + s, "lowerarm_" + s))
        el = arc(sh.inverted() @ (inv @ vec("lowerarm_" + s, "hand_" + s)))
        qs += [sh, el]
    for s in "rl":
        hip = arc(vec("thigh_" + s, "calf_" + s))
        knee = arc(hip.inverted() @ vec("calf_" + s, "foot_" + s))
        qs += [hip, knee]
    for q in qs:
        q.normalize()
        row += [q.x, q.y, q.z, q.w]
    return row

CLIPS = {"idle": "Idle_Loop", "guard": "Sword_Idle", "walk": "Walk_Loop", "jog": "Jog_Fwd_Loop",
         "sprint": "Sprint_Loop", "air": "Jump_Loop", "land": "Jump_Land", "slash": "Sword_Attack",
         "jab": "Punch_Cross", "hit": "Hit_Chest"}
sc = bpy.context.scene
res = {}
for key, name in CLIPS.items():
    act = next(a for a in bpy.data.actions if a.name.split("|")[-1] == name)
    arm.animation_data_create()
    arm.animation_data.action = act
    if hasattr(act, "slots") and act.slots:
        arm.animation_data.action_slot = act.slots[0]
    a, b = (int(x) for x in act.frame_range)
    rows, hand = [], []
    for fr in range(a, b + 1):
        sc.frame_set(fr)
        rows.append(sample()); hand.append(pos("hand_r").copy())
    if key in ("slash", "jab"):  # نافذة الضربة حول أسرع لحظة لليد
        sp = [(hand[i] - hand[i - 1]).length for i in range(1, len(hand))]
        pk = sp.index(max(sp)) + 1
        rows = rows[max(0, pk - 10): pk + 13]
        print(key, "peak", pk, "frames", len(rows))
    if key == "land":
        rows = rows[:18]
    res[key] = rows
    print(key, len(rows), "moves", round(max(abs(x - y) for x, y in zip(rows[0], rows[len(rows) // 3])), 2))

with open(out, "w") as o:
    o.write("class_name AnimData\n## مولَّد بـ tools/bake_anims.py من Quaternius UAL (CC0). لا يُعدَّل يدويًا.\n")
    o.write("const FPS := 24.0\nconst W := 41 # ارتفاع الحوض ثم 10 دورانات\n\nconst CLIPS := {\n")
    for k, rows in res.items():
        o.write('\t"%s": [%s],\n' % (k, ",".join("%g" % round(v, 3) for r in rows for v in r)))
    o.write("}\n")
