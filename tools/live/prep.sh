#!/usr/bin/env bash
# تجهيز Redot في الخلفية (الأصول + الاستيراد) ثم تشغيله؛ الحالة في /tmp/live/prep.status ليراها الوكيل واللوحة.
# يعتمد حزمة assets-opt المضغوطة الجديدة (2K) للسرعة الفائقة وتوفير الذاكرة وسلاسة البث.
set -u
ROOT="$(pwd)"
st() { echo "$1" > /tmp/live/prep.status; echo "[prep] $(date +%T) $1"; }
(
st "تنزيل المحرك"
curl -sL -o g.zip https://github.com/Redot-Engine/redot-engine/releases/download/redot-26.3-stable/Redot_v26.3-stable_linux_x64.zip && unzip -qo g.zip && chmod +x redot.linuxbsd.editor.x86_64
) &
sudo rm -rf /usr/local/lib/android /opt/ghc /usr/share/dotnet /opt/hostedtoolcache/CodeQL /usr/local/.ghcup 2>/dev/null &
REPO_SLUG="${GITHUB_REPOSITORY:-mmayod114-bit/dhikra}"
TAGS="assets-opt"
STAMP="$( { gh api repos/$REPO_SLUG/releases/tags/assets-opt --jq '[.assets[]|.name+":"+(.size|tostring)]|join(",")' 2>/dev/null; git ls-remote origin assets-core 2>/dev/null; } | md5sum | cut -c1-12 )"
STAMP="$(echo "${STAMP}ph5" | md5sum | cut -c1-12)"
echo "[prep] بصمة الأصول المحسنة: $STAMP"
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
st "تجهيز أصول النسخة المحسنة (assets-opt)"
mkdir -p mirage/assets/lib /tmp/zips
gh release download assets-opt -D /tmp/zips --clobber -p '*.tgz' >/dev/null 2>&1 || true
for z in /tmp/zips/*.tgz; do
  [ -f "$z" ] || continue
  tar -xzf "$z" -C mirage/assets/lib/ >/dev/null 2>&1 || true
done
rm -rf /tmp/zips
st "نماذج Poly Haven (عشب وصخور وجروف وجبال) + كهوف"
PHN="grass_bermuda_01 grass_medium_01 grass_medium_02 fern_02 dandelion_01 celandine_01 flower_gazania flower_heliophila nettle_plant periwinkle_plant boulder_01 namaqualand_boulder_02 namaqualand_boulder_04 namaqualand_boulder_06 namaqualand_cliff_01 namaqualand_cliff_02 namaqualand_rocks_01 moss_01 flower_empodium flower_stinkkruid flower_ursinia didelta_spinosa othonna_cerarioides leipoldtia_schultzei cheiridopsis_succulent crystalline_iceplant dry_branches_medium_01 bark_debris_01 dead_tree_trunk_02 namaqualand_stones_01 coast_rocks_01 coast_rocks_02 coast_rocks_03 coast_rocks_05 coast_land_rocks_02 coastal_cliff_01 coastal_cliff_02 rock_07 rock_09 mountainside"
mkdir -p /tmp/ph
for n in $PHN; do gh release download assetsph --repo "$REPO_SLUG" -p "$n.zip" -D /tmp/ph --clobber >/dev/null 2>&1 && mkdir -p "mirage/assets/lib/ph_$n" && unzip -qo "/tmp/ph/$n.zip" -d "mirage/assets/lib/ph_$n" && rm -f "/tmp/ph/$n.zip" && ( find "mirage/assets/lib/ph_$n/textures" -name '*.jpg' -exec mogrify -resize '2048x2048>' -quality 88 {} + 2>/dev/null || true ) & done
wait
gh release download assets500 --repo "$REPO_SLUG" -p 'UnrealAAAA_Part43*' -D /tmp/ph --clobber >/dev/null 2>&1 && mkdir -p mirage/assets/lib/ph_caves && unzip -qjo /tmp/ph/UnrealAAAA_Part43*.zip '*Karst_Cavern_Wall*' '*Natural_Stone_Arch*' '*Cavern_Rock_Amphitheater*' '*Tectonic_Chasm*' '*Deep_Crevasse*' -d mirage/assets/lib/ph_caves 2>/dev/null || true
rm -rf /tmp/ph
python3 tools/ph_ground.py 2>&1 | tail -9 || true
st "تجهيز الأصول (النواة)"
git fetch -q origin assets-core && mkdir -p /tmp/core && git archive origin/assets-core | tar -x -C /tmp/core
cat /tmp/core/district.glb.part* > mirage/assets/district.glb
cat /tmp/core/iii_a.tgz.part* | tar -xz -C /tmp/core && cp -r /tmp/core/iii_a500 /tmp/core/iii_a600 mirage/assets/lib/
tar -xzf /tmp/core/machines.tgz -C mirage
find mirage/assets/lib -name '*.blend' -delete
st "تحويل exr المتبقية"
pip install -q OpenEXR numpy pillow >/dev/null 2>&1 || true
python3 tools/exr_to_png.py mirage 2048 >/dev/null 2>&1 || true
wait
st "استيراد الأصول (سريع مع 2K)"
( cd mirage && timeout 2400 ../redot.linuxbsd.editor.x86_64 --headless --import --path . > /tmp/imp.log 2>&1 || true )
UPLOAD=1
fi
wait
st "تثبيت إضافات المحرك (Terrain3D / LimboAI / Scatter / PhantomCamera)"
GH_TOKEN="${GH_TOKEN:-$GITHUB_TOKEN}" python3 tools/install_addons.py 2>&1 | sed 's/^/[addons] /' | tail -8 || true
( cd mirage && timeout 600 ../redot.linuxbsd.editor.x86_64 --headless --import --path . > /tmp/imp2.log 2>&1 || true )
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
nohup /tmp/live/redot_sup.sh >/dev/null 2>&1 &
echo "جاهز" > /tmp/live/prep.status
st "جاهز (المحرك يعمل)"
exit 0
