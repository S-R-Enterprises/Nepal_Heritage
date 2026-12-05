# Importing Postgres data into Convex

The Convex backend keeps the same numeric `id` values as the old Postgres
database, so existing Flutter URLs such as `/api/v1/sites/12` keep working after
the move. That only holds if the rows are imported **before** the mobile app is
pointed at Convex.

The export/import is a one-time migration. Keep the Render service running until
the Convex deployment has been verified.

## 1. Export JSONL from Postgres

From `server/`, with `DATABASE_URL` pointing at the database you want to copy:

```powershell
npm run convex:export -- ../convex-import
```

This writes one `<table>.jsonl` file per table plus `counters.jsonl` into
`convex-import/`. The folder is git-ignored because it contains user data.

What the script converts:

| Postgres / Prisma | Convex schema |
| --- | --- |
| `Date` | epoch milliseconds (`number`) |
| `bigint` ids and foreign keys | `number` |
| `Decimal` money columns | `number` |
| `null` | `null` |
| snake_case columns | Prisma already exposes camelCase fields |
| users without `emailLower` | lower-cased `email` |
| composite-key row without `id` | synthetic numeric id |

Composite-key tables (`operator_sites`, `user_badges`,
`conversation_participants`) have no single-column id in Postgres. The exporter
assigns them ids after the global maximum, and `counters.jsonl` accounts for
them, so API inserts never collide.

`counters.jsonl` contains the highest imported `id`. Importing it makes new ids
from the Convex API continue after the imported ones instead of colliding.

## 2. Point the CLI at the Convex deployment

Log in once, or set a deploy key in CI:

```powershell
npx convex login
# or
$env:CONVEX_DEPLOY_KEY = "<production deploy key>"
```

Use the same deployment that `convex/http.ts` is deployed to. The existing
deployment is `grateful-opossum-376`
(`https://grateful-opossum-376.ap-southeast-2.convex.site`).

## 3. Import every table

Import `users` and other tables in any order (relations use numeric ids, not
Convex `_id`s). A PowerShell loop is the easiest option:

```powershell
Get-ChildItem ..\convex-import\*.jsonl | ForEach-Object {
  $table = $_.BaseName
  npx convex import --table $table $_.FullName
}
```

Useful flags:

- `--append` (default) adds rows to a non-empty table.
- `--replace` deletes the table's rows first. **Do not** use it on a table you
  have already written to from the app.
- `--format jsonl` is the default for `.jsonl` files.

If a table is empty its file is empty; import skips it automatically.

### Import into a fresh deployment

A brand-new Convex deployment starts empty, so the plain loop is enough. If a
previous partial import exists, clear only the affected table:

```powershell
npx convex import --table bookings --replace ..\convex-import\bookings.jsonl
```

## 4. Set environment variables

Set these on the Convex deployment before switching the app over. Values mirror
`server/.env`; secrets stay in Convex, never in the repo.

```powershell
npx convex env set PUBLIC_API_URL https://grateful-opossum-376.ap-southeast-2.convex.site/api/v1
npx convex env set PAYMENTS_MODE mock
npx convex env set QR_HMAC_SECRET <same value as the Express server>
npx convex env set ADMIN_EMAILS rohan15december2005shrestha@gmail.com
```

For live gateways also set:

```text
ESEWA_MODE=live
ESEWA_MERCHANT_ID=EPAYTEST                # sandbox
ESEWA_SECRET=8gBm/:&EnhH.1/q              # sandbox
ESEWA_FORM_URL=https://rc-epay.esewa.com.np/api/epay/main/v2/form
ESEWA_STATUS_URL=https://rc.esewa.com.np/api/epay/transaction/status/
ESEWA_DEFAULT_FLOW=intent
ESEWA_INTENT_PRODUCT_CODE=INTENT
ESEWA_INTENT_SECRET=LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==
ESEWA_INTENT_BOOK_URL=...
ESEWA_INTENT_STATUS_URL=...
ESEWA_INTENT_CANCEL_URL=...
KHALTI_SECRET_KEY=...
KHALTI_BASE_URL=https://a.khalti.com/api/v2
```

`PAYMENTS_MODE` defaults to `mock`, which keeps the full booking → payment →
ticket flow working without gateway credentials.

## 5. Verify

Deploy the functions first (`npx convex dev` or `npx convex deploy`), then:

```powershell
curl https://grateful-opossum-376.ap-southeast-2.convex.site/api/v1/health
curl https://grateful-opossum-376.ap-southeast-2.convex.site/api/v1/sites
```

Both should use the same JSON shapes as the Express API. A signed-in request to
`/api/v1/me` should return the imported user; `/api/v1/me/bookings` should list
the imported bookings.

If an import fails validation, Convex names the table and field that did not
match `convex/schema.ts`. Re-run the export after fixing the source data.

## 6. Switch the Flutter app

The app derives its base URL from `CONVEX_SITE_URL`:

```powershell
flutter run --dart-define=CONVEX_SITE_URL=https://grateful-opossum-376.ap-southeast-2.convex.site
```

or override the full REST base:

```powershell
flutter run --dart-define=API_BASE_URL=https://grateful-opossum-376.ap-southeast-2.convex.site/api/v1
```

## 7. Retire Render

Keep Render and its database running for at least a few days after the cutover
so you can roll back:

- Roll back the app with `--dart-define=API_BASE_URL=https://nepal-heritage-p9q9.onrender.com/api/v1`.
- New rows written on Convex during that window would need to be exported from
  Convex (`npx convex export`) if you roll back for good.
- Once the Convex data is verified, pause the Render service and keep a database
  snapshot as the final backup.
