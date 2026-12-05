# Nepal Heritage

A Flutter app for discovering Nepal's heritage sites, festivals, treks, and
locally submitted hidden gems. The app is backed by a Convex backend (REST HTTP
actions + Convex database, in `convex/`) and uses Firebase Authentication. The
older Express + Prisma + PostgreSQL implementation remains in `server/` as the
migration source and rollback target.

## Requirements

- Flutter 3.47+ / Dart 3.13+
- Node.js 20+
- PostgreSQL 15+ (Render provides this in production)
- A Firebase project with Email/Password and Google sign-in enabled

## Backend setup

1. Create the database and a PostgreSQL user:

   ```sql
   CREATE DATABASE nepal_heritage;
   CREATE USER nepal WITH PASSWORD 'change-me';
   GRANT ALL PRIVILEGES ON DATABASE nepal_heritage TO nepal;
   \c nepal_heritage
   GRANT ALL ON SCHEMA public TO nepal;
   ```

   Or run the bundled development database with Docker:

   ```powershell
   docker compose up -d postgres
   ```

   That exposes PostgreSQL on `localhost:5433` with database `nepal_heritage`
   and user `nepal_heritage_app` (password `local-app-password` by default).

2. Copy `server/.env.example` to `server/.env` and fill in `DATABASE_URL`.
   Add either `FIREBASE_SERVICE_ACCOUNT` (the service-account JSON on one line)
   or `FIREBASE_SERVICE_ACCOUNT_PATH`. Gems and admin photos upload through the
   Convex HTTP endpoint configured in the Flutter app; the legacy `STORAGE_*`
   values are only needed for the older signed-upload path. Payments default to
   `PAYMENTS_MODE=mock`, which runs the
   complete booking/payment/ticket flow without gateway credentials. See
   `server/src/config/envSchema.ts` for the production-only requirements.

3. Install, migrate, and run:

   ```powershell
   cd server
   npm install
   npx prisma migrate dev --name init
   npm run db:seed
   npm run dev
   ```

   The API listens on `http://localhost:8080` by default. Check
   `http://localhost:8080/api/v1/health`.

4. Seed data is for development/staging only. Heritage sites, festivals and
   treks get curated Convex-hosted photos from
   `server/src/common/data/heritage-images.ts`; `SAMPLE_PHOTOS=true` only adds
   old example.com placeholders as extra site photos. Production seed runs are
   blocked. See `docs/image-credits.md` for photo attribution.

## Convex deployment

The production API runs on Convex. `convex/http.ts` serves the same
`/api/v1/...` routes as the Express server, so the Flutter app only needs a new
base URL.

```powershell
npm install
npx convex dev      # development, also regenerates convex/_generated
npx convex deploy   # production (reads CONVEX_DEPLOY_KEY)
```

The deployment currently used by the app is `grateful-opossum-376`:
`https://grateful-opossum-376.ap-southeast-2.convex.site`.

Set these in the Convex dashboard (or with `npx convex env set`):

- `PUBLIC_API_URL`: `https://grateful-opossum-376.ap-southeast-2.convex.site/api/v1`
- `PAYMENTS_MODE`: `mock` until gateway credentials are configured.
- `QR_HMAC_SECRET`: use the same value as the Render service.
- `ADMIN_EMAILS`, `ESEWA_*`, `KHALTI_*`: same meaning as in `server/.env`.

Postgres data is copied once with `npm run convex:export` and
`npx convex import`; see `convex/import/README.md`. Import `counters.jsonl`
first so new numeric ids do not collide with imported ones. Image uploads go to
`POST /upload` (Convex storage) and return a permanent HTTPS URL.

The API health check is `/api/v1/health`, and checkouts/webhooks must be able to
reach `PUBLIC_API_URL` over HTTPS.

### Legacy Render deployment

