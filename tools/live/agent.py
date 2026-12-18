#!/usr/bin/env python3
"""وكيل الجلسة الحيّة: يعمل على جهاز GitHub، يسجّل نفسه عند لوحة التحكم بهوية OIDC،
ثم يستطلع الأوامر (لقطة، سكربت، كتابة ملف، GDScript داخل Redot، بايثون داخل Blender، xdotool، رفع) وينفّذها ويرجع النتائج.
متغيرات: WORKER_URL, LIVE_URL (رابط البث), LIVE_PW, LIVE_APPS, LIVE_MINUTES, DISPLAY, REPO_DIR, GH_TOKEN."""
import base64, json, os, pathlib, re, shlex, subprocess, sys, time, traceback, urllib.request, urllib.error

W = os.environ.get("WORKER_URL", "").rstrip("/")
REPO = os.environ.get("REPO_DIR", os.getcwd())
DISP = os.environ.get("DISPLAY", ":99")
GHT = os.environ.get("GH_TOKEN", "")
GH_REPO = os.environ.get("GITHUB_REPOSITORY", "mmayod114-bit/dhikra")
LIVE = pathlib.Path("/tmp/live")
PROTECTED = re.compile(r"^(\.git/|\.github/workflows/live_session\.yml$|mirage/assets/|mirage/\.godot/|tools/live/)")
PUSHABLE = re.compile(r"^(mirage|tools|ai|docs|demo|\.github/workflows)/")
UA = "Mozilla/5.0 live-agent"


def log(*a):
    print("[live]", *a, flush=True)


def post(path, obj, tok="", timeout=30):
    req = urllib.request.Request(W + "/console/live/" + path, json.dumps(obj).encode(), {"content-type": "application/json", "x-live": tok, "user-agent": UA})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode())


def oidc():
    u = os.environ["ACTIONS_ID_TOKEN_REQUEST_URL"] + "&audience=zaytouna-console"
    req = urllib.request.Request(u, headers={"Authorization": "Bearer " + os.environ["ACTIONS_ID_TOKEN_REQUEST_TOKEN"], "user-agent": UA})
    return json.loads(urllib.request.urlopen(req, timeout=30).read().decode())["value"]


def mask(s):
    s = str(s)
    for secret in (GHT, os.environ.get("LIVE_PW", "")):
        if secret and len(secret) > 6:
            s = s.replace(secret, "***")
    return s


def env():
    e = dict(os.environ)
    e["DISPLAY"] = DISP
    e.pop("GH_TOKEN", None)
    e.pop("ACTIONS_ID_TOKEN_REQUEST_TOKEN", None)
    return e


def run(cmd, timeout=60, cwd=None, shell=True):
    try:
        p = subprocess.run(cmd, shell=shell, cwd=cwd or REPO, env=env(), capture_output=True, timeout=timeout)
        out = (p.stdout + p.stderr).decode("utf-8", "replace")
        return p.returncode == 0, mask(out[-6000:]), p.returncode
    except subprocess.TimeoutExpired as e:
        return False, mask(((e.stdout or b"") + (e.stderr or b"")).decode("utf-8", "replace")[-3000:]) + "\n[انتهت المهلة %ds]" % timeout, 124


def safe_rel(p):
    p = str(p).replace("\\", "/").lstrip("/")
    if ".." in p.split("/") or not p:
        raise ValueError("مسار غير صالح")
    return p


def bridge(dirn, ext, code, timeout):
    d = LIVE / dirn
    d.mkdir(parents=True, exist_ok=True)
    cid = "c%d" % int(time.time() * 1000)
    tmp = d / (cid + ".tmp")
    tmp.write_text(code, encoding="utf-8")
    tmp.rename(d / (cid + "." + ext))
    out = d / (cid + ".out")
    end = time.time() + timeout
    while time.time() < end:
        if out.exists():
            time.sleep(0.05)
            t = out.read_text(encoding="utf-8", errors="replace")
            out.unlink()
            return True, t[-6000:]
        time.sleep(0.2)
    return False, "لم يصل ردّ خلال %ds — المحرر مشغول أو السكربت علّق. آخر السجل:\n%s" % (timeout, tail_log(dirn))


def tail_log(dirn):
    f = LIVE / ("redot.log" if dirn == "gd" else "blender.log")
    try:
        return mask(f.read_text(encoding="utf-8", errors="replace")[-1500:])
    except Exception:
        return "(لا سجل)"


