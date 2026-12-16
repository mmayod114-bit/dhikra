#!/usr/bin/env python3
"""mctl: لوحة تحكم واحدة لكل المهام المتكررة في مشروع mirage (ضغطة زر).
  python3 tools/mctl.py sync "رسالة"        commit + rebase + push (يتجاوز manifest المحلي)
  python3 tools/mctl.py render               يشغّل استيراد ورسم اللعبة على GitHub (mirage-render)
  python3 tools/mctl.py wait [workflow]      ينتظر آخر تشغيل (حتى 4.5 دقيقة) ثم ينزّل الصور إن وُجدت
  python3 tools/mctl.py ai "المهمة" [roles]  يكتب ai/task.md ويرفع ويشغّل فريق Gemini وينتظر ويطبع عناوين التقرير
  python3 tools/mctl.py models CAP SKIP      تنزيل نماذج Poly Haven مباشرة على GitHub
  python3 tools/mctl.py check                فحص ما قبل الرسم بلا حصة (صياغة، مسارات، دروس سابقة)
  python3 tools/mctl.py go "رسالة"           check ← sync ← render بضغطة واحدة، ويتوقف عند أي خطأ
  python3 tools/mctl.py learn                يستخرج دروسًا من سجلات الرسم الأخيرة ليمنع تكرار الأخطاء
  python3 tools/mctl.py voices               يولّد أصوات الباعة على GitHub
  python3 tools/mctl.py status               آخر تشغيل لكل workflow مهم
يطبع أسطرًا قصيرة فقط لتوفير الحصة."""
import subprocess, sys, time, json, os, pathlib
R = "mmayod114-bit/dhikra"
os.chdir(pathlib.Path(__file__).resolve().parent.parent)
TRAILER = ["-m", "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>",
           "-m", "Claude-Session: https://claude.ai/code/session_01BGmLsSjBwGNqs1CsaeoxYi"]
WF = {"render": "mirage_render", "ai": "ai_team", "models": "polyhaven_models", "guard": "ai_guard", "voices": "vendor_voices", "radio": "radio", "apk": "mirage_apk", "deploy": "deploy_worker", "console": "console_check"}

def sh(*a, check=False):
    r = subprocess.run(a, capture_output=True, text=True)
    if check and r.returncode:
        sys.exit((r.stdout + r.stderr)[-400:])
    return (r.stdout + r.stderr).strip()

def wf_id(key):
    out = sh("gh", "api", "--paginate", f"repos/{R}/actions/workflows?per_page=100", "--jq",
             f'.workflows[]|select(.path|test("{WF.get(key, key)}"))|.id')
    return out.split()[0] if out else None

def sync(msg):
    sh("git", "checkout", "mirage/assets/manifest.json")
    sh("git", "add", "-A")
    print(sh("git", "commit", "-qm", msg, *TRAILER) or "commit ok")
    sh("git", "pull", "-q", "--rebase", "--autostash", "origin", "main")
    print(sh("git", "push", "-q", "origin", "main") or "pushed")

def dispatch(key, **inputs):
    i = wf_id(key)
    if not i: sys.exit("workflow غير مفهرس بعد، أعد المحاولة بعد دقيقة")
    args = ["gh", "api", f"repos/{R}/actions/workflows/{i}/dispatches", "-f", "ref=main"]
    for k, v in inputs.items(): args += ["-f", f"inputs[{k}]={v}"]
    print(sh(*args) or f"started {key}")
    return i

def wait(key, limit=270):
    i = wf_id(key)
    t0 = time.time()
    while time.time() - t0 < limit:
        j = json.loads(sh("gh", "run", "list", "--workflow", i, "-L", "1", "--json", "status,conclusion,databaseId") or "[{}]")[0]
        if j.get("status") == "completed":
            print("DONE", j["conclusion"]); return j
        time.sleep(15)
    print("RUNNING (أعد wait)"); return None

def shots(run_id):
    sh("git", "pull", "-q", "--rebase", "--autostash", "origin", "main")
    fs = sorted(pathlib.Path("ci_out").glob("*")) if pathlib.Path("ci_out").exists() else []
    print("\n".join(str(p.resolve()) for p in fs) or "لا مخرجات")
    t = pathlib.Path("ci_out/render_tail.log")
    if t.exists(): print(t.read_text(encoding="utf8", errors="ignore")[-600:])

def main():
    a = sys.argv[1:]
    if not a: print(__doc__); return
    c = a[0]
    if c == "sync": sync(a[1] if len(a) > 1 else "update")
    elif c == "render": dispatch("render")
    elif c == "wait":
        key = a[1] if len(a) > 1 else "render"
        j = wait(key)
        if j and key == "render": shots(j["databaseId"])
        if j and j.get("conclusion") == "failure":
            subprocess.run([sys.executable, "tools/lessons.py", "run", WF.get(key, key)])
    elif c == "ai":
        task = a[1]; roles = a[2] if len(a) > 2 else "story, art, research, review"
        pathlib.Path("ai/task.md").write_text(f"roles: {roles}\n{task}\n", encoding="utf8")
        sync("ai task")
        j = wait("ai", 280)
        sh("git", "pull", "-q", "--rebase", "--autostash", "origin", "main")
        print(sh("grep", "-n", "^## \\|⚠", "ai/report.md"))
    elif c == "check":
        sys.exit(subprocess.run([sys.executable, "tools/preflight.py"]).returncode)
    elif c == "go":
        # ضغطة زر: فحص → رفع → رسم (يتوقف عند أي خطأ). ثم: wait render
        if subprocess.run([sys.executable, "tools/preflight.py"]).returncode:
            print("توقّف: أصلح الأخطاء أعلاه أولًا"); sys.exit(1)
        sync(a[1] if len(a) > 1 else "update"); dispatch("render")
    elif c == "learn":
        subprocess.run([sys.executable, "tools/lessons.py"])
    elif c == "deploy": dispatch("deploy"); wait("deploy")
    elif c == "console": dispatch("console"); wait("console")
    elif c == "voices": dispatch("voices")
    elif c == "radio": dispatch("radio", step=(a[1] if len(a) > 1 else "lines"))
    elif c == "models": dispatch("models", cap=a[1], skip=a[2])
    elif c == "status":
        for k in ("render", "ai", "models"):
            i = wf_id(k)
            print(k, sh("gh", "run", "list", "--workflow", i, "-L", "1", "--json", "status,conclusion", "--jq", ".[0]|\"\\(.status) \\(.conclusion)\"") if i else "-")
    else: print(__doc__)

main()
