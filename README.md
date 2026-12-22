# Al-Baghdadia Schools Group · مجموعة مدارس البغدادية

[Security, deployment safeguards and mobile release instructions](SECURITY.md) · [Verification report](RELEASE-CHECKS.md)

The [live school app](https://baghdadia-school.pages.dev/) runs on Cloudflare Pages. A private Worker and a SQLite-backed Durable Object serve the API, school records, sessions, audit history and private files. See the [Cloudflare release and recovery guide](server/cloud/README.md) for production. The Node and PostgreSQL setup below is for local development and migration tests. Only administrators create accounts. The AI card is disabled.

[Administrator guide](ADMIN.md) · [Verification](VERIFICATION.md) · [Branding and audio](mobile/README.md) · [Migration](server/001.sql) · [Environment](server/.env.example)

## Local development on Windows

Tested tooling includes Node 24.21, Flutter 3.50.3, Dart 3.14.3 and PostgreSQL 18.1. This machine has Flutter under the user's home directory. On another machine install Flutter and add its bin folder to PATH. Start in the project root.

```powershell
$env:Path="$HOME\baghdadia-sdk\flutter\bin;$env:Path"
Set-Location mobile
flutter.bat pub get
flutter.bat doctor -v
Set-Location ../server
npm.cmd ci
npm.cmd run local
```

Use a private interactive terminal with recording disabled. On a clean checkout the helper creates an ignored server/.env with random secrets, starts a persistent local PostgreSQL cluster in server/.pg-local on loopback port 25439 and migrates it. The API listens on 127.0.0.1 port 4100. When there are no accounts, enter the first administrator's name and school ID. Record the code securely at its only display. Stop with Ctrl+C. Preserve the .env and database together. Never distribute them.

For optional sample catalogs, run `node local.mjs --check` in server while the local API is stopped. This migrates and seeds a sample year, term, class, sections and subjects, then stops. This workspace has run that check. No accounts are seeded. The helper is only for development.

## Launch the app

Install Android Studio with the Android SDK, platform tools, command-line tools, emulator and compatible JDK. Review SDK terms with `flutter doctor --android-licenses`. Start an emulator in Device Manager. From a second PowerShell window at the project root run the following.

```powershell
$env:Path="$HOME\baghdadia-sdk\flutter\bin;$env:Path"
Set-Location mobile
flutter.bat devices
flutter.bat run --dart-define=API_URL=http://10.0.2.2:4100
```

For Android USB debugging use `adb reverse tcp:4100 tcp:4100` and `flutter run --dart-define=API_URL=http://127.0.0.1:4100`. Use HTTP only for isolated Android debug tests with development data. Other devices should use a trusted HTTPS endpoint with no trailing slash.

On macOS install Flutter, Xcode with iOS support and CocoaPods. In mobile run `flutter pub get`. Open ios/Runner.xcworkspace. Set the Runner team and unique bundle ID, confirm Keychain access and select the device. Run `flutter run -d DEVICE_ID --dart-define=API_URL=https://school-api.example.org` using your device ID and real HTTPS host. The project targets iOS 15 or higher. Test QR scanning on physical hardware.

## Independent PostgreSQL installation

Use a fresh deployment folder with a dedicated UTF-8 database and an unprivileged OS account. For a local PostgreSQL cluster the database operator can run `createuser --pwprompt baghdadia` then `createdb --owner=baghdadia --encoding=UTF8 baghdadia`.

```sh
cd server
npm ci --omit=dev
cp .env.example .env
chmod 600 .env
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"
```

Privately put that random value in PEPPER. Set NODE_ENV=production and DATABASE_URL to your PostgreSQL URI, for example `postgresql://DB_USER:DB_PASS@127.0.0.1:5432/baghdadia`. Configure verified TLS to a remote database. Back up the pepper securely. Changing it breaks existing credential lookups, device proofs and sessions. SCHOOL_TZ defaults to Asia/Baghdad.

With the service stopped, run migration and bootstrap once from a private interactive terminal. Substitute the real administrator name and text ID.

```sh
node --env-file=.env main.mjs migrate
node --env-file=.env main.mjs bootstrap "Administrator Name" "00001"
npm start
```

Bootstrap requires an empty accounts table and interactive output. Store the displayed code immediately and enroll a second trusted administrator for recovery. For a separate development database with NODE_ENV=development, `node --env-file=.env main.mjs seed` runs dev.sql. Production startup never seeds.

Keep HOST=127.0.0.1 and supervise the service. Publish only through a TLS reverse proxy. Set TRUST_LOCAL_PROXY=1 only behind a local proxy that overwrites forwarding headers. For example, with a real DNS name pointing to Caddy on the same server and ports 80 and 443 reachable, use this Caddyfile.

```caddy
school-api.example.org {
    request_body {
        max_size 15MB
    }
    reverse_proxy 127.0.0.1:4100
}
```

Exclude headers, request bodies, SQL parameters and credential output from logs and crash reports. Restrict DB and backup access. Use encrypted storage and test restoration. The API checks the parent record's audience on each file request. Private PostgreSQL bytea storage accepts PDF, PNG and JPEG with extension and signature checks, up to three files per record and 3 MiB per file. Signature checks cannot detect malware. Evaluate file scanning before opening uploads to untrusted users.

## Release builds

Use school-owned app identifiers, production signing identities and a real HTTPS API URL. Both project identifiers default to iq.baghdadia.baghdadia. Release requests reject HTTP.

For Android create or use an upload keystore stored outside the repository. With JDK keytool available run the following in a POSIX shell.

```sh
keytool -genkeypair -v -keystore "$HOME/baghdadia-upload.jks" -keyalg RSA -keysize 3072 -validity 10000 -alias upload
```

Set `BAGHDADIA_SIGNING_FILE` to a private properties file outside the repository or use the ignored `mobile/android/key.properties`. Include storeFile (absolute path using forward slashes), storePassword, keyAlias and keyPassword in key=value format on separate lines. Protect this file. From mobile run the following commands.

```sh
flutter build appbundle --release
flutter build apk --release
```

For iOS configure provisioning and signing in Xcode on macOS. Run `flutter build ipa --release` and validate the archive in Organizer.

### Cloudflare connection

Native releases from 1.0.2 default to `https://baghdadia-school.pages.dev`. To override this, pass `--dart-define=API_URL=https://your-school-host` at build time. Web clients use the origin they open. Keep the Cloudflare Pages project and address under school control while clients use this endpoint.

Pages uses a private service binding to `baghdadia-api`. No Render service, local computer or tunnel is required. Update installed Android builds older than 1.0.2 before use. The original optional Render proxy in `edge/worker.mjs` is historical and must not be deployed over this configuration.

After deployment, compare `/version.json` on both hosts, check that `GET /healthz` returns a ready response, and verify an unauthenticated JSON `POST /api/state` returns 401 with `Cache-Control: no-store`. Test a school-issued account on a device before distributing an update. Never log codes or tokens.

## Startup video

The supplied `Reach.mp4` is bundled unchanged as `mobile/assets/intro.mp4` (1080 × 1080, 60 fps, 3.2 seconds). The app plays it once, muted, while restoring the session. Reduced motion, interruption or playback failure uses `mobile/assets/intro-logo.png`. The launch backgrounds use the same blue on web, Android and iOS. To reimport, copy the original MP4 over that asset and rebuild Flutter. Run `flutter test test/startup_test.dart` inside `mobile` to check the handoff.

## Temporary guest preview

Enter the private preview code in the usual sign-in field. Use the Student, Teacher and Admin switches to browse a read-only sample school. The three identities live in the separate `school_preview` PostgreSQL schema created by migration 003. The migration user needs permission to create a schema in this database. Guest queries exclude the live school from their search path and use a server-side allowlist. Guest roles never grant account access. Settings apply to the temporary session only.

The browser keeps the guest ticket in memory and requests logout on page exit. Reloading discards access even if the network is down. The server rejects remaining tickets after one hour and cleans up expired rows on the next guest login. Native guests exit on sign-out or a cold restart. The server holds only a salted scrypt verifier for the preview code. Set `GUEST_CODE_HASH=off` to disable preview or supply a replacement verifier using the same scrypt parameters as `hash` in server/main.mjs. Restart the service to apply changes. Keep the code private.

## Operational defaults

- On the sign-in page, scan the entire QR including the white margin. If the camera struggles to focus, choose the saved PNG using **Choose QR image** (اختيار صورة الرمز), or type the text below the QR. Keep the image private. Anyone with a copy can sign in.
- The web reader uses the jsQR dependency served by the same Node host at `/qr-reader.js`. Keep `/qr-reader-license.txt` available alongside it. Camera frames and selected files are decoded on the device. The native app uses mobile_scanner. A deployment of the web client needs the routes in server/host.mjs.
- Manual and scanned codes use one login endpoint. A QR contains only the code. The database stores a keyed lookup and salted scrypt verifier. The server limits failed attempts by IP over five minutes.
- All roles can use the same account code on any number of devices. Each app installation or browser profile creates a 256-bit secret in secure storage. The server checks the token and its matching device proof on every authenticated call. Sessions expire after 30 days. Signing in again replaces only that device's session. Logout ends only the current session. Tabs in one browser profile share storage.
- Migration 002 keeps existing tokens and binds each to its original device. Run the migration before serving the updated API. Render applies it automatically at startup.
- Reinstallation may lose the secret or retain it in Keychain. Compromise, rooting or cloning can expose credentials. Possession of the secret cannot prove physical hardware identity. Remote revocation cannot erase previously downloaded data.
- Deletion is a tombstone. The account loses its credentials, devices and assignments. Identity, school ID, academic history, authorship, messages and audit links remain. IDs stay reserved. Establish an approved retention period before going live.
- Sign-in starts in Arabic, including after logout. Switching to English there is temporary. After login, accounts use Arabic unless the user has saved English in their preferences. Friday and Saturday default to closed. Date overrides win. The timetable shows today before noon and tomorrow from noon onward in school time. Chat timestamps use viewer local time.
- Sound effects default to on at 100% in-app volume. Saved preferences take priority, including a saved volume of zero. The app leaves the system volume unchanged.
- The active app checks every eight seconds for messages, new publications and date changes. Pull down or tap refresh for corrections and withdrawals. Alerts are in-app only. There is no offline submission queue. Refresh after an interrupted save before resubmitting. The API currently returns full authorized lists and conversation history. Load-test with realistic school data before deployment.

## Render web deployment

[Create a Render Blueprint from this repository](https://dashboard.render.com/blueprint/new?repo=https://github.com/baghdadiaschools/Baghdadia-School)

Review the two free Frankfurt resources before applying render.yaml. A Node web service builds Flutter Web with render-build.sh, runs migrations, serves the website and API on one HTTPS origin and checks PostgreSQL through /healthz. The linked database disallows public incoming connections. Free PostgreSQL expires after 30 days. Upgrade or move to persistent hosting before storing school records.

On an empty database the service creates the administrator إدارة المدرسة with school ID 00001. In the Render web service's Environment tab privately reveal INITIAL_ADMIN_CODE and use it for the first sign-in. The value is randomly generated by Render. Replace this code from Manage accounts immediately, keep the new card private and log back in. This invalidates the original code. Keep PEPPER unchanged. On subsequent starts the existing accounts are preserved. No development seed runs on Render.

After clearing site data or moving to another phone, sign in again with the same code. Sign out before leaving a shared computer. If the code or QR is exposed, replace it from Manage accounts to end all sessions and block the previous code.

To verify locally, build from mobile with `flutter build web --release --no-web-resources-cdn --no-wasm-dry-run` and run `node test.mjs --web` from server. This uses a disposable PostgreSQL cluster.

## Interface assets

[Nunito](https://github.com/google/fonts/tree/main/ofl/nunito) and [Tajawal](https://github.com/google/fonts/tree/main/ofl/tajawal) are bundled locally. Keep their SIL Open Font License notices in [mobile/fonts](mobile/fonts) with any copies. The app uses [Phosphor Icons](https://pub.dev/packages/phosphor_flutter) under the MIT license. The bundled package supplies the fonts and license. [symbols.dart](mobile/lib/symbols.dart) maps just the selected glyphs to Flutter IconData constants. The current SDK makes IconData final, so the app loads the font assets directly. Keep the font version pinned when using this mapping. The school illustration is painted in [design.dart](mobile/lib/design.dart).

### Interface design

The palette uses royal blue, bright yellow, pale blue, pale yellow, warm white and navy. Shared [surfaces](mobile/lib/surfaces.dart) use opaque colors, a two-pixel outline and a crisp offset shadow. Primary actions compress the shadow on press. Reading panels use quieter borders. The bottom pill offers two shortcuts. The globe shows the language you can switch to. The sun or moon changes the current appearance. Use the profile menu or navigation drawer to open full Settings, including Follow system. Language and theme changes appear immediately. The app queues preference writes, then stores the confirmed settings on the device. If the server rejects a change, the app restores the last confirmed selection.

A footer after the last item controls the position of a single pill. It follows the footer when the footer rises above the floating baseline. The layout reserves a separate space for the keyboard and chat composer. Vertical swipes on the pill use the page's scroll position. [Magnetic interactions](mobile/lib/magnetic.dart) move the painted surface of eligible controls while keeping the input region stable. System reduced motion takes precedence over the saved motion choice and disables attraction.
