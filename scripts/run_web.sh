#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release --no-wasm-dry-run --dart-define="API_BASE_URL=${API_BASE_URL:-http://127.0.0.1:8000}"
exec python3 -m http.server 5080 --bind 0.0.0.0 --directory build/web
