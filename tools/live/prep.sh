#!/usr/bin/env bash
# تجهيز Redot في الخلفية (الأصول + الاستيراد) ثم تشغيله؛ الحالة في /tmp/live/prep.status ليراها الوكيل واللوحة.
set -u
ROOT="$(pwd)"
st() { echo "$1" > /tmp/live/prep.status; echo "[prep] $(date +%T) $1"; }
(
st "تنزيل المحرك"
curl -sL -o g.zip https://github.com/Redot-Engine/redot-engine/releases/download/redot-26.3-stable/Redot_v26.3-stable_linux_x64.zip && unzip -qo g.zip && chmod +x redot.linuxbsd.editor.x86_64
) &
sudo rm -rf /usr/local/lib/android /opt/ghc /usr/share/dotnet /opt/hostedtoolcache/CodeQL /usr/local/.ghcup 2>/dev/null &
REPO_SLUG="${GITHUB_REPOSITORY:-mmayod114-bit/dhikra}"
TAGS="assets55 assets556 assets5 assestsii assets5566 assetsiii"
STAMP="$( { for t in $TAGS; do gh api repos/$REPO_SLUG/releases/tags/$t --jq '[.assets[]|.name+":"+(.size|tostring)]|join(",")' 2>/dev/null; done; git ls-remote origin assets-core 2>/dev/null; } | md5sum | cut -c1-12 )"
echo "[prep] بصمة الأصول: $STAMP"
FAST=0
if gh release view livecache --repo "$REPO_SLUG" --json assets --jq '.assets[].name' 2>/dev/null | grep -q "^lc-$STAMP\."; then
  st "تنزيل وفكّ الحالة الجاهزة (سريع)"
  mkdir -p /tmp/lc
  mapfile -t PARTS < <(gh release view livecache --repo "$REPO_SLUG" --json assets --jq '.assets[].name' | grep "^lc-$STAMP\." | sort)
  dl() { gh release download livecache --repo "$REPO_SLUG" -p "$1" -D /tmp/lc --clobber >/dev/null 2>&1; }
  stream() {
    local i=0 n=${#PARTS[@]} j
    for j in 0 1 2; do [ $j -lt $n ] && dl "${PARTS[$j]}" & done   # نبدأ بثلاثة أجزاء بالتوازي
    while [ $i -lt $n ]; do
      while [ ! -f "/tmp/lc/${PARTS[$i]}" ] || pgrep -f "release download livecache.*${PARTS[$i]}" >/dev/null; do sleep 0.5; done
      [ $((i+3)) -lt $n ] && dl "${PARTS[$((i+3))]}" &
      cat "/tmp/lc/${PARTS[$i]}"; rm -f "/tmp/lc/${PARTS[$i]}"
      i=$((i+1))
    done
  }
  if [ "${#PARTS[@]}" -gt 0 ] && stream | tar -x -C "$ROOT" 2>/dev/null; then FAST=1; else echo "[prep] فشل فكّ الحالة الجاهزة؛ نعود للمسار الكامل"; fi
  rm -rf /tmp/lc
  st "الحالة الجاهزة فُكّت ($FAST)"
fi
if [ "$FAST" != 1 ]; then
st "تجهيز الأصول"
n=0
for t in assets55 assets556 assets5 assestsii assets5566 assetsiii; do
  rm -rf /tmp/zips; mkdir -p /tmp/zips
  gh release download "$t" -D /tmp/zips --clobber -p '*.zip' -p '*.exr' -p '*.hdr' >/dev/null 2>&1 || true
  if [ "$t" = assetsiii ]; then
    for z in /tmp/zips/*.zip; do [ -f "$z" ] || continue; n=$((n+1)); d=mirage/assets/lib/iii_c$n/p; mkdir -p $d; unzip -oq "$z" -d /tmp/x; find /tmp/x -name '*.glb' -exec cp {} $d/ \; ; rm -rf /tmp/x; done
  else
    python3 tools/pack_assets.py /tmp/zips >/dev/null 2>&1 || true
  fi
  rm -rf /tmp/zips
done
st "تجهيز الأصول (النواة)"
git fetch -q origin assets-core && mkdir -p /tmp/core && git archive origin/assets-core | tar -x -C /tmp/core
cat /tmp/core/district.glb.part* > mirage/assets/district.glb
cat /tmp/core/iii_a.tgz.part* | tar -xz -C /tmp/core && cp -r /tmp/core/iii_a500 /tmp/core/iii_a600 mirage/assets/lib/
tar -xzf /tmp/core/machines.tgz -C mirage
find mirage/assets/lib -name '*.blend' -delete
st "تحويل exr"
pip install -q OpenEXR numpy pillow >/dev/null 2>&1 || true
python3 tools/exr_to_png.py mirage 2048 >/dev/null 2>&1 || true
wait
st "استيراد الأصول (قد يطول أول مرة)"
( cd mirage && timeout 4200 ../redot.linuxbsd.editor.x86_64 --headless --import --path . > /tmp/imp.log 2>&1 || true )
UPLOAD=1
fi
wait
st "تشغيل المحرك"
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
cat > /tmp/live/redot_sup.sh <<EOS
#!/usr/bin/env bash
# مراقب Redot: يعيد التشغيل عند الإغلاق المفاجئ ويطبع السبب (ذاكرة/انهيار) في السجل
cd "$ROOT"
n=0
while true; do
  S=\$(date +%s)
  LP_NUM_THREADS=3 "$ROOT/redot.linuxbsd.editor.x86_64" --editor --maximized --path "$ROOT/mirage" --rendering-driver opengl3 >>/tmp/live/redot.log 2>&1
  rc=\$?
  echo "[redot] \$(date +%T) خرج بالرمز \$rc بعد \$((\$(date +%s)-S)) ثانية (محاولة \$n)"
  tail -30 /tmp/live/redot.log | cut -c1-200 | sed 's/^/[redot.log] /'
  free -m | sed -n 2p | sed 's/^/[mem] /'
  (dmesg 2>/dev/null || sudo dmesg 2>/dev/null) | tail -4 | sed 's/^/[dmesg] /'
  [ -f /tmp/live/stop_redot ] && break
  n=\$((n+1)); [ \$n -ge 6 ] && break
  rm -f /tmp/live/gd/*.out
  echo "جارٍ إعادة تشغيل المحرك" > /tmp/live/prep.status
  ( sleep 25; echo "جاهز" > /tmp/live/prep.status ) &
  sleep 2
done
EOS
chmod +x /tmp/live/redot_sup.sh
nohup /tmp/live/redot_sup.sh >>/tmp/live/prep.log 2>&1 &
printf 'extends RefCounted\nfunc run(ed):\n\treturn "gd-ok"\n' > /tmp/live/gd/t.tmp && mv /tmp/live/gd/t.tmp /tmp/live/gd/t.gd
for i in $(seq 1 60); do [ -f /tmp/live/gd/t.out ] && break; sleep 1; done
if [ -f /tmp/live/gd/t.out ]; then st "جاهز (المحرك يُحمّل الملفات: بطء طبيعي أول 3-5 دقائق)"; else st "المحرك لم يردّ بعد (انتظر أو أعد تشغيله)"; fi

if [ "${UPLOAD:-0}" = 1 ]; then
  (
    gh release view livecache --repo "$REPO_SLUG" >/dev/null 2>&1 || gh release create livecache --repo "$REPO_SLUG" -t livecache -n "حالة جاهزة لجلسات الورشة (تُنشأ تلقائيًا)" >/dev/null 2>&1
    for old in $(gh release view livecache --repo "$REPO_SLUG" --json assets --jq '.assets[].name' 2>/dev/null); do gh release delete-asset livecache "$old" --repo "$REPO_SLUG" -y >/dev/null 2>&1; done
    tar -c -C "$ROOT" --exclude='mirage/.godot/editor' --exclude='mirage/.godot/shader_cache' mirage/assets mirage/.godot 2>/dev/null | \
      split -b 1900M -d -a 3 --filter='f=/tmp/$FILE; cat > $f; gh release upload livecache "$f" --repo '"$REPO_SLUG"' --clobber >/dev/null 2>&1; rm -f $f' - "lc-$STAMP."
    echo "[prep] رُفعت الحالة الجاهزة للجلسات القادمة"
  ) > /tmp/live/lcup.log 2>&1 &
fi
