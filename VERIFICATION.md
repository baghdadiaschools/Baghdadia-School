# Verification · 12 December 2026

## Guest preview and sound defaults

The 49-test Flutter suite, web release build, PostgreSQL integration suites and Flutter HTTP test passed. The guest tests cover role changes, read-only server restrictions, session proof, expiry, logout and isolation from live accounts. The local browser test used the requested code, switched from student to teacher to admin, checked the default sound and volume controls in Arabic and English, and returned to Arabic sign-in on a browser reload. System volume and physical device audio were not tested.

## Reach startup

All 47 Flutter tests passed, including 14 startup tests with a simulated player. The release web build and PostgreSQL web suite passed. A local browser fixture launched the app on demand with motion enabled. The actual player reported a 3.2-second video, muted with controls hidden, then closed and revealed Arabic sign-in. The deployed video matched the original Reach.mp4 by SHA-256. With Windows animations off, the live site skipped playback and restored the dashboard. Android and iOS playback remains unverified on hardware.

## Responsive redesign

- All 33 Flutter tests passed. The sign-in test checks Arabic after logout, temporary English switching, restoring an English account, and Arabic for accounts without a saved language. Sixteen combinations cover 390, 768, 1105 and 1440 logical pixels, both languages and both themes. Each opens the three dashboards and navigates to the role's feature screens with reduced motion enabled. The tests check square action buttons in two mirrored columns, tap the first button, and open and close both drawers at each width. At 390 pixels the admin tests also drag inwards from both edges with Arabic and English selected. These widget tests use isolated test fixtures and check Flutter exceptions including layout overflows. They do not submit every form or check every possible string.
- A full-motion phone test samples staggered opacity values, holds and cancels a press, checks the icon rotation and scale targets, scrolls a hidden section into view, and checks that its reveal does not repeat. It checks opaque tile fills, 2 px borders, crisp shadow offsets, absence of backdrop filters, badge size and position with a simulated bottom safe area, last item clearance, and scroll restoration after visiting settings. A separate test checks primary button displacement and release, and verifies that badge feedback runs only on a count change with motion enabled. These tests do not measure frame rate.
- The additional phone test focuses the Arabic message composer with 150% text and a simulated keyboard. It checks that the input stays above the settings control and both remain above the keyboard.
- The release web build and HTTP/PostgreSQL suite passed, including a separate live Flutter HTTP client test. New checks cover recorded, absent and missing totals and limit activity summaries to administrators. Activity contains only editor name, action and timestamp.
- The floating controls switch language and appearance in both directions. Tests cover rapid changes during a delayed save, restoring both preferences from the test API on a widget restart, rolling back a failed write, RTL and LTR alignment, and opening full settings through the profile menu and drawer.
- Dock tests compare the position to the footer while moving in both directions across the docking point, including single-pixel steps around it. A resize test covers a short page, partial docking and a longer scrollable viewport. A swipe from the language control scrolls without changing the preference.
- Mouse and touch tests check proximity before hover reaches the tile, adjacent controls remaining still, returning to rest, touch tracking, drag cancellation, single-tap navigation and reduced motion. Tests use simulated pointers.
- Flutter analysis reported five informational notices (four SDK deprecation notices and one widget key convention), no warnings or errors. No physical-device or frame-rate testing was performed.
- Screenshots generated with the capture flag below are Flutter widget renders with fictional records. The application uses the authenticated school API. Captures are written to `mobile/build/screens`.

The optional motion capture uses a Flutter widget test with a simulated clock at 390 × 844 logical pixels. It renders 288 frames at 2× density. The 30 fps encoding rate describes the video only. The test moves a mouse across two tiles, swipes to the footer, switches appearance and language, then swipes back to the floating position. Pointer indicators are drawn for the recording only. To reproduce from `mobile` with FFmpeg on PATH, run the following commands.

```sh
flutter test --no-pub test/record_motion.dart
ffmpeg -framerate 30 -i build/motion/%04d.png -frames:v 288 -pix_fmt yuv420p -c:v libx264 -crf 17 -movflags +faststart -an build/Baghdadia.mp4
```

## QR reader

