#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
engine="${GODOT:-godot}"
target="${1:?Укажите каталог веб-сборки}"
stamp="${2:-$(git -C "$repo" rev-parse --short=12 HEAD)}"
[[ "$stamp" =~ ^[a-zA-Z0-9._-]+$ ]]
mkdir -p "$target"
target="$(cd "$target" && pwd)"
versioned="$target/builds/$stamp"
mkdir -p "$versioned"

log="$(mktemp "${TMPDIR:-/tmp}/chert-godot.XXXXXXXX")"
trap 'rm -f "$log"' EXIT
run_godot() {
    if ! "$engine" --headless --path "$repo/game" "$@" >"$log" 2>&1; then
        cat "$log"
        return 1
    fi
    cat "$log"
    if grep -Eq '(^|[^A-Za-z])(SCRIPT ERROR|ERROR:)' "$log"; then
        return 1
    fi
}

run_godot --editor --import
for script in "$repo"/game/tests/*_test.gd; do
    run_godot --script "res://tests/$(basename "$script")"
done
run_godot --export-release Pages "$versioned/index.html"
python3 - "$target" "$stamp" <<'PY'
import gzip
import shutil
import sys
from pathlib import Path

target, revision = Path(sys.argv[1]), sys.argv[2]
built = target / "builds" / revision
page = (built / "index.html").read_text(encoding="utf-8")
wasm = built / "index.wasm"
compressed = wasm.with_suffix(".wasm.gz")
with wasm.open("rb") as source, compressed.open("wb") as target_stream:
    with gzip.GzipFile(filename="", mode="wb", fileobj=target_stream, mtime=0) as stream:
        shutil.copyfileobj(source, stream)
prefix = f'<head>\n<base href="./builds/{revision}/">\n<meta name="chert-wasm-gzip" content="true">'
page = page.replace("<head>", prefix, 1)
(target / "index.html").write_text(page, encoding="utf-8")
(target / ".nojekyll").touch()
version_bytes = sum(asset.stat().st_size for asset in built.iterdir() if asset.is_file())
print(f"CHERT {revision} · {version_bytes:,} bytes · WASM {compressed.stat().st_size:,} bytes gzip · {target}")
PY
