#!/usr/bin/env bash
set -euo pipefail
unset DATABASE_URL RUNTIME_DATABASE_URL PEPPER INITIAL_ADMIN_CODE GUEST_CODE_HASH ORIGIN_SECRET
npm ci --prefix server --omit=dev --ignore-scripts
node --test server/guard.test.mjs edge/worker.test.mjs
sdk="$(mktemp -d)/flutter"
git clone --depth 1 --branch 3.50.3 https://github.com/flutter/flutter.git "$sdk"
test "$(git -C "$sdk" rev-parse HEAD)" = "493b58a7f990b9f69491a0116208c713946ece77"
export PATH="$sdk/bin:$PATH"
export CI=true
cd mobile
flutter config --no-analytics
flutter pub get --enforce-lockfile
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --no-pub