The in-app browser loaded the release site with a local test fixture. The saved-image reader decoded a PNG rendered from the Flutter credential dialog. A rotated copy on a canvas provided a simulated camera stream. The scanner recognized it, stopped the track and authenticated a test teacher against the disposable PostgreSQL database. The Chrome Flutter test runner stalled during initialization, so this check used the release bundle. Physical phone cameras, gallery selection and PNG download dialogs still require testing.

To reproduce, run the Flutter tests and web build below, then run `node test.mjs --web --qr-ui` from server. Open the loopback test URL it prints and select Scan QR code within two minutes. The fixture is installed only by the optional test runner.

## Test environment

Windows host with Flutter 3.50.3, Dart 3.14.3, Node 24.21 and real PostgreSQL 18.1. Automated checks passed at the layers described below. No Android or iOS device run took place.

## Reproduce

Install the dependencies in [README.md](README.md), including server dev dependencies. Put the Flutter bin directory on PATH. From the repository root run the following.

```sh
cd mobile
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub -r expanded --dart-define=CAPTURE=true
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --no-pub
cd ../server
npm ci
node test.mjs --web --flutter
```

The server suite creates a disposable PostgreSQL cluster on loopback port 25336, migrates it twice, starts the HTTP service on a dynamic port and runs API assertions. The --flutter flag also launches the Flutter HTTP client against that same live service. The test cluster is independent of the local school database. Use npm test for the server-only run. UI fixtures are confined to the test folder.

## Results

| Requested workflow | Evidence |
|---|---|
| 1–2. Issue and use credentials | Passed API creation, software QR encode/decode and manual login with the same issued code. Physical scanning and credential PNG download remain untested. |
| 3–4. Multiple devices | Passed concurrent QR and manual login, eight independent client sessions on one student account, single-device logout, repeat login, session proof isolation, roster counts, and sign-out across all devices. Verified two Flutter HTTP clients on one admin account and code replacement across two teacher clients. The version 1 upgrade preserved an existing session. These tests used local PostgreSQL and simulated devices. |
| 5. Tomorrow | Passed CSV preview, invalid slot rejection, publication, correct teacher and seven slots, other-section isolation and calendar holiday override. The Flutter manual editor test applied and corrected a row with Arabic digits. |
| 6. Homework | Passed section isolation, personal completion, invalid file rejection, authorized download and unauthorized denial. |
| 7. Grades | Passed score validation, teacher entry and correction, student visibility and cross-section denial. |
| 8–9. Messaging | Passed teacher and administrator conversations with the student, replies, unread count and unrelated-user denial. |
| 10–11. Announcements | Passed staff-only restrictions on receipts and downloads, whole-school delivery, administrator withdrawal and loss of file access. |
| 12. Attendance | Passed teacher entry, administrator correction, audit records and filters. The real Flutter HTTP client exported the filtered result to CSV in memory. Native file picker not exercised. |
| 13–14. Locale and appearance | Passed Arabic RTL and English LTR assertions in all roles. Verified theme choices after rebuilding the widget tree and from PostgreSQL with fresh API client instances. Native secure storage and process restarts remain untested. |
| 15–16. Revocation and authorization | Passed disable, reactivate, delete, retained attendance, last administrator protection, replacement code revocation, login throttling and direct unauthorized requests. |
| 17. AI | The student widget test tapped the disabled card and observed no navigation or additional API call. |

The original development database migration and sample seed succeeded on repeated starts. The bundled MP4 SHA-256 matched the input.

## Remaining checks before distribution

- Flutter Doctor reported no Android SDK. Android debug APK and Android bundle attempts stopped there. A Windows-target bundle attempt also lacked the Visual Studio build toolchain. Windows desktop is outside the target platforms. iOS compilation and signing require macOS with Xcode.
- Check both native targets with two physical devices. Verify camera denial and fallback, QR capture, Keychain or Keystore persistence, credential export, attachment opening, CSV saving, keyboard and safe areas. Test large Arabic and English text on a small phone and a tablet.
- Verify cold startup, the static fallback, silent mode, concurrent audio, haptics, notification deduplication, accessibility reduction and frame pacing on devices. No measured refresh-rate or audio-focus guarantee is made.
- Run production-scale and independent security reviews, exercise backup restoration, verify deployment and database retention settings, sign and distribute through school-controlled accounts.
