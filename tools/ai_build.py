#!/usr/bin/env python3
"""مصنع وحدات GDScript بفريق Gemini: يقرأ مواصفة tools/ai_specs/<اسم>.md، يطلب الكود كاملًا، يفحصه بمحرك Redot (--check-only)،
ويعيد الأخطاء لـGemini حتى ينجح (حتى 6 جولات)، ثم يكتب الملفات في mirage/lib. الاستدعاء: ai_build.py <اسم_المواصفة>"""
import os, re, subprocess, sys, pathlib
sys.path.insert(0, os.path.dirname(__file__))
from ai_team import ask_gemini, RULES
ROOT = pathlib.Path(__file__).resolve().parent.parent
R = os.environ.get("REDOT", str(ROOT / "redot.linuxbsd.editor.x86_64"))
name = sys.argv[1]
spec = (ROOT / f"tools/ai_specs/{name}.md").read_text(encoding="utf8")
mandate = (ROOT / "ai/MANDATE.md").read_text(encoding="utf8")
SYS = ("أنت مطوّر GDScript أول لمحرك Redot/Godot 4.5. فكّر بعمق وسلّم كودًا كاملًا بلا نقص ولا TODO ولا رموز مخترعة، يُفحص بالمحرك فعلًا.\n"
       "صيغة الإخراج الإلزامية: لكل ملف سطر `### FILE: mirage/lib/<اسم>.gd` ثم كتلة ```gdscript كاملة. لا شرح خارج الكتل إلا سطرين في النهاية.\n"
       "GDScript 4.5: ابدأ بـ extends، استخدم class_name، أنواع صريحة، لا تستعمل خاصيات غير موجودة، تجنب الاستنتاج المبهم (Variant) في التعبيرات المصنفة.\n\n" + RULES + "\n\n" + mandate)


def parse(txt):
    files = {}
    for m in re.finditer(r"###\s*FILE:\s*(\S+)\s*\n```(?:gdscript|gd)?\n(.*?)```", txt, re.S):
        p = m.group(1).strip().lstrip("/")
        if p.startswith("mirage/lib/") and p.endswith(".gd") and ".." not in p:
            files[p] = m.group(2)
    return files


def check(files):
    errs = []
    for p, c in files.items():
        (ROOT / p).write_text(c, encoding="utf8")
    subprocess.run([R, "--headless", "--editor", "--quit", "--path", str(ROOT / "mirage")], capture_output=True, timeout=600)
    for p in files:
        o = subprocess.run([R, "--headless", "--path", str(ROOT / "mirage"), "--check-only", "--script", "res://" + p[len("mirage/"):]], capture_output=True, text=True, timeout=180)
        for l in (o.stdout + o.stderr).splitlines():
            if "SCRIPT ERROR" in l or "Parse Error" in l or "Compile Error" in l or ("ERROR:" in l and "leaked" not in l):
                errs.append(f"{p}: {l[:240]}")
    return errs


prompt = spec
files, errs = {}, ["لم تبدأ"]
for rnd in range(1, 7):
    ans = ask_gemini(SYS, prompt)
    if ans.startswith("⚠"):
        print("فشل Gemini:", ans[:200])
        continue
    files = parse(ans) or files
    if not files:
        prompt = spec + "\n\nالإخراج السابق لم يلتزم بالصيغة (### FILE: ثم ```gdscript). أعد الإرسال بالصيغة."
        continue
    errs = check(files)
    print(f"جولة {rnd}: {len(files)} ملف، أخطاء: {len(errs)}", flush=True)
    if not errs:
        break
    prompt = (spec + "\n\nكودك السابق أعطى هذه الأخطاء من المحرك. أصلحها كلها وأعد الملفات كاملة بالصيغة نفسها:\n" + "\n".join(errs[:25])
              + "\n\n" + "\n\n".join(f"### FILE: {p}\n```gdscript\n{c}```" for p, c in files.items()))
if errs:
    for p in files:
        (ROOT / p).unlink(missing_ok=True)
    print("فشل: لم يمرّ الفحص ->", errs[:5])
    sys.exit(1)
print("نجح:", ", ".join(files))
