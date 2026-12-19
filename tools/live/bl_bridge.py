# جسر بلندر للجلسة الحيّة: ينفّذ ملفات .py من /tmp/live/bl داخل نافذة Blender المفتوحة (خيط الواجهة) ويكتب .out
import bpy, os, io, traceback, contextlib

D = "/tmp/live/bl"
os.makedirs(D, exist_ok=True)


def _redraw():
    try:
        for w in bpy.context.window_manager.windows:
            for a in w.screen.areas:
                a.tag_redraw()
    except Exception:
        pass


def poll():
    try:
        for f in sorted(os.listdir(D)):
            if not f.endswith(".py"):
                continue
            p = os.path.join(D, f)
            src = open(p, encoding="utf-8").read()
            os.remove(p)
            buf = io.StringIO()
            ns = {"bpy": bpy, "result": None}
            try:
                with contextlib.redirect_stdout(buf):
                    exec(compile(src, "<live>", "exec"), ns)
                out = buf.getvalue() + ("" if ns.get("result") is None else "\nresult=" + repr(ns["result"]))
            except Exception:
                out = buf.getvalue() + "\nERR\n" + traceback.format_exc()
            open(os.path.join(D, f[:-3] + ".out"), "w", encoding="utf-8").write(out)
            _redraw()
    except Exception:
        pass
    return 0.04


def _fast_ui():
    try:
        p = bpy.context.preferences
        p.view.smooth_view = 0            # تنقّل فوري بلا حركة انتقال
        p.view.show_splash = False
        p.view.show_tooltips = False
        p.system.viewport_aa = 'OFF'
        p.system.use_overlay_smooth_wire = False
        p.system.anisotropic_filter = 'FILTER_0'
        p.view.ui_scale = 1.15
        p.edit.use_global_undo = True
        bpy.context.preferences.filepaths.use_auto_save_temporary_files = False
        for w in bpy.context.window_manager.windows:
            for a in w.screen.areas:
                if a.type == 'VIEW_3D':
                    for sp in a.spaces:
                        if sp.type == 'VIEW_3D':
                            sp.shading.type = 'SOLID'
                            sp.overlay.show_floor = True
    except Exception:
        pass
    return None


bpy.app.timers.register(_fast_ui, first_interval=1.5)
bpy.app.timers.register(poll, persistent=True)
