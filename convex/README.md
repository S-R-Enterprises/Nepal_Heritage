# Convex backend

Convex hosts the whole Nepal Heritage backend: the relational database, the
`/api/v1` HTTP API, Firebase token verification, image storage, eSewa checkout
pages and scheduled jobs. The Flutter app only needs the Convex site URL.

The legacy Express + Postgres server in `../server` stays runnable during the
migration. Nothing is deleted until the Convex deployment has been smoke-tested.

## Layout

| Path | Purpose |
| --- | --- |
| `schema.ts` | 29 tables, including numeric `id` columns and entity images |
| `http.ts` | `/api/v1` dispatcher, `/upload`, eSewa checkout/return, webhooks |
| `api/*.ts` | One module per feature area (`sites`, `bookings`, `gems`, `admin`, …) |
| `lib/*.ts` | Shared helpers: auth, validation, ids, i18n, payments, audit, XP |
| `seed.ts` | Idempotent content seed (sites, routes, events, levels, badges) |
| `crons.ts` | Scheduled jobs (expires unpaid booking holds every minute) |
| `auth.config.ts` | Firebase project `nepal-herotage` as a custom JWT provider |
| `_generated/` | Hand-checked types so the project compiles before the first deploy |

## First deployment

```bash
npm install
export CONVEX_DEPLOY_KEY=...      # from the Convex dashboard
npx convex deploy                 # creates/updates the deployment
npx convex run seed:seedContent   # content only, safe to re-run
```

The deploy key must never be committed. On Windows PowerShell use
`$env:CONVEX_DEPLOY_KEY = "..."` for the session only.

`npx convex codegen` regenerates `_generated/` from the real deployment. Commit
the regenerated files after the first successful deploy.

## Environment variables

Set these on the deployment (`npx convex env set NAME value`), not in the repo:

| Variable | Purpose |
| --- | --- |
| `ADMIN_EMAILS` | Comma-separated bootstrap admin emails |
| `PAYMENTS_MODE` | `mock` (default) or `live` |
| `ESEWA_MODE` | `test` (default) or `production` |
| `ESEWA_MERCHANT_ID`, `ESEWA_SECRET`, `ESEWA_FORM_URL` | Live eSewa credentials |
| `ESEWA_INTENT_SECRET` | Only needed to verify Intent webhooks |
| `CONVEX_SITE_URL` | Public site URL used in checkout success/failure links |

Khalti is intentionally disabled on Convex: `/payments/khalti/initiate` returns
`503 KHALTI_NOT_CONFIGURED` instead of a dead checkout URL.

## HTTP endpoints

The app talks to `https://<deployment>.convex.site/api/v1`:

- `GET /health`, `GET /home`
- `GET /sites`, `/sites/:id`, `/sites/:id/ticket-types`, `/sites/:id/hotels`
- `GET /routes`, `/routes/:id`, `/events`, `/events/:id`, `/search`
- `GET /gems`, `/gems/:id`, `/gems/mine`, `/me/gems`; `POST /gems`
- `POST /auth/sync`, `GET/PATCH/DELETE /me`, `GET /me/export`
- Bookings, payments, tickets, friends, conversations, operator and admin routes

Send `Authorization: Bearer <Firebase ID token>` and `Accept-Language: en|ne`.
Responses match the Express contract: lists are `{data,page,pageSize,total}`,
single resources are `{data}`, and errors are `{error:{code,message}}`.

`POST /gems/uploads` still returns `503 STORAGE_NOT_CONFIGURED` on purpose. The
app uploads photos with `/upload` and sends the returned HTTPS URLs to
`POST /gems`.

## Image upload

```text
POST https://<deployment>.convex.site/upload
Authorization: Bearer <Firebase ID token>
Content-Type: image/jpeg | image/png | image/webp
Body: raw bytes (max 8 MB)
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

Firebase ID tokens are verified by `convex/auth.config.ts`, so anonymous uploads
are rejected. Legacy `photoKeys` from the old S3 flow are still accepted by
`POST /gems` and stored as private `incoming` photos until an editor processes
them.

## Local development

```bash
npx convex dev        # pushes functions and regenerates types
npx tsc --noEmit -p convex/tsconfig.json
```

`npx convex codegen` needs a configured deployment; the typecheck above works
offline against the checked-in `_generated` files.