def shot(width):
    f = LIVE / "shot.jpg"
    ok, out, _ = run("ffmpeg -y -loglevel error -f x11grab -i %s -frames:v 1 -vf scale=%d:-2 -q:v 6 %s" % (DISP, width, f), 25)
    if not ok or not f.exists():
        return {"ok": False, "err": "تعذّرت اللقطة: " + out[-300:]}
    b = f.read_bytes()
    return {"ok": True, "out": "لقطة %dKB" % (len(b) // 1024), "img": base64.b64encode(b).decode()}


APPS = {"redot": "Redot", "blender": "Blender"}


def launch(name, file=""):
    if name == "redot":
        run("pkill -f redot.linuxbsd || true", 10)
        time.sleep(1)
        subprocess.Popen("nohup %s/redot.linuxbsd.editor.x86_64 --editor --path %s/mirage --rendering-driver opengl3 > /tmp/live/redot.log 2>&1 &" % (os.environ.get("REDOT_DIR", REPO), REPO), shell=True, env=env())
    else:
        run("pkill -x blender || true", 10)
        time.sleep(1)
        f = (" " + shlex.quote(os.path.join(REPO, file))) if file else ""
        subprocess.Popen("nohup blender%s --python /tmp/live/bl_bridge.py > /tmp/live/blender.log 2>&1 &" % f, shell=True, env=env())


def handle(c):
    k, a = c["kind"], c.get("args", {})
    if k == "shot":
        return shot(int(a.get("width", 1000)))
    if k == "sh":
        ok, out, rc = run(a["cmd"], int(a.get("timeout", 60)))
        return {"ok": ok, "out": out, "err": "" if ok else "رمز الخروج %s" % rc}
    if k == "xdo":
        ok, out, _ = run("xdotool " + a["args"], 20)
        return {"ok": ok, "out": out or "تم"}
    if k == "read":
        p = pathlib.Path(REPO, safe_rel(a["path"]))
        if not p.is_file():
            return {"ok": False, "err": "الملف غير موجود"}
        return {"ok": True, "out": p.read_text(encoding="utf-8", errors="replace")[:9000]}
    if k == "write":
        rel = safe_rel(a["path"])
        if PROTECTED.match(rel):
            return {"ok": False, "err": "مسار محمي"}
        p = pathlib.Path(REPO, rel)
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(a["content"], encoding="utf-8")
        return {"ok": True, "out": "كُتب %s (%d بايت)" % (rel, len(a["content"].encode()))}
    if k == "gd":
        code = a["code"]
        if not re.search(r"^\s*extends\s", code, re.M):
            code = "@tool\nextends RefCounted\n" + code
        ok, out = bridge("gd", "gd", code, 40)
        return {"ok": ok and not out.startswith("ERR"), "out": out}
    if k == "blender":
        ok, out = bridge("bl", "py", a["code"], 40)
        return {"ok": ok and "\nERR\n" not in out, "out": out}
    if k == "app":
        n = a.get("name", "redot")
        if a.get("action") == "focus":
            ok, out, _ = run("xdotool search --name %s | head -1 | xargs -r -I{} sh -c 'xdotool windowactivate {}; xdotool windowsize {} 1366 768; xdotool windowmove {} 0 0'" % shlex.quote(APPS[n]), 10)
            return {"ok": ok, "out": out or "تم تفعيل نافذة " + APPS[n]}
        launch(n, a.get("file", ""))
        return {"ok": True, "out": "أُعيد تشغيل " + APPS[n] + " (انتظر ~30 ثانية ثم لقطة)"}
    if k == "push":
        paths = [safe_rel(x) for x in a["paths"]]
        for x in paths:
            if PROTECTED.match(x) or not PUSHABLE.match(x):
                return {"ok": False, "err": "مسار غير مسموح بالرفع: " + x}
        g = "git -c user.name=live-session -c user.email=live@users.noreply.github.com "
        ok, out, _ = run(g + "add -- " + " ".join(shlex.quote(x) for x in paths), 60)
        if not ok:
            return {"ok": False, "err": out}
        ok, out, _ = run(g + "commit -m %s" % shlex.quote(a.get("message", "live session") + " [skip ci]"), 60)
        if not ok:
            return {"ok": False, "err": "لا تغييرات أو فشل الالتزام: " + out}
        url = "https://x-access-token:%s@github.com/%s.git" % (GHT, GH_REPO)
        ok, out, _ = run("git fetch -q --depth=60 %s main && git rebase -q --autostash FETCH_HEAD && git push -q %s HEAD:main" % (shlex.quote(url), shlex.quote(url)), 150)
        return {"ok": ok, "out": out if not ok else "رُفع: " + ", ".join(paths)}
    return {"ok": False, "err": "نوع غير معروف " + str(k)}


def main():
    minutes = int(os.environ.get("LIVE_MINUTES", "120"))
    jwt = oidc()
    h = post("hello", {"jwt": jwt, "url": os.environ["LIVE_URL"], "pw": os.environ.get("LIVE_PW", ""), "apps": os.environ.get("LIVE_APPS", ""), "minutes": minutes})
    tok = h["tok"]
    log("سُجّلت الجلسة")
    deadline = time.time() + minutes * 60
    last_active = time.time()
    fails = 0
    r = {}
    while time.time() < deadline:
        r = {}
        try:
            try:
                prep = (LIVE / "prep.status").read_text(encoding="utf-8").strip()[:120]
            except Exception:
                prep = ""
            r = post("poll", {"prep": prep}, tok, 25)
            fails = 0
            if r.get("stop"):
                log("طُلب الإيقاف")
                break
            for c in r.get("cmds", []):
                last_active = time.time()
                try:
                    res = handle(c)
                except Exception:
                    res = {"ok": False, "err": mask(traceback.format_exc()[-1500:])}
                res["id"] = c["id"]
                post("result", res, tok, 60)
        except urllib.error.HTTPError as e:
            fails += 1
            log("HTTP", e.code)
            if e.code == 401:
                break
        except Exception as e:
            fails += 1
            log("خطأ اتصال", str(e)[:80])
        if fails > 30:
            break
        time.sleep(2 if fails else (0.05 if r.get('cmds') else 0.3))
    try:
        post("bye", {}, tok)
    except Exception:
        pass


if __name__ == "__main__":
    main()
