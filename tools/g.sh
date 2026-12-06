#!/bin/bash
# Полная игра: собрать chert.html и запустить сценарий.
#   tools/g.sh tools/scen_game.mjs
set -e
cd "$(dirname "$0")/.."
./build.sh > /tmp/chert_build_game_$(basename "$PWD").log 2>&1 || { cat /tmp/chert_build_game_$(basename "$PWD").log; exit 1; }
URL="file://$PWD/chert.html" node tools/cdp.mjs "$1"