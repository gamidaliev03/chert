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

"$engine" --headless --path "$repo/game" --editor --import
for script in "$repo"/game/tests/*_test.gd; do
    "$engine" --headless --path "$repo/game" --script "res://tests/$(basename "$script")"
done
"$engine" --headless --path "$repo/game" --export-release Pages "$versioned/index.html"
python3 - "$target" "$stamp" <<'PY'
import sys
from pathlib import Path

target, revision = Path(sys.argv[1]), sys.argv[2]
built = target / "builds" / revision
page = (built / "index.html").read_text(encoding="utf-8")
page = page.replace("<head>", f'<head>\n<base href="./builds/{revision}/">', 1)
(target / "index.html").write_text(page, encoding="utf-8")
(target / ".nojekyll").touch()
version_bytes = sum(asset.stat().st_size for asset in built.iterdir() if asset.is_file())
print(f"CHERT {revision} · {version_bytes:,} bytes · {target}")
PY
