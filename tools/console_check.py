#!/usr/bin/env python3
"""حارس لوحة /console: يفشل عند أي خطأ. يُشغَّل محليًا وفي CI (console_check.yml)."""
import subprocess, sys, re, pathlib, shutil, os
R = pathlib.Path(__file__).resolve().parent.parent
bad = []
def run(name, cmd, cwd=R, env=None):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=300, env=env)
    ok = p.returncode == 0
    print(("✓ " if ok else "✗ ") + name)
    if not ok: print((p.stdout + p.stderr)[-1500:]); bad.append(name)
node = shutil.which("node")
if not node: print("node غير موجود"); sys.exit(1)
run("صياغة consolepart.js", [node, "--check", "tools/console/consolepart.js"])
html = (R / "tools/console/index.html").read_text(encoding="utf8")
js = "\n".join(re.findall(r"<script>(.*?)</script>", html, re.S))
tmp = R / "tools/console/.ui_check.js"; tmp.write_text(js, encoding="utf8")
run("صياغة سكربت الواجهة", [node, "--check", str(tmp)]); tmp.unlink()
run("اختبارات المنطق", [node, "--no-warnings", "tools/console/test_console.js"])
npm = subprocess.run(["npm", "root", "-g"], capture_output=True, text=True).stdout.strip()
run("اختبار الواجهة في متصفح", [node, "--no-warnings", "tools/console/ui_smoke.js"], env={**os.environ, "NODE_PATH": npm})
run("بناء ثم فحص worker.js", ["bash", "-c", "node build.js >/dev/null && node --check worker.js"], cwd=R / "zaytouna")
for f in ["tools/console/consolepart.js", "tools/console/index.html", "ai/DEPUTY.md"]:
    t = (R / f).read_text(encoding="utf8")
    if re.search(r"AIza[0-9A-Za-z_-]{30,}|ghp_[0-9A-Za-z]{30,}|github_pat_[0-9A-Za-z_]{30,}", t): print("✗ سرّ مكتوب في", f); bad.append("secret " + f)
print("\nالنتيجة:", "فشل: " + ", ".join(bad) if bad else "كل شيء سليم")
sys.exit(1 if bad else 0)
