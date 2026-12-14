#!/usr/bin/env python3
"""يحسب قائمة الأصول المستخدمة فعلًا (assets/*) لبناء APK خفيف دون حذف شيء من المشروع.
يشغّل المشهدين (الرئيسي + الخريطة) بوضع verbose، ويحوّل مسارات .godot/imported إلى مصادرها عبر ملفات .import،
ويضيف المسارات الحرفية في سكربتات .gd، ومجلد كل gltf. الناتج: tools/apk_used.txt"""
import os, re, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = os.path.join(ROOT, "mirage")
R = os.environ.get("REDOT", "/home/claude/gd/redot.linuxbsd.editor.x86_64")
imp = {}
for dp, dn, fn in os.walk(M):
    if ".godot" in dp: continue
    for f in fn:
        if f.endswith(".import"):
            src = os.path.join(dp, f[:-7])
            for m in re.finditer(r'path(?:\.\w+)?="res://\.godot/imported/([^"]+)"', open(os.path.join(dp, f), encoding="utf-8", errors="ignore").read()):
                imp[m.group(1)] = os.path.relpath(src, M)
used = set()
for scene in ([], ["res://demo/mapview.tscn"]):
    try:
        o = subprocess.run([R, "--headless", "--verbose", "--path", M, "--quit-after", "150"] + scene, capture_output=True, text=True, timeout=600)
    except subprocess.TimeoutExpired as e:
        o = e
    txt = (o.stdout or "") + (o.stderr or "") if hasattr(o, "stdout") and not isinstance(o.stdout, bytes) else ""
    for m in re.finditer(r"Loading resource: res://(\S+)", txt):
        p = m.group(1)
        if p.startswith(".godot/imported/"):
            q = imp.get(p[len(".godot/imported/"):])
            if q: used.add(q)
        else:
            used.add(p)
for dp, dn, fn in os.walk(M):
    if "assets" in dp.split(os.sep)[len(M.split(os.sep)):][:1] or ".godot" in dp: continue
    for f in fn:
        if f.endswith(".gd"):
            for m in re.finditer(r'"res://(assets/[^"%$]+\.\w+)"', open(os.path.join(dp, f), encoding="utf-8").read()):
                used.add(m.group(1))
out = set()
for u in used:
    if not u.startswith("assets/"): continue
    out.add(u)
    if u.endswith(".gltf"):       # gltf بخامات خارجية: كل مجلده
        d = os.path.dirname(u)
        for dp, dn, fn in os.walk(os.path.join(M, d)):
            for f in fn:
                if not f.endswith(".import"): out.add(os.path.relpath(os.path.join(dp, f), M))
open(os.path.join(ROOT, "tools/apk_used.txt"), "w").write("\n".join(sorted(out)) + "\n")
tot = sum(os.path.getsize(os.path.join(M, f)) for f in out if os.path.exists(os.path.join(M, f)))
print(len(out), "ملف", round(tot / 1e6), "MB")
