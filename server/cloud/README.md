# Al-Baghdadia on Cloudflare

The school URL is https://baghdadia-school.pages.dev/. The Pages project serves Flutter and routes only /api/* and /healthz to the private baghdadia-api Worker. The Worker uses the School class with the SCHOOL binding and the school-v1 object. All live data including file blobs is in the SQLite storage of that object. Pages previews refuse user API calls. The sample identities are stored in separate demo tables with read-only role views.

## Deployment

Use Node 24, npm, Flutter 3.50.3 and Wrangler 4.176.0. From the project root use PowerShell. Keep sign-in credentials in the OS credential manager and out of the repo. Sign into the account owning the school Pages project. These commands update an existing installation. The Worker requires its existing DATA_KEY secret.

```powershell
npm ci --prefix server
npm install --prefix .wrangler/tools --no-save wrangler@4.176.0
$env:CF_MODULES=(Resolve-Path .wrangler/tools/node_modules).Path
$cf=Join-Path $env:CF_MODULES '.bin/wrangler.cmd'
& $cf login --use-keyring --scopes account:read user:read workers_scripts:write pages:write
Push-Location server
node cloud/test.mjs --flutter
Pop-Location
Push-Location mobile
flutter pub get --enforce-lockfile
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --no-pub
Pop-Location
node edge/pages/prepare.mjs
python tools/check_release.py mobile/build/cloudflare
& $cf deploy -c server/cloud/wrangler.toml --dry-run
```

Stop if any check fails. For a reviewed release, deploy the Worker first and Pages second. Confirm the account and project before publishing. GitHub pushes alone do not update Cloudflare.

```powershell
& $cf deploy -c server/cloud/wrangler.toml
Push-Location edge/pages
& $cf pages deploy --project-name baghdadia-school --branch cf-check
# Verify the preview health endpoint before publishing main.
& $cf pages deploy --project-name baghdadia-school --branch main
Pop-Location
Invoke-RestMethod https://baghdadia-school.pages.dev/healthz
```

Check for ready=true and backend=cloudflare-sqlite. Confirm an unsigned POST /api/state receives 401 with no-store. Verify the Arabic login screen and run an authorized device test. Older native builds that used Render must update. Never deploy the fixture, import entry point or legacy edge/worker.mjs. The production entry point is worker.mjs. No build needs a PostgreSQL credential.

## Migration and isolation

In the December 2026 migration the server sent a PostgreSQL v4 snapshot over HTTPS to a fixed destination using an expiring, authenticated operation. A rollback-only import first checked schema, row totals, active admin and foreign keys. The final import applied all 25 tables in a single SQLite transaction following a write freeze. The source retains a handoff marker. Transfer access was removed afterwards. Only the test suite uses import.mjs and snapshot.mjs now. Test fixtures and synthetic credentials must never be imported over a live school.

Preserve the binding, class, object name, migration tag, and DATA_KEY across releases. The v1 schema initializes fresh storage only. Add a versioned migration for future changes. Use backward compatible schema updates and test rollback. PostgreSQL RLS does not exist here. The only live access is the private Worker, which applies school permissions and scoped queries inside synchronous transactions. Run the full regression suite for any change to logic.mjs. The older server/main.mjs is a separate local reference implementation.

## Weekly timetable for 2026–2027

The school chart takes effect on 4 October 2026. The publication repeats Sunday through Thursday through 30 June 2027, an assumed cutoff because the photo gives no last day. The 12 tracks include separate أ and ب groups in each first intermediate track. Assign the matching year, grade and section in Manage accounts. Friday, Saturday and calendar closures use the existing non-school display. The school can correct individual months, including assigning teachers and times, in Monthly schedule. There are seven intentionally empty periods per week across the two senior classes.

The one-time transaction in `publish-timetable.mjs` inserts missing school months, records an audit marker and independently replaces the isolated sample timetable with a copy of the chart. Never use this migration as the normal entry point. A replay skips the completed import, even if an administrator has since edited data. Run `node --test server/cloud/timetable.test.mjs` from the root to check all dates, blank periods, existing months and replay, and the emulator suite above to check all 12 student logins.

The server returns the actual calendar dates and a separate scheduleDate. In Asia/Baghdad the card shows today before noon and tomorrow from noon onward. Midnight changes the heading without advancing the lessons. The server sends a relative delay to the next noon or midnight. The client schedules a refresh for that boundary, checks again on resume and retries on the eight-second foreground polling cycle. The date is independent of device clocks. An offline dashboard warns when its refresh fails. Regular students receive only their assigned schedule. Their poll compares a version of the authorized lessons, calendar and attachment metadata so republishing or closing the school updates an open dashboard.

The guest preview is restricted to fourth preparatory English (الرابع الإعدادي · أجنبي). The student follows the same noon cutoff automatically, with no grade or weekday picker. The read-only role switch remains available. Guest teacher and administrator views use the same isolated section. On initialization, previously seeded guest records move together to this section. Real accounts and schedules stay untouched.

## Operations and recovery

- The original pepper for sessions, credential lookup and MFA is encrypted with the Worker secret DATA_KEY. Its Windows DPAPI-protected recovery copy is under the deploying user's LocalAppData/Baghdadia/migration/storage.dpapi. Protect that Windows profile. Arrange an independent encrypted institutional key backup before replacing the PC. Do not rotate this key independently of the encrypted database configuration.
- For emergency maintenance set the private Worker's READ_ONLY variable to 1. Only reads, session operations and quota accounting continue. USER_REQUESTS_PER_DAY and USER_UPLOAD_MIB_PER_DAY default to 30000 and 60. No paid API operations run in this backend.
- Monitor Workers and Durable Objects usage. Attachments count toward storage. The free plan has daily limits and can return errors when exceeded. A single school object serializes writes and password verification. Test expected concurrent load before broad rollout.
- For a code regression, revert to a compatible Cloudflare deployment from after the move. Never restore a Pages build that forwards to the old origin. Keep writes disabled during incident investigation. For data recovery use SQLite Durable Object point-in-time recovery with an approved timestamp and the matching key. Retain the pre-restore bookmark and verify accounts, MFA, files, grades and attendance before reopening. A production recovery drill has not been performed.
- The previous Render resources were retained. They contain a historical snapshot, not live records. Never restart the old writable server against that copy. Any future reverse migration must reconcile all new Cloudflare data. Retire the historical resources according to school retention policy after approval.

[Durable Objects pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/) · [SQLite storage and recovery](https://developers.cloudflare.com/durable-objects/api/sqlite-storage-api/)
