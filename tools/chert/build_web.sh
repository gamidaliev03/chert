#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
engine="${GODOT:-godot}"
target="${1:?Укажите каталог веб-сборки}"
stamp="${2:-$(git -C "$repo" rev-parse --short=12 HEAD 2>/dev/null || printf '%s' local)}"
[[ "$stamp" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] || { echo "Неверный номер сборки"; exit 2; }
mkdir -p "$target"
target="$(cd "$target" && pwd)"
versioned="$target/builds/$stamp"
mkdir -p "$versioned"

# An isolated project name and user profile protect the player's actual save files.
args=(--engine "$engine" --release "$versioned/index.html")
if [[ -n "${CHERT_TEST_LOGS:-}" ]]; then
    args+=(--logs "$CHERT_TEST_LOGS")
fi
python3 "$repo/tools/chert/check_game.py" "${args[@]}"
if [[ -n "${3:-}" ]]; then
    python3 "$repo/tools/chert/one_file.py" "$versioned" "$3"
fi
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