`render.yaml` still describes the old Express service. Keep it running while
the Convex data is verified, then pause it. To roll the app back, point
`API_BASE_URL` at `https://nepal-heritage-p9q9.onrender.com/api/v1`.

## Booking and payments

Signed-in users can book tickets, pay through eSewa or Khalti, and receive QR
tickets:

- `POST /api/v1/bookings` checks the visit date, the user's country category,
  daily capacity and the server-side price. It holds tickets for
  `HOLD_MINUTES` minutes.
- `POST /api/v1/payments/{esewa|khalti}/initiate` creates a payment.
- `POST /api/v1/payments/{esewa|khalti}/confirm` verifies the gateway and issues
  one QR ticket per seat.
- `GET /api/v1/me/bookings`, `GET /api/v1/bookings/:id` and
  `GET /api/v1/tickets/:id` return booking and ticket details.

With `PAYMENTS_MODE=mock` the app shows a demo payment dialog and confirmation
marks the booking paid immediately. No money moves. To use live sandbox
payments, set `PAYMENTS_MODE=live`, add the `ESEWA_*` or `KHALTI_*` credentials,
and make `PUBLIC_API_URL` reachable by the gateway. eSewa webhooks post to
`/api/v1/payments/esewa/webhook`; Khalti payments are verified with an
authenticated lookup during confirmation.

The app opens the hosted checkout in the browser, then confirms the payment when
the user returns. It never sends prices; the API recalculates and enforces them.
Opened tickets are cached on the device so the QR code can still be displayed
when the network is unavailable.

## Operator scanning, XP, and badges

Operators and admins get a **Scan tickets** action on the profile screen. The
scanner checks a ticket QR code against the operator's own sites and records the
visit:

- `POST /api/v1/tickets/scan` accepts `{ "qrToken": "..." }` and is limited to
  operators and admins. An operator may only scan tickets for sites in
  `operator_sites`; an admin may scan any site.
- The signed QR token is verified server-side, then one transaction marks the
  ticket used, inserts the visit, awards `site_visit` XP, updates the user's
  cached total and level, and writes an audit row.
- The unique key on `xp_events` (user, type, source) and the ticket status guard
  mean a ticket can never award XP twice, even if two scans race.
- Daily XP is capped at 1,000. Badge rules in
  `server/src/modules/progress/xp.rules.ts` award the valley explorer, Patan
  circuit, and Indra Jatra badges from verified visits and check-ins.

The scanner needs camera permission on Android/iOS. A manual code entry dialog
is always available for emulators, desktops, or a camera that is unavailable.
`npm test` in `server/` covers the level, daily-cap, and badge rule tables.

The travel passport (`/progress`) shows the current level, XP progress, visit
stats, passport stamps, badges, recent XP, and a leaderboard with month,
last-90-days, and all-time filters. Leaderboard entries show nicknames only and
require the user to opt in from Settings.

## Operator and admin tools

Operators and admins get extra quick actions on the Profile tab. The operator
area is available at `/operator` and the admin console at `/admin`; both are
also usable in the same Flutter app when it runs on the web. The API enforces
the role on every request, and the router redirects users who try to open an
area that does not match their role.

Operator accounts can manage only the heritage sites linked to them in
`operator_sites`:

- `GET /api/v1/operator/sites` lists the operator's sites, ticket types and
  visit counts.
- `PATCH /api/v1/operator/sites/:id` edits the listing name, description,
  address and published state.
- `GET|POST /api/v1/operator/sites/:id/ticket-types` lists and creates ticket
  types.
- `PATCH /api/v1/operator/ticket-types/:id` edits a ticket type, including its
  price, visitor category, daily capacity and active state.
- `GET /api/v1/operator/scans` returns the recent scan log, optionally filtered
  by `siteId`.

Admins can manage the whole platform:

- `GET /api/v1/admin/summary` shows pending gems, bookings today, revenue today
  and operator counts.
- `GET|PATCH /api/v1/admin/gems` reviews hidden-gem submissions. The first
  approval awards `gem_approved` XP; re-approval is idempotent.
