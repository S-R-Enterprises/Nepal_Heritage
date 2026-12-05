# Convex backend

The whole Nepal Heritage API now runs on Convex: database, REST HTTP actions,
scheduled jobs and image storage. The `/api/v1/...` paths are unchanged, so the
Flutter client only needs a new base URL.

```
convex/
  schema.ts           29 tables mirroring server/prisma/schema.prisma
  http.ts             REST router (/api/v1/*) plus the raw /upload action
  rest/               endpoint handlers, route table, payments/gateways
  jobs.ts, crons.ts   scheduled hold expiry, photo cleanup, reconciliation
  lib/                auth, validation, ids, xp, crypto, i18n, errors
  import/             Postgres -> Convex export/import guide
```

## Deploy

```bash
npm install          # from the repository root (installs convex + typescript)
npx convex dev       # local development; regenerates convex/_generated
npx convex deploy    # production
```

`CONVEX_DEPLOY_KEY` is read from the environment in CI; never commit a deploy
key or a `.env` file.

The existing deployment is `grateful-opossum-376`:
`https://grateful-opossum-376.ap-southeast-2.convex.site`.

## REST API

All Express routes were ported one-for-one:

| Area | Endpoints |
| --- | --- |
| Auth/account | `POST /auth/sync`, `GET/PATCH/DELETE /me`, `GET /me/export`, `POST /me/device-tokens` |
| Discovery | `GET /home`, `/search`, `/sites*`, `/routes*`, `/events*` |
| Gems | `GET /gems`, `/gems/mine`, `/gems/:id`, `/me/gems`, `POST /gems`, `/gems/uploads`, `DELETE /gems/:id` |
| Progress | `GET /me/progress`, `/leaderboard`, `/levels` |
| Social | `/friends*`, `/conversations*` |
| Bookings/payments | `/bookings*`, `/me/bookings`, `/payments/*`, `/tickets*` |
| Operator/admin | `/operator/*`, `/admin/*` |
| Uploads | `POST /uploads` (legacy S3 slot), `POST /upload` (raw Convex storage) |

Handlers live in `convex/rest/`. `routes.ts` is the single route table;
`dispatch.ts` maps each key to an internal query or mutation. Requests that call
a payment gateway run as actions in `convex/http.ts`.

## Auth

`auth.config.ts` verifies Firebase ID tokens with the same project as the app
(`nepal-herotage`). The HTTP action reads `ctx.auth.getUserIdentity()`, so every
protected route behaves like the old `authenticate` middleware.

## Storage

Images go to Convex storage through `POST /upload`:

```text
POST https://grateful-opossum-376.ap-southeast-2.convex.site/upload
Authorization: Bearer <Firebase ID token>
Content-Type: image/jpeg | image/png | image/webp
Body: raw bytes
```

Response:

```json
{
  "storageId": "...",
  "url": "https://.../api/storage/...",
  "contentType": "image/jpeg",
  "size": 123456
}
```

The public URL is stored directly in `gemPhotos.url` / `sitePhotos.url`, so the
legacy S3 upload-slot endpoints return an empty upload list and the app uploads
to `/upload` first.

## Scheduled work

`convex/crons.ts` replaces `server/src/jobs/scheduler.ts`:

- expire unpaid booking holds every minute;
- finish imported/in-flight gem photos every five minutes;
- purge archived gem originals every hour;
- reconcile the previous day's payments at 00:15 UTC and write a
  `system.reconciliation` audit row.

## Data migration

See `convex/import/README.md`. In short:

```powershell
cd server
npm run convex:export -- ../convex-import
npx convex import --table users ../convex-import/users.jsonl
```

Import `counters.jsonl` too, so new numeric ids continue after the imported ones.
