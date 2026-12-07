#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env_signalis.sh

flutter pub get --offline
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test

if command -v uv >/dev/null 2>&1; then
  uv run --offline --with pillow python tools/validate_brand_assets.py
fi

echo "CI checks passed"