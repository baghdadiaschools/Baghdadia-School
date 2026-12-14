# Security and release verification · 14 December 2026

Scope includes the Flutter app, Android and iOS configuration, browser helpers, Node API, SQL, package manifests, signing, repository and Render blueprint. The [operations guide](SECURITY.md) describes rollout and incident procedures. This is a source review with automated checks, not a certification or a live penetration test.

## Findings and actions

| Priority | Review finding | Change and remaining exposure |
|---|---|---|
| Critical before real records | Free database requested by the blueprint. No verified production restore or durable retention. | Documented the private backup and isolated restore procedure. Confirm the actual plan and expiry, establish durable encrypted storage, test restoration and protect PEPPER before onboarding. No backup of private data was taken. |
| High | Administrator access depended on a reusable code across multiple devices. | Added optional encrypted TOTP with reauthentication, per-session pending enrollment, expiration, replay prevention, session revocation and audit events. Enroll each admin manually. Codes shared with anyone must be replaced. No credentials were changed in the live school. |
| High | Shared owner connection could bypass DB policies. | Added row policies on five sensitive relations, scoped transaction context, restricted runtime grants and a separate optional database connection with verified TLS support. Tested using a restricted role in a temporary cluster. Production needs the separate runtime login and verification of actual grants, TLS and firewall. |
| High | Upload-size JSON parser and expensive operations were exposed before login enforcement. | Added an action allowlist, media and origin checks, small login bodies, authorization before large uploads, rate and concurrency limits, account UTC usage quotas, timeouts and bounded retries through explicit user action. Tune for shared IPs. History, thread and state responses can still grow large. Consider pagination with realistic volume tests. |
| High | Attachment checks relied on extensions and leading bytes. | Added canonical base64, name restrictions, type checks, image pixel limits, end markers and rejection of common active PDF constructs. Existing private DB storage and audience checks remain. These checks cannot establish that a document is safe. Add quarantine and malware scanning for untrusted uploads. |
| High | No independent origin lock or confirmed custom managed WAF. | Added a proxy, public asset cache allowlist, fail-closed optional shared secret gate, request controls and deployment instructions. No domain move, paid CDN, external WAF configuration or DDoS load test. Existing provider controls require separate verification. |
| High | Signing material and operational files could be packaged or tracked by accident. | Expanded ignores, separated signing keys, prohibited release cleartext, pinned Gradle checksum and Flutter commit, isolated build environment variables, locked dependencies and blocked web maps, dotfiles and backup extensions. Scan results below. Track provider and build access separately. |
| Medium | Limited browser policy and sensitive error controls. | Restricted framing, camera capabilities, form actions, MIME handling, referrers, cross-origin writes and caching. Preserved local code execution for Flutter Wasm and its required style support. No login cookies, SQL input interpolation from arbitrary identifiers, arbitrary outbound fetches, webhooks or public registration found. Same-origin script compromise is still a risk for browser sessions. |
| Medium | No budget controls, minimal monitoring. | Added a default-off server-only reservation ledger, count and storage quotas, UTC caps, duplicate blocking, event logs and a maintenance switch. No paid providers exist. No provider-level cap, remote alarm recipient or paid service enabled. |
| Medium | Privacy information and exports missing. Extra data copied to grade audit. | Added bilingual privacy information and self-only JSON export. Grade audit retains editor and time without copying feedback. Account deletion clears preferences and factor material. Older audit rows and school records remain. Operators must define retention and a verified privacy requests channel. |
| Medium | Missing names on icon controls, quiet error text, and limited accessibility coverage. | Added localized labels, stronger keyboard focus, screen-reader announcements, a semantic heading, scrollable dialogs and support for Arabic OTP digits. Existing reduced motion and layout retained. WCAG 2.2 AA remains a target. Full device testing with screen readers is outstanding. |

## Local checks