- `GET /api/v1/admin/bookings` and
  `POST /api/v1/admin/bookings/:id/refund` search bookings and refund paid ones.
  Refunds work in mock payment mode. In live mode, a booking with a successful
  gateway payment returns `503 REFUND_GATEWAY_NOT_ENABLED` until gateway refunds
  are configured.
- `GET /api/v1/admin/users` and `PATCH /api/v1/admin/users/:id/role` manage
  traveler, operator and admin roles. Admins cannot change their own role or
  demote the last remaining admin.
- `GET /api/v1/admin/hotels` and `PATCH /api/v1/admin/hotels/:id/verify`
  verify hotel licences.
- `GET /api/v1/admin/events` and `PATCH /api/v1/admin/events/:id` edit festival
  details.
- `GET /api/v1/admin/audit-logs` lists every operator and admin action.

Refunds mark the booking and its successful payments `refunded`, cancel valid
tickets, and write an audit row. Every operator and admin mutation writes an
audit row in the same transaction, so a failed action leaves no partial log.

The seed data includes an operator account such as
`operator.patan@example.com` and an admin account; use the seeded credentials
from `server/prisma/seed.ts` when testing locally.

### Admin access

Set `ADMIN_EMAILS` to a comma-separated list of accounts that should become
admin on their next `POST /auth/sync`. The Render blueprint already lists
`rohan15december2005shrestha@gmail.com`. A brand-new account is created as admin; an existing
account is promoted in place. Both paths write an audit row.

To promote an existing account without signing in, run this against the same
database:

```powershell
cd server
npm run admin:promote -- rohan15december2005shrestha@gmail.com
```

The role comes from the API, so after sign-in the app's admin console appears
once `/me` returns `role: "admin"`.

### Backfilling heritage images

Seed runs already attach curated photos. To fill only rows that are still
missing an image, without overwriting editor-managed photos or covers, run:

```powershell
cd server
npm run images:apply            # dry run, prints planned changes
npm run images:apply -- --apply # writes site photos and event/route covers
```

The script needs the `20261203120000_entity_cover_images` migration, which adds
`cover_url` to events and routes. Run the dry run against a production copy
first.


## Firebase setup

Firebase is configured for Android (project `nepal-herotage`) through
`lib/firebase_options.dart` and `android/app/google-services.json`. Email/password
and Google sign-in are enabled.

The API loads Admin credentials from `server/firebase-service-account.json` via
`server/.env` (`FIREBASE_SERVICE_ACCOUNT_PATH`). That key is gitignored.

The Google web client ID is built into `Env` as a fallback; override it with:

```powershell
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=...
```

The debug SHA-1 is registered in Firebase. Add the release SHA-1/SHA-256
fingerprints before publishing. If Firebase initialization fails, the app shows
a developer setup screen instead of crashing.

## Running the app

The app automatically uses:

- Android/iOS/desktop: `https://grateful-opossum-376.ap-southeast-2.convex.site/api/v1` (Convex API)
- Web: `http://localhost:8080/api/v1`

A previous default of `http://10.0.2.2:8080/api/v1` only worked inside the
emulator; on a physical device it is unreachable, so every API call failed and
the app wrongly reported that the device was offline. Override the URL when
testing against a local backend:

```powershell
# Physical device on the same Wi-Fi as your backend
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080/api/v1

# Hosted API (Convex)
flutter run --dart-define=CONVEX_SITE_URL=https://grateful-opossum-376.ap-southeast-2.convex.site
```

Build an APK with the same define:

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.10:8080/api/v1
```

Debug builds allow cleartext HTTP for local development. Release builds must
use HTTPS. A network failure is reported as "Could not reach the server", not
as "offline", because a failed request does not prove the device lost internet.

If Google Fonts cannot be downloaded at runtime, bundle the font assets or
pre-cache them; the app otherwise falls back to the platform font.

## Project layout

```text
lib/
  core/        theme, config, networking, storage, shared widgets, router
  features/    auth, onboarding, home, sites, treks, events, gems, bookings,
               tickets, progress, scanner, search, profile, operator, admin,
               shell, splash, setup
  l10n/        English/Nepali ARB files plus generated localizations
