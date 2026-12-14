#!/usr/bin/env python3
"""فحص ما قبل الرسم: بلا حصة ولا GitHub. يمنع الأخطاء قبل أن تكلّف وقتًا.
1) ai_guard  2) فحص صياغة كل سكربتات GDScript بمحرك Redot (--check-only)
3) وجود الملفات المشار إليها res:// 4) أنماط أخطاء معروفة في tools/lessons.json
الاستدعاء: python3 tools/preflight.py [--fast]   الخروج 1 عند أي خطأ."""
import json, os, re, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = os.path.join(ROOT, "mirage")
R = "/home/claude/gd/redot.linuxbsd.editor.x86_64"
bad = []

def step(n): print("▸", n, flush=True)

step("حارس الذكاء")
r = subprocess.run([sys.executable, os.path.join(ROOT, "tools/ai_guard.py")], capture_output=True, text=True)
if r.returncode: bad.append("ai_guard: " + r.stdout.strip()[:200])
r2 = subprocess.run([sys.executable, os.path.join(ROOT, "tools/shariah_ban.py")], capture_output=True, text=True, cwd=ROOT)
if r2.returncode: bad.append("شرعي: " + r2.stdout.strip()[:300])

gd = []
for d, _, fs in os.walk(M):
    if "/.godot" in d or "/assets" in d: continue
    gd += [os.path.join(d, f) for f in fs if f.endswith(".gd")]

# سجل الأصناف العامة: لو أضيف class_name جديد نحدّث الكاش (دقيقتان، بلا حصة)
cache = os.path.join(M, ".godot/global_script_class_cache.cfg")
known = open(cache, encoding="utf-8").read() if os.path.exists(cache) else ""
newc = [m.group(1) for f in gd for m in re.finditer(r"^class_name (\w+)", open(f, encoding="utf-8").read(), re.M) if m.group(1) not in known]
if newc and os.path.exists(R):
    step("تحديث سجل الأصناف: " + ", ".join(newc))
    subprocess.run([R, "--headless", "--editor", "--quit", "--path", M], capture_output=True, timeout=400)
step(f"صياغة {len(gd)} سكربت")
if os.path.exists(R):
    for f in sorted(gd):
        rel = "res://" + os.path.relpath(f, M)
        o = subprocess.run([R, "--headless", "--path", M, "--check-only", "--script", rel], capture_output=True, text=True, timeout=120)
        errs = [l for l in (o.stdout + o.stderr).splitlines() if "SCRIPT ERROR" in l or "Parse Error" in l or "Compile Error" in l]
        if errs: bad.append(f"{rel}: {errs[0][:160]}")
else:
    print("  (Redot غير موجود محليًا: تخطّي)")

step("تشغيل تجريبي للمشهد (يكشف أخطاء وقت التشغيل: خصائص خاطئة، null...)")
if os.path.exists(R):
    try:
        o = subprocess.run([R, "--headless", "--path", M, "--quit-after", "90"], capture_output=True, text=True, timeout=240)
        rt = [l for l in (o.stdout + o.stderr).splitlines() if "SCRIPT ERROR" in l]
        for l in rt[:3]: bad.append("تشغيل: " + l[:180])
    except subprocess.TimeoutExpired:
        bad.append("تشغيل: انتهت المهلة")

step("المسارات res://")
ok_ext = (".gd", ".json", ".gdshader", ".tscn", ".wav", ".glb", ".png", ".hdr", ".exr", ".jpg")
for f in gd:
    for m in re.finditer(r'"res://([^"%$]+?)"', open(f, encoding="utf-8").read()):
        p = m.group(1)
        if not p.endswith(ok_ext) or "assets/" in p or "audio/" in p or p in ("data/radio_lines.json",): continue
        if not os.path.exists(os.path.join(M, p)):
            bad.append(f"مسار مفقود {p} في {os.path.relpath(f, M)}")

step("فحص مسارات العمل (actionlint)")
MINE = ("ai_build", "mirage_render", "mirage_apk", "radio", "vendor_voices", "ai_team", "polyhaven_models", "ai_guard")
wf = sorted(os.path.join(ROOT, ".github/workflows", f) for f in os.listdir(os.path.join(ROOT, ".github/workflows")) if f.endswith(".yml") and f[:-4] in MINE)
try:
    o = subprocess.run(["actionlint", "-shellcheck=", "-pyflakes="] + wf, capture_output=True, text=True, timeout=120)
    for l in o.stdout.splitlines()[:8]: bad.append("workflow: " + l[:200])
except FileNotFoundError:
    print("  (actionlint غير مثبّت: pip install actionlint-py)")

step("دروس سابقة")
L = os.path.join(ROOT, "tools/lessons.json")
for ls in json.load(open(L)) if os.path.exists(L) else []:
    targets = wf if ls.get("scope") == "workflow" else gd
    for f in targets:
        t = open(f, encoding="utf-8").read()
        if re.search(ls["pattern"], t): bad.append(f"درس: {ls['why']} ({os.path.basename(f)})")

if bad:
    print("✗ أخطاء:"); [print("  -", b) for b in dict.fromkeys(bad)]; sys.exit(1)
print("✓ نظيف، آمن للرسم")
