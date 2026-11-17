import glob, json, struct

CT = {5121: ("B", 1), 5123: ("H", 2), 5125: ("I", 4)}


def read_idx(j, bin_, acc_i):
    a = j["accessors"][acc_i]
    bv = j["bufferViews"][a["bufferView"]]
    fmt, sz = CT[a["componentType"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", sz)
    return [struct.unpack_from("<" + fmt, bin_, off + i * stride)[0] for i in range(a["count"])]


for f in sorted(glob.glob("godot_game/models_custom/h*.glb")):
    d = open(f, "rb").read()
    jl = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + jl])
    bo = 20 + jl
    bl = struct.unpack("<I", d[bo:bo + 4])[0]
    bin_ = bytearray(d[bo + 8:bo + 8 + bl])
    changed = False
    for m in j.get("meshes", []):
        for p in m["primitives"]:
            if "indices" not in p or p.get("mode", 4) != 4:
                continue
            idx = read_idx(j, bin_, p["indices"])
            if len(idx) % 3 == 0:
                continue
            if len(idx) % 4 == 0:
                tri = []
                for k in range(0, len(idx), 4):
                    a, b, c, e = idx[k:k + 4]
                    tri += [a, b, c, a, c, e]
            else:
                tri = idx[:len(idx) // 3 * 3]
            while len(bin_) % 4:
                bin_.append(0)
            start = len(bin_)
            bin_ += struct.pack("<%dI" % len(tri), *tri)
            j["bufferViews"].append({"buffer": 0, "byteOffset": start, "byteLength": len(tri) * 4, "target": 34963})
            j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5125, "count": len(tri), "type": "SCALAR"})
            p["indices"] = len(j["accessors"]) - 1
            changed = True
    if not changed:
        continue
    j["buffers"][0]["byteLength"] = len(bin_)
    js = json.dumps(j, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    while len(bin_) % 4:
        bin_.append(0)
    out = struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(bin_))
    out += struct.pack("<I4s", len(js), b"JSON") + js
    out += struct.pack("<I4s", len(bin_), b"BIN\x00") + bytes(bin_)
    open(f, "wb").write(out)
    print("fixed", f)
