#!/usr/bin/env bash
# تشغيل الجلسة الحيّة بسرعة: شاشة + Blender فورًا، نفق، ثم الوكيل؛ تجهيز Redot (أصول/استيراد) في الخلفية.
# متغيرات: LIVE_APPS (redot|blender|both) LIVE_MINUTES WORKER_URL ؛ الرابط وكلمة السر لا يُطبعان (السجل علني).
set -u
trap 'touch /tmp/live/finished' EXIT
ROOT="$(pwd)"
export DISPLAY=:99 REPO_DIR="$ROOT" REDOT_DIR="$ROOT" LIBGL_ALWAYS_SOFTWARE=1
APPS="${LIVE_APPS:-both}"
mkdir -p /tmp/live/gd /tmp/live/bl
cp tools/live/bl_bridge.py /tmp/live/bl_bridge.py
echo "بدء" > /tmp/live/prep.status

# تنزيل النفق بالتوازي مع تثبيت الحزم
( curl -sL -o /tmp/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 && chmod +x /tmp/cloudflared ) &
CFPID=$!
# تجهيز Redot يبدأ فورًا بالتوازي (لا يحتاج الشاشة حتى مرحلة التشغيل)
if [ "$APPS" != "blender" ]; then
  echo "== تجهيز Redot في الخلفية"
fi

echo "== تثبيت الحزم"
PK="xvfb x11vnc novnc websockify openbox xdotool ffmpeg libgl1-mesa-dri openssl"
if [ "$APPS" != "redot" ]; then PK="$PK blender"; fi
sudo apt-get update -qq >/dev/null 2>&1
sudo apt-get install -y -qq $PK >/dev/null 2>&1 || sudo apt-get install -y $PK 2>&1 | tail -3

echo "== شاشة افتراضية"
Xvfb :99 -screen 0 1366x768x24 -ac >/tmp/live/xvfb.log 2>&1 &
for i in $(seq 1 20); do xdotool getdisplaygeometry >/dev/null 2>&1 && break; sleep 0.3; done
openbox >/tmp/live/openbox.log 2>&1 &

if [ "$APPS" != "redot" ]; then
  echo "== Blender"
  BLF=""; [ -f docs/blender_live/live.blend ] && BLF="$ROOT/docs/blender_live/live.blend" && echo "استعادة عمل Blender السابق"
  nohup blender $BLF --python /tmp/live/bl_bridge.py >/tmp/live/blender.log 2>&1 &
fi
if [ "$APPS" != "blender" ]; then
  nohup bash tools/live/prep.sh >/tmp/live/prep.log 2>&1 &
fi

PW="$(openssl rand -hex 6)"
export LIVE_PW="$PW"
x11vnc -display :99 -passwd "$PW" -forever -shared -rfbport 5900 -noxdamage -wait 8 -defer 8 -nap -fs 1.0 -speeds lan -bg -o /tmp/live/x11vnc.log >/dev/null 2>&1
WSD=/usr/share/novnc; [ -d "$WSD" ] || WSD="$(dirname "$(find /usr -name vnc.html 2>/dev/null | head -1)")"
websockify --web "$WSD" 6080 localhost:5900 >/tmp/live/ws.log 2>&1 &

echo "== نفق البث"
wait $CFPID
/tmp/cloudflared tunnel --url http://localhost:6080 --no-autoupdate >/tmp/live/cf.log 2>&1 &
URL=""
for i in $(seq 1 60); do
  URL="$(grep -o 'https://[a-z0-9-]*\.trycloudflare\.com' /tmp/live/cf.log | head -1)"
  [ -n "$URL" ] && break
  sleep 1
done
if [ -z "$URL" ]; then echo "فشل إنشاء النفق"; tail -5 /tmp/live/cf.log | sed 's#https://[a-z0-9-]*\.trycloudflare\.com#<url>#g'; exit 1; fi
export LIVE_URL="$URL"
echo "النفق جاهز (الرابط مخفي)"

# فحص ذاتي في الخلفية (لا يؤخّر الوكيل)
(
  python3 -m pip install -q pillow >/dev/null 2>&1 || true
  CODE=000
  for i in $(seq 1 30); do
    CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$LIVE_URL/vnc.html")"
    [ "$CODE" = 200 ] && break
    sleep 2
  done
  echo "[self] نفق /vnc.html -> HTTP $CODE (محاولات: $i)"
  if ffmpeg -y -loglevel error -f x11grab -i :99 -frames:v 1 /tmp/live/self.png 2>/dev/null; then echo "[self] التقاط الشاشة يعمل"; else echo "[self] فشل التقاط الشاشة"; fi
  if [ "$APPS" != "redot" ]; then
    echo "result=1+1" > /tmp/live/bl/t.tmp && mv /tmp/live/bl/t.tmp /tmp/live/bl/t.py
    for i in $(seq 1 40); do [ -f /tmp/live/bl/t.out ] && break; sleep 0.5; done
    echo "[self] bl: $(cat /tmp/live/bl/t.out 2>/dev/null || echo 'لا ردّ')"; rm -f /tmp/live/bl/t.out
  fi
) >/tmp/live/self.log 2>&1 &
( tail -F /tmp/live/self.log /tmp/live/prep.log 2>/dev/null ) &

echo "== الوكيل"
python3 tools/live/agent.py
echo "انتهت الجلسة"
