#!/bin/bash
# Сборка игры «ЧЁРТ».
#   ./build.sh                      — полная игра одним файлом -> chert.html
#   ./build.sh web                  — веб-версия для GitHub Pages -> index.html + assets.js
#   ./build.sh test <файлы...>      — база + перечисленные модули + стенд -> /tmp/chert_test.html
#   ./build.sh base                 — только база + стенд -> /tmp/chert_test.html
set -e
cd "$(dirname "$0")"
ASSETS=""; [ -f src/05_assets.js ] && ASSETS="src/05_assets.js"
HEAD=src/00_head.html
if [ -f vendor/three.min.js ]; then
  HEAD="/tmp/chert_head_$(basename "$PWD").html"
  python3 tools/inline_head.py "$HEAD" > /dev/null
fi
BASE="src/10_core.js src/20_audio.js src/30_terrain.js src/32_flora.js src/34_islands.js src/36_town.js src/38_islands.js src/39_meshes.js src/40_fx.js src/42_physics.js"
GAME="src/35_places.js src/44_items.js src/46_car.js src/48_events.js src/50_chars.js src/52_ai.js src/54_fauna.js src/58_llm.js src/60_economy.js src/62_missions.js src/66_jobs.js src/66_leisure.js src/37_venues.js src/41_tracks.js src/45_weapons.js src/70_ui.js src/80_main.js"
SRC="$ASSETS $BASE"
for f in $GAME; do [ -f "$f" ] && SRC="$SRC $f"; done
check() {
  node -e 'const fs=require("fs");const h=fs.readFileSync(process.argv[1],"utf8");const a=h.lastIndexOf("<script>");const b=h.indexOf("</script>",a);fs.writeFileSync("/tmp/chert_check.js",h.slice(a+8,b));' "$1"
  node --check /tmp/chert_check.js
  echo "OK: $1 ($(wc -c < "$1" | tr -d ' ') байт)"
}
if [ "$1" = "test" ] || [ "$1" = "base" ]; then
  shift
  EXTRA=""
  for f in "$@"; do [ -f "src/$f" ] && EXTRA="$EXTRA src/$f"; done
  cat $HEAD $ASSETS $BASE $EXTRA tools/skel.js src/99_tail.html > /tmp/chert_test.html
  check /tmp/chert_test.html
elif [ "$1" = "web" ]; then
  python3 tools/web_build.py index.html assets.js $SRC
  check index.html
else
  cat $HEAD $SRC src/99_tail.html > chert.html
  check chert.html
fi
