#!/usr/bin/env bash
# يثبّت الإضافات في mirage/addons من آخر إصدار لكل مستودع (يعمل في CI فقط).
set -u
mkdir -p mirage/addons /tmp/ad
REPOS="TokisanGames/Terrain3D effekseer/EffekseerForGodot4 Zylann/godot_voxel limbonaut/limboai DmitriySalnikov/godot_debug_draw_3d"
for R in $REPOS; do
  echo "== $R"
  gh api repos/$R/releases/latest >/tmp/ad/rel.json 2>/dev/null || { echo "لا إصدار/وصول"; continue; }
  jq -r '.tag_name, (.assets[]|.name+" "+(.size|tostring))' /tmp/ad/rel.json | head -25
  D=/tmp/ad/$(basename $R); mkdir -p $D
  for N in $(jq -r '.assets[].name' /tmp/ad/rel.json | grep -i '\.zip$' | grep -vi 'demo\|source\|src\|template\|docs' ); do
    gh release download -R $R -p "$N" -D $D --clobber >/dev/null 2>&1 || continue
    unzip -qo "$D/$N" -d "$D/x_$N" 2>/dev/null || continue
    A=$(find "$D/x_$N" -maxdepth 3 -type d -name addons | head -1)
    if [ -n "$A" ]; then cp -r "$A"/* mirage/addons/ && echo "ثُبّت من $N"; fi
  done
done
# تقليل الحجم: حذف منصات لا نحتاجها (نُبقي linux وwindows وandroid)
find mirage/addons -type f \( -iname '*macos*' -o -iname '*.dylib' -o -iname '*ios*' -o -iname '*web*.wasm' \) -delete 2>/dev/null
find mirage/addons -maxdepth 2 -mindepth 1 -type d | sort
du -sh mirage/addons
