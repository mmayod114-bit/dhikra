#!/usr/bin/env bash
# تشغيل الجلسة الحيّة: شاشة افتراضية + VNC + noVNC + نفق Cloudflare + Redot/Blender + الوكيل
# متغيرات: LIVE_APPS (redot|blender|both) LIVE_MINUTES WORKER_URL ؛ الرابط وكلمة السر لا يُطبعان (السجل علني).
set -u
ROOT="$(pwd)"
export DISPLAY=:99 REPO_DIR="$ROOT" REDOT_DIR="$ROOT" LIBGL_ALWAYS_SOFTWARE=1
APPS="${LIVE_APPS:-both}"
mkdir -p /tmp/live/gd /tmp/live/bl
cp tools/live/bl_bridge.py /tmp/live/bl_bridge.py

echo "== تثبيت الحزم"
PK="xvfb x11vnc novnc websockify openbox xdotool ffmpeg libgl1-mesa-dri openssl"
[ "$APPS" != "redot" ] && PK="$PK blender"
sudo apt-get update -qq >/dev/null 2>&1
sudo apt-get install -y -qq $PK >/dev/null 2>&1 || sudo apt-get install -y $PK 2>&1 | tail -3

echo "== شاشة افتراضية"
Xvfb :99 -screen 0 1366x768x24 -ac >/tmp/live/xvfb.log 2>&1 &
sleep 2
openbox >/tmp/live/openbox.log 2>&1 &

PW="$(openssl rand -hex 6)"
echo "::add-mask::$PW"
export LIVE_PW="$PW"
x11vnc -display :99 -passwd "$PW" -forever -shared -rfbport 5900 -noxdamage -bg -o /tmp/live/x11vnc.log >/dev/null 2>&1
WSD=/usr/share/novnc; [ -d "$WSD" ] || WSD="$(dirname "$(find /usr -name vnc.html 2>/dev/null | head -1)")"
websockify --web "$WSD" 6080 localhost:5900 >/tmp/live/ws.log 2>&1 &

echo "== نفق البث"
curl -sL -o /tmp/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 && chmod +x /tmp/cloudflared
/tmp/cloudflared tunnel --url http://localhost:6080 --no-autoupdate >/tmp/live/cf.log 2>&1 &
URL=""
for i in $(seq 1 45); do
  URL="$(grep -o 'https://[a-z0-9-]*\.trycloudflare\.com' /tmp/live/cf.log | head -1)"
  [ -n "$URL" ] && break
  sleep 2
done
if [ -z "$URL" ]; then echo "فشل إنشاء النفق"; tail -5 /tmp/live/cf.log | sed 's#https://[a-z0-9-]*\.trycloudflare\.com#<url>#g'; exit 1; fi
export LIVE_URL="$URL"
echo "النفق جاهز (الرابط مخفي)"

if [ "$APPS" != "blender" ]; then
  echo "== جسر Redot"
  mkdir -p mirage/addons
  rm -rf mirage/addons/live_bridge && cp -r tools/live/live_bridge mirage/addons/live_bridge
  python3 - <<'PY'
import re
p = "mirage/project.godot"
s = open(p, encoding="utf-8").read()
plug = 'enabled=PackedStringArray("res://addons/live_bridge/plugin.cfg")'
if "[editor_plugins]" in s:
    if "live_bridge" not in s:
        s = re.sub(r"\[editor_plugins\]\n", "[editor_plugins]\n\n" + plug + "\n", s, 1)
else:
    s += "\n[editor_plugins]\n\n" + plug + "\n"
open(p, "w", encoding="utf-8").write(s)
PY
  git update-index --skip-worktree mirage/project.godot 2>/dev/null || true
  printf 'mirage/addons/live_bridge/\nredot.linuxbsd.editor.x86_64\ng.zip\n' >> .git/info/exclude
  nohup "$ROOT/redot.linuxbsd.editor.x86_64" --editor --maximized --path "$ROOT/mirage" --rendering-driver opengl3 >/tmp/live/redot.log 2>&1 &
fi
if [ "$APPS" != "redot" ]; then
  echo "== Blender"
  nohup blender --python /tmp/live/bl_bridge.py >/tmp/live/blender.log 2>&1 &
fi
sleep 8
echo "== فحص ذاتي"
python3 -m pip install -q pillow 2>/dev/null || true
sleep 12
echo "اتصالات النفق المسجّلة: $(grep -c 'Registered tunnel connection' /tmp/live/cf.log)"
CODE=000
for i in $(seq 1 20); do
  CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "$LIVE_URL/vnc.html")"
  [ "$CODE" = 200 ] && break
  sleep 5
done
echo "نفق /vnc.html -> HTTP $CODE (محاولات: $i)"
WSC="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 http://localhost:6080/vnc.html)"; echo "محلي noVNC -> HTTP $WSC"
if ffmpeg -y -loglevel error -f x11grab -i :99 -frames:v 1 /tmp/live/self.png 2>/dev/null; then
  python3 - <<'PY'
try:
    from PIL import Image
    im = Image.open("/tmp/live/self.png").convert("L").resize((64, 36))
    v = list(im.getdata()); print("لقطة الشاشة: متوسط السطوع %.1f، تباين %d" % (sum(v) / len(v), max(v) - min(v)))
except Exception as e:
    print("PIL غير متاح:", e)
PY
else echo "فشل التقاط الشاشة"; fi
if [ "$APPS" != "redot" ]; then
  echo "bl: $(echo "result=1+1" > /tmp/live/bl/t.tmp && mv /tmp/live/bl/t.tmp /tmp/live/bl/t.py; for i in $(seq 1 20); do [ -f /tmp/live/bl/t.out ] && break; sleep 0.5; done; cat /tmp/live/bl/t.out 2>/dev/null || echo 'لا ردّ'; rm -f /tmp/live/bl/t.out)"
  tail -3 /tmp/live/blender.log | cut -c1-160
fi
if [ "$APPS" != "blender" ]; then
  printf 'extends RefCounted\nfunc run(ed):\n\treturn "gd-ok " + str(Engine.get_version_info().get("string", ""))\n' > /tmp/live/gd/t.tmp && mv /tmp/live/gd/t.tmp /tmp/live/gd/t.gd
  for i in $(seq 1 30); do [ -f /tmp/live/gd/t.out ] && break; sleep 1; done
  echo "gd: $(cat /tmp/live/gd/t.out 2>/dev/null || echo 'لا ردّ')"; tail -4 /tmp/live/redot.log | cut -c1-160
fi
echo "== الوكيل"
python3 tools/live/agent.py
echo "انتهت الجلسة"
