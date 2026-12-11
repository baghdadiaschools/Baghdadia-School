#!/usr/bin/env bash
set -euo pipefail
npm ci --prefix server --omit=dev
sdk="$(mktemp -d)/flutter"
git clone --depth 1 --branch 3.50.3 https://github.com/flutter/flutter.git "$sdk"
export PATH="$sdk/bin:$PATH"
export CI=true
cd mobile
flutter config --no-analytics
flutter pub get --enforce-lockfile
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --no-pub
