#!/usr/bin/env python3
"""يقعّر مظلات السوق (GLB) قليلًا: الوسط أخفض من الحواف (بطن قماش مشدود). بلا أي مكتبة خارجية سوى numpy.
الاستدعاء: python3 tools/canopy_bend.py <مجلد_المصدر> [عمق_المتر=0.55] → mirage/models/canopy/<رقم>_<اسم>.glb"""
import json, os, struct, sys
import numpy as np
src = sys.argv[1]; sag = float(sys.argv[2]) if len(sys.argv) > 2 else 0.55
out = "mirage/models/canopy"; os.makedirs(out, exist_ok=True)
for fn in sorted(os.listdir(src)):
    if not fn.endswith(".glb"): continue
    b = bytearray(open(os.path.join(src, fn), "rb").read())
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(bytes(b[20:20 + jl]))
    bo = 20 + jl + 8   # بداية بيانات BIN
    for m in j["meshes"]:
        for pr in m["primitives"]:
            ac = j["accessors"][pr["attributes"]["POSITION"]]
            bv = j["bufferViews"][ac["bufferView"]]
            off = bo + bv.get("byteOffset", 0) + ac.get("byteOffset", 0)
            n = ac["count"]; stride = bv.get("byteStride", 12)
            arr = np.frombuffer(b, dtype="<f4", count=n * (stride // 4), offset=off).reshape(n, stride // 4)
            p = arr[:, :3]
            hx = max(abs(p[:, 0].min()), abs(p[:, 0].max()), 1e-3); hz = max(abs(p[:, 2].min()), abs(p[:, 2].max()), 1e-3)
            u = p[:, 0] / hx; v = p[:, 2] / hz
            p[:, 1] -= sag * (1 - u * u) * (1 - 0.35 * v * v)     # الوسط ينخفض والحواف تبقى
            ac["min"] = [float(x) for x in p.min(axis=0)]; ac["max"] = [float(x) for x in p.max(axis=0)]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    rest = bytes(b[20 + jl:])
    new = bytearray(b[:12]) + struct.pack("<I", len(js)) + b[16:20] + js + rest
    struct.pack_into("<I", new, 8, len(new))
    num = fn.split("_")[1]
    name = fn.replace("SouqCanopyAAAA_", "")
    open(os.path.join(out, name), "wb").write(new)
    print("✓", name)
