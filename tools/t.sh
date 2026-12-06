#!/bin/bash
# Стенд: собрать базу (+ модули после --) и запустить сценарий.
#   tools/t.sh tools/scen_show.mjs
#   tools/t.sh tools/scen_show.mjs -- 40_fx.js
set -e
cd "$(dirname "$0")/.."
SCEN="$1"; shift
MODS=""
if [ "$1" = "--" ]; then shift; MODS="$@"; fi
OUT=/tmp/chert_test.html
./build.sh test $MODS > /tmp/chert_build_test.log 2>&1 || { cat /tmp/chert_build_test.log; exit 1; }
URL="file://$OUT" node tools/cdp.mjs "$SCEN"
