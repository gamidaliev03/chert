#!/bin/sh
# Verify the ambulance, garage, independent debt and purchased car in one slot.
set -eu
root=$(cd "$(dirname "$0")/../.." && pwd)
destination=${CHERT_QA_DIR:-"$root/work/qa/garage"}
godot_bin=${GODOT_BIN:-godot}
scratch=$(mktemp -d "${TMPDIR:-/tmp}/chert-garage-XXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/game" "$destination"
rsync -a --exclude=.godot "$root/game/" "$scratch/game/"
cp "$root/tools/chert/qa/garage_route.gd" "$scratch/game/route.gd"
# Use the production slot format in a test-only application-data directory.
python3 - "$scratch/game/project.godot" <<'PY'
from pathlib import Path
import re,sys
p=Path(sys.argv[1])
s,n=re.subn(r'^config/name="[^"]*"$','config/name="CHERT Garage QA isolated"',p.read_text(),count=1,flags=re.M)
assert n==1
p.write_text(s)
PY
"$godot_bin" --headless --path "$scratch/game" --import >"$destination/import.log" 2>&1
"$godot_bin" --headless --path "$scratch/game" --script res://route.gd >"$destination/route.log" 2>&1
if rg -n 'SCRIPT ERROR|ERROR:' "$destination/import.log" "$destination/route.log"; then exit 1; fi
cp "$scratch/staged-save.json" "$destination/staged-save.json"
rg 'PASS|FAIL|END' "$destination/route.log"
