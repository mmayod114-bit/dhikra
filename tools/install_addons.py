#!/usr/bin/env python3
"""ينزّل إضافات GitHub إلى mirage/addons (للمحرك Redot 4.5). يُستدعى من prep.sh ومن اختبار الإضافات.
الاستخدام: install_addons.py [--probe]  (probe: يطبع ملفات الإصدار فقط)"""
import json, os, re, shutil, subprocess, sys, tempfile, zipfile, tarfile

ADDONS = [
    # (اسم, مستودع, نمط اسم الملف المفضّل, فئات للتحقق)
    ("terrain_3d", "TokisanGames/Terrain3D", r"(?i)terrain3d.*\.zip$", ["Terrain3D"]),
        ("effekseer", "effekseer/EffekseerForGodot4", r"(?i)\.zip$", ["EffekseerEmitter3D"]),
    ("limboai", "limbonaut/limboai", r"(?i)limboai.*gdextension.*\.zip$|limboai.*\.zip$", ["BTPlayer"]),
    ("scatter", "HungryProton/scatter", r"(?i)\.zip$", []),
    ("phantom_camera", "ramokz/phantom-camera", r"(?i)\.zip$", []),
]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mirage")

def gh(*a):
    return subprocess.run(["gh", "api", *a], capture_output=True, text=True)

def compat_ok(root):
    """يقبل الإضافة إن كان compatibility_minimum في ملف gdextension <= 4.5."""
    for dp, dn, fn in os.walk(root):
        for f in fn:
            if f.endswith(".gdextension"):
                m = re.search(r'compatibility_minimum\s*=\s*"?4\.(\d+)', open(os.path.join(dp, f), encoding="utf-8", errors="ignore").read())
                if m and int(m.group(1)) > 5:
                    return False
    return True

def fetch(url, dst, accept=True):
    cmd = ["gh", "api"] + (["-H", "Accept: application/octet-stream"] if accept else []) + [url]
    with open(dst, "wb") as f:
        subprocess.run(cmd, stdout=f)

def main():
    probe = "--probe" in sys.argv
    for name, repo, pat, _ in ADDONS:
        r = gh(f"repos/{repo}/releases?per_page=25")
        try:
            rels = json.loads(r.stdout)
        except Exception:
            print("[addons]", name, "تعذّر جلب الإصدارات", r.stderr[:120]); continue
        done = False
        for rel in rels:
            if rel.get("prerelease"):
                continue
            assets = rel.get("assets", [])
            cand = []
            for a in assets:
                if not re.search(pat, a["name"]) or a["size"] > 400_000_000:
                    continue
                v = re.search(r"4\.(\d+)", a["name"])
                if "gdextension" in a["name"].lower() and v and int(v.group(1)) > 5:
                    continue
                if "demo" in a["name"].lower() or "android" in a["name"].lower() or "dotnet" in a["name"].lower():
                    continue
                cand.append(a)
            use_src = False
            if not cand:
                if assets:
                    continue  # إصدار بملفات لا تناسبنا (مثلاً محرك مخصّص)
                use_src = True
            tmp = tempfile.mkdtemp()
            zp = os.path.join(tmp, "a.zip")
            if use_src:
                fetch(rel["zipball_url"].replace("https://api.github.com/", ""), zp, accept=False)
            else:
                fetch(cand[0]["url"], zp)
            try:
                with zipfile.ZipFile(zp) as z:
                    z.extractall(os.path.join(tmp, "x"))
            except Exception as e:
                shutil.rmtree(tmp, ignore_errors=True); continue
            if not compat_ok(os.path.join(tmp, "x")):
                shutil.rmtree(tmp, ignore_errors=True); continue
            dest = os.path.join(ROOT, "addons")
            os.makedirs(dest, exist_ok=True)
            n = 0
            for dp, dn, fn in os.walk(os.path.join(tmp, "x")):
                if os.path.basename(dp) == "addons":
                    for d in os.listdir(dp):
                        shutil.rmtree(os.path.join(dest, d), ignore_errors=True)
                        shutil.copytree(os.path.join(dp, d), os.path.join(dest, d)); n += 1
                    break
            print(f"[addons] {name}: {rel['tag_name']} ثُبّتت {n} إضافة ({'مصدر' if use_src else cand[0]['name']})")
            shutil.rmtree(tmp, ignore_errors=True)
            done = n > 0
            if done:
                break
        if not done:
            print("[addons]", name, "لا إصدار متوافق مع 4.5")

if __name__ == "__main__":
    main()