- Node 24.21.0, Flutter 3.50.3, Java 17. npm audit returned zero findings for the server lockfile. Flutter pub get --enforce-lockfile succeeded. Twelve packages have newer versions outside current constraints. No exhaustive native dependency audit. Flutter analysis yielded six informational findings around material deprecations and a missing optional widget key. The Android build warns about file_picker using the older Kotlin Gradle plugin. Revisit these before upgrading Flutter.
- Four Node guard and proxy tests passed. These use local HTTP and a simulated upstream. Both server/test.mjs and server/test.mjs --web --flutter passed on disposable PostgreSQL. Coverage includes schema upgrade, health, website and icons, login via decoded QR and manual entry, eight concurrent devices supported, session and guest isolation, assignment and audience boundaries, schedules, private files, homework, grades, messages, attendance and CSV, preferences, revocation, self-export, row policies, maintenance, upload and API caps, MFA and duplicate spend reservations. The Flutter HTTP test exercised the real local API. QR decoding used a fixture, not a phone camera.
- All 52 Flutter tests passed including responsive and motion tests. New sign-in tests used Flutter's tap label and text contrast guidelines in both languages and themes at 390 × 844, Tab focus, Escape dismissal, privacy dialog and authenticator input. Results do not establish whole-app accessibility or physical-device behavior.
- Release web compilation and Android release build succeeded. Android identifier iq.baghdadia.baghdadia, version 1.0.0+1, minimum API 24, target 36, arm64-v8a, armeabi-v7a and x86_64. apksigner verified a single 3072-bit v2 signature. Manifest inspection confirmed cleartext traffic and backups disabled, with no debug flag enabled. APK SHA-256 is 61a4ece697158a32d50c35972c32c9201952117fcc0e87e11d5ff04441be3680. Verify package identity for updates. Signed binaries and the private key are outside source control.
- Pattern scans of tracked source, reachable Git objects, release web and APK found no confirmed secret. The README local database example was simplified. Historical copies still match a password pattern. An APK file-type dictionary has three textual matching rules for private key headers and no corresponding key payload. Scans are heuristic and cannot prove the absence of leaked credentials. They do not cover provider dashboards, chat, logs, external clones or backups.
- No device install, native iOS build or Apple signing, third-party edge deployment, live credential or private-data test, production DB restore, screen-reader certification, stress test or performance claim. The results above are local. Check the deployment separately before relying on any control.

## Reproduce from the project root

Use a clean checkout and development dependencies. Keep production variables out of the test environment.

```sh
npm ci --prefix server
npm audit --prefix server
node --test server/guard.test.mjs edge/worker.test.mjs
cd mobile
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos --no-pub
flutter test --no-pub
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --no-pub
cd ../server
node test.mjs
node test.mjs --web --flutter
cd ..
python tools/check_release.py mobile/build/web
```

After Android signing add the APK path to the scan command. Add --history to include reachable Git objects and review historical placeholder matches without printing matching values. The deployment build runs edge/guard tests and checks the SDK and dependency locks. The full test suite is a separate release check.

## Deployment and browser evidence

The HTTPS service served the security release from commit 3ef718f. The downloaded main.dart.js matched the tested build by SHA-256. The health endpoint returned ready, which checks migration 004. The homepage returned HSTS, nosniff, no-referrer, frame denial, a CSP with frame-ancestors none and camera permissions restricted to self. The standalone manifest and Apple icon responded successfully. These public observations do not verify runtime database ownership, hosting configuration or private API behavior on Render.

The loopback-only camera fixture initially used a POST outside the API allowlist. Its completion signal now uses a local uncached GET. Running node test.mjs --web --qr-ui and opening its loopback test page in a browser confirmed image decoding, simulated video scanning, track release and authentication into the Arabic teacher dashboard with disposable PostgreSQL. The accessibility tree exposed the teacher actions and language and theme buttons. A follow-up removes redundant icon and tile descriptions, labels the credential QR and coalesces health probes for three seconds. No live credentials were supplied.
