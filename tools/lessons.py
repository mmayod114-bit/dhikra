#!/usr/bin/env python3
"""يدرس سجلات الرسم (ci_out/render_tail.log وimp_tail.log) ويضيف أي خطأ جديد إلى tools/lessons.json
كي يلتقطه preflight لاحقًا. بلا حصة. الاستدعاء: python3 tools/lessons.py"""
import json, os, re
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = os.path.join(R, "tools/lessons.json")
ls = json.load(open(L)) if os.path.exists(L) else []
seen = {x["why"] for x in ls}
new = []
for lg in ("ci_out/render_tail.log", "ci_out/imp_tail.log"):
    p = os.path.join(R, lg)
    if not os.path.exists(p): continue
    for l in open(p, encoding="utf-8", errors="ignore"):
        if "SCRIPT ERROR" in l or "Invalid call" in l or "Nonexistent function" in l:
            w = l.strip()[:150]
            if w not in seen: seen.add(w); new.append({"pattern": r"(?!x)x", "why": w})
ls += new
json.dump(ls, open(L, "w"), ensure_ascii=False, indent=1)
print("دروس جديدة:", len(new))

# ---- تشخيص تشغيل فاشل على GitHub: python3 tools/lessons.py run <workflow> ----
import subprocess, sys
if len(sys.argv) > 2 and sys.argv[1] == "run":
    wf = sys.argv[2]
    g = lambda a: subprocess.run(["gh", "api"] + a, capture_output=True, text=True).stdout.strip()
    rid = g([f"repos/mmayod114-bit/dhikra/actions/workflows/{wf}.yml/runs?per_page=1", "--jq", ".workflow_runs[0].id"])
    step = g([f"repos/mmayod114-bit/dhikra/actions/runs/{rid}/jobs", "--jq", '.jobs[0].steps[]|select(.conclusion=="failure")|.name'])
    jid = g([f"repos/mmayod114-bit/dhikra/actions/runs/{rid}/jobs", "--jq", ".jobs[0].id"])
    log = g([f"repos/mmayod114-bit/dhikra/actions/jobs/{jid}/logs"])
    errs = [l[29:200] for l in log.splitlines() if re.search(r"\berror:|fatal:|##\[error\]|Traceback|Error:", l) and "Deprecat" not in l][-6:]
    print("خطوة فاشلة:", step.splitlines()[:2]); [print(" ", e) for e in errs]
    ls2 = json.load(open(L)) if os.path.exists(L) else []
    w = f"[{wf}] {step.splitlines()[0] if step else ''} :: {errs[-2] if len(errs) > 1 else ''}"[:200]
    if errs and w not in {x["why"] for x in ls2}:
        ls2.append({"pattern": r"(?!x)x", "why": w, "seen": True}); json.dump(ls2, open(L, "w"), ensure_ascii=False, indent=1)