server/
  prisma/      schema, migrations, seed
  src/         config, middleware, modules, jobs, utilities
  test/        unit, security and k6 load tests
docs/          security, incident, backup, release and policy runbooks
```

The five main tabs are Home, Gems, Festivals, Tickets, and Profile. The Tickets
tab lists real bookings, resumes pending payments, and opens QR tickets for paid
bookings. Booking starts from a heritage site's detail page. Tickets can also be
opened offline after they have been viewed once. Operators and admins reach the
ticket scanner from the Profile tab; operators can edit their sites and ticket
types from `/operator`, and admins can review submissions, bookings, users,
hotels, festivals and audit logs from `/admin`.

## Checks

```powershell
flutter analyze
flutter test
flutter build web --release

cd server
npx tsc --noEmit
npm test
```

## Hardening and release

Phase 7 adds the checks below. The full sign-off list is in
`docs/SECURITY.md`; release steps are in `docs/RELEASE_CHECKLIST.md`.

- Public payment webhooks and hosted checkout pages are rate-limited per IP
  (`PUBLIC_RATE_LIMIT_PER_MIN`, default 60/min). Authenticated routes keep the
  per-user limit (`RATE_LIMIT_PER_MIN`), so browse traffic never consumes the
  webhook budget.
- Production refuses to start without a 32+ character `QR_HMAC_SECRET`, an HTTPS
  `PUBLIC_API_URL`/`CORS_ORIGINS`, and live gateway credentials when
  `PAYMENTS_MODE=live`. Validation lives in `server/src/config/envSchema.ts` and
  is covered by tests.
- `server/test/security.test.ts` covers role checks, idempotency keys, QR signing,
  eSewa signatures and production env guards; `server/test/booking.rules.test.ts`
  covers ticket category from country, pagination caps and upload presign limits;
  `server/test/headers.test.ts` asserts the CSP and header behaviour over HTTP.
- The canonical sign-in sync path is `POST /api/v1/auth/sync`, matching the app.
- Accessibility: text scaling is supported to 200%, primary actions meet the
  48 dp touch target, and the gold/blue/purple accent text colours now meet WCAG
  AA contrast.

Load test (staging only; it does not capture payments and releases each hold):

```powershell
k6 run `
  -e BASE_URL=https://staging-api.example.com/api/v1 `
  -e TRAVELER_TOKEN="<firebase id token>" `
  -e OPERATOR_TOKEN="<operator id token>" `
  server/test/load/booking-scan.k6.js
```

Release builds read signing material from `android/key.properties` (gitignored).
Copy `android/key.properties.example`, create the upload keystore once, then:

```powershell
flutter build appbundle --release `
  --obfuscate `
  --split-debug-info=build/symbols/android
```

Without `key.properties` Gradle falls back to debug signing with a warning so
`flutter run --release` still works locally; a debug-signed bundle cannot be
published to Play.

Runbooks:

- `docs/SECURITY.md` — control checklist and sign-off
- `docs/INCIDENT_RESPONSE.md` — severities, secret rotation, breach steps
- `docs/BACKUP_RESTORE.md` — backup, restore drill, invariant queries
- `docs/RELEASE_CHECKLIST.md` — API, Android, iOS, web and rollout steps
- `docs/STORE_LISTING.md` — Play listing and data-safety draft
- `docs/legal/` — draft Terms, Privacy and Refund policies

## Localization

Add user-facing strings to both `lib/l10n/app_en.arb` and
`lib/l10n/app_ne.arb`, then run `flutter gen-l10n`. Content localization is
selected by the API using the `Accept-Language` header.
