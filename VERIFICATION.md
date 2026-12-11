# Verification · 11 December 2026

Windows host with Flutter 3.50.3, Dart 3.14.3, Node 24.21 and real PostgreSQL 18.1. Automated checks passed at the layers described below. No Android or iOS device run took place.

## Reproduce

Install the dependencies in [README.md](README.md), including server dev dependencies. Put the Flutter bin directory on PATH. From the repository root run the following.

```sh
cd mobile
flutter pub get
flutter analyze --no-pub
flutter test --no-pub -r expanded
cd ../server
npm ci
npm run verify
```

The server suite creates a disposable PostgreSQL cluster on loopback port 25336, migrates it twice, starts the HTTP service on a dynamic port and runs API assertions. The verify command also launches the Flutter HTTP client against that same live service. The test cluster is independent of the local school database. Use npm test for the server-only run. The five standard Flutter tests include isolated UI fixtures, which are confined to the test folder.

## Results

| Requested workflow | Evidence |
|---|---|
| 1–2. Issue and use credentials | Passed API creation, software QR encode/decode and manual login with the same issued code. Physical scanning and credential PNG download remain untested. |
| 3–4. Enrollment and transfer | Passed second-device rejection after logout, administrator reset, old session rejection and enrollment with a new secret. |
| 5. Tomorrow | Passed CSV preview, invalid slot rejection, publication, correct teacher and seven slots, other-section isolation and calendar holiday override. The Flutter manual editor test applied and corrected a row with Arabic digits. |
| 6. Homework | Passed section isolation, personal completion, invalid file rejection, authorized download and unauthorized denial. |
| 7. Grades | Passed score validation, teacher entry and correction, student visibility and cross-section denial. |
| 8–9. Messaging | Passed teacher and administrator conversations with the student, replies, unread count and unrelated-user denial. |
| 10–11. Announcements | Passed staff-only restrictions on receipts and downloads, whole-school delivery, administrator withdrawal and loss of file access. |
| 12. Attendance | Passed teacher entry, administrator correction, audit records and filters. The real Flutter HTTP client exported the filtered result to CSV in memory. Native file picker not exercised. |
| 13–14. Locale and appearance | Passed Arabic RTL and English LTR assertions in all roles. Verified theme choices after rebuilding the widget tree and from PostgreSQL with fresh API client instances. Native secure storage and process restarts remain untested. |
| 15–16. Revocation and authorization | Passed disable, reactivate, delete, retained attendance, last administrator protection, replacement code revocation, login throttling and direct unauthorized requests. |
| 17. AI | The student widget test tapped the disabled card and observed no navigation or additional API call. |

The final run passed five Flutter tests, the HTTP/PostgreSQL suite and one live Flutter client test. The development database migration and sample seed succeeded on repeated starts. The bundled MP4 SHA-256 matched the input. Flutter analysis reported three informational deprecations involving the SDK Material import and localization delegate, with no errors or warnings.

## Remaining checks before distribution

- Flutter Doctor reported no Android SDK. Android debug APK and Android bundle attempts stopped there. A Windows-target bundle attempt also lacked the Visual Studio build toolchain. Windows desktop is outside the target platforms. iOS compilation and signing require macOS with Xcode.
- Check both native targets with two physical devices. Verify camera denial and fallback, QR capture, Keychain or Keystore persistence, credential export, attachment opening, CSV saving, keyboard and safe areas. Test large Arabic and English text on a small phone and a tablet.
- Verify cold startup, the static fallback, silent mode, concurrent audio, haptics, notification deduplication, accessibility reduction and frame pacing on devices. No measured refresh-rate or audio-focus guarantee is made.
- Run production-scale and independent security reviews, exercise backup restoration, configure real TLS, sign and distribute through school-controlled accounts. No deployment was performed.
