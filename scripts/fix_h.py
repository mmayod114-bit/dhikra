import glob, json, struct, trimesh

for f in sorted(glob.glob("godot_game/models_custom/h*.glb")):
    d = open(f, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    bad = False
    for m in j.get("meshes", []):
        for p in m["primitives"]:
            cnt = j["accessors"][p["indices"]]["count"] if "indices" in p else 0
            if p.get("mode", 4) != 4 or cnt % 3:
                bad = True
                print("bad", f, "mode", p.get("mode", 4), "count", cnt)
    if not bad:
        continue
    try:
        s = trimesh.load(f, force="scene")
        for g in s.geometry.values():
            if hasattr(g, "faces"):
                g.update_faces(g.nondegenerate_faces())
        s.export(f)
        print("fixed", f)
    except Exception as e:
        print("fail", f, str(e)[:120])
