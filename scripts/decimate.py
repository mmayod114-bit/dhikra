import glob, os, sys
import numpy as np
import trimesh
import pymeshlab

TARGET = int(sys.argv[1]) if len(sys.argv) > 1 else 6000
for f in sorted(glob.glob("godot_game/models_custom/p*.glb")):
    try:
        sc = trimesh.load(f, force="mesh")
        if len(sc.faces) <= TARGET * 1.2:
            print("skip", f, len(sc.faces))
            continue
        vc = sc.visual.vertex_colors if sc.visual.kind == "vertex" else None
        sc.export("/tmp/_m.ply")
        ms = pymeshlab.MeshSet()
        ms.load_new_mesh("/tmp/_m.ply")
        ms.meshing_decimation_quadric_edge_collapse(targetfacenum=TARGET, preservenormal=True, qualitythr=0.5)
        ms.meshing_remove_unreferenced_vertices()
        ms.save_current_mesh("/tmp/_d.ply", save_vertex_color=True)
        d = trimesh.load("/tmp/_d.ply", process=False)
        d.export(f)
        print("ok", f, len(sc.faces), "->", len(d.faces), os.path.getsize(f) // 1024, "KB")
    except Exception as e:
        print("FAIL", f, e)
