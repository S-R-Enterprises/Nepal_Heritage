# Document-to-code gap report

Reviewed 3 Dec 2026 against:

- `Blueprint.txt`
- `Database and API.txt`
- `Build plan.txt`
- `Hidden Gems Camera, GPS and Offline Sync Implementation Guide.txt`
- `Hidden Gems Camera, GPS and Offline Sync Implementation Guide (3).docx`
- `docs/HIDDEN_GEMS_IMPLEMENTATION_PLAN.md`

Legend: **DONE** = implemented in the current repo, **PARTIAL** = present but narrower than the document, **MISSING** = not found.

> Local-tooling note: `server/node_modules/.prisma` is not tracked. After switching branches, run
> `npx prisma generate` in `server/` before `npm run typecheck`; otherwise the generated client can
> belong to the other branch's schema.

## Reconciliation decisions

These older document details are superseded by the current implementation:

| Older document detail | Current source of truth |
|---|---|
| MySQL + local filesystem uploads | PostgreSQL + Prisma + S3-compatible signed uploads |
| `/v1/gems` conceptual paths | `/api/v1/gems*` canonical paths |
| pg-boss worker | In-process DB-driven scheduler (`server/src/jobs/scheduler.ts`) |
| `editor` role and `published/removed` states | `traveler/operator/admin` roles and `approved/rejected/needs_changes` |
| `apps/api`, `apps/mobile`, `apps/web`, generated Dart client | Root `server/`, root `lib/`, Flutter admin screens, hand-written API client |

## Summary

| Area | Status | Notes |
|---|---|---|
| Android-first Flutter feature set | DONE | Home, search, sites, treks, festivals, gems, booking, tickets, progress, scanner, profile, admin, operator, auth, onboarding are wired in `lib/core/router/app_router.dart`. |
| Node/Express/TypeScript API + security middleware | DONE | `/api/v1`, Zod, Firebase auth verification, Helmet, CORS, rate limits, health check. |
| Prisma migrations, seed, CI gates | DONE | Migrations, seed, typecheck/lint/test/analyze/build workflows present. |
| Signed uploads | PARTIAL | Gems and admin photos now upload to Convex over HTTPS. The legacy S3 path in `uploads.service.ts` still needs Render storage credentials before it can be used. |
| FCM push notifications | MISSING | No `firebase_messaging` dependency or notification handling. |
| Sentry + uptime monitoring | PARTIAL | Placeholder only; no SDK wired. |
| Cloudflare/WAF, Play Integrity, App Check | MISSING | No config or code found. |
| Generated Dart client / admin web app | MISSING | Hand-written client and Flutter admin UI only. |
| Core database schema | DONE | 24 Prisma models with snake_case/BigInt/UTC conventions. |
| Gem capture database columns, radius helper, idempotency | DONE | Migration includes evidence columns, Haversine helper, unique `(submitted_by, client_uuid)`, status events. |
| Reverse geocoding | DONE | Best-effort `fillGemLocationNames()` fills municipality/address from an optional provider; failures never block processing. |
| Worker-side EXIF stripping / auto-orient / resize | DONE | `sharp` re-encodes every camera photo with metadata stripped; tested in `server/test/gems.process.test.ts`. |
| 30-day upload lifecycle cleanup | DONE | Originals move to a private archive after processing and the scheduler deletes them after `GEM_ARCHIVE_RETENTION_DAYS` (30 by default). Bucket lifecycle rules are still optional. |
| Migration rehearsal on production copy | MISSING | No restore-drill evidence; migration explicitly did not touch a live DB. |
| `/api/v1` API conventions | DONE | Pagination, JSON, UTC, auth, errors, OpenAPI. |
| Account/content/booking/payment/ticket/operator/progress APIs | DONE | Present under `server/src/modules/**`. |
| Full admin CRUD + reconciliation | PARTIAL | Gems, bookings, users, hotels, events and audit exist; full content CRUD and reconciliation endpoints do not. |
| Hidden Gems API behavior | DONE | Uploads, idempotent create, mine, owner withdrawal of pending gems, review/editor edits implemented; paths/roles/status names differ from the guide by decision. |
| Idempotent gem create, validation, rate limits, suspicion flags | DONE | Implemented and tested; editor can now clear verified flags before XP is awarded. |
| OpenAPI updated for gems | DONE | OpenAPI includes gems, admin gem fields, editor review inputs and owner withdrawal. |
| Camera/GPS/offline queue/sync implementation | DONE | Drift queue, Convex HTTPS photo upload, idempotent create, silent sync triggers, background sync, weak GPS gating. No user-facing location readout or background-sync prompt. |
| Discover / Camera / Memories pager (guide 3) | DONE | `GemsPager` + injectable builders, 3-column local Memories grid, status badges, full-screen viewer with Save / Send now / Delete or withdraw, bottom-nav hiding and active-only camera/GPS lifecycle. |
| Background sync app-closed acceptance run | PARTIAL | Code present; no real-device closed-app evidence in repo. |
| Admin review evidence panel | DONE | Photo, coordinates, accuracy, flags, both pins and pin-moved distance are shown. |
| Audit logs | DONE | Admin/operator actions logged and visible in app. |
| Backend unit tests | DONE | Booking, XP, admin rules, gems, idempotency, public-photo privacy, withdrawal, archive cleanup, log redaction, account deletion, admin review, image processing, security, headers tests. |
| Backend Supertest integration tests | MISSING | No integration-style test files found. |
| Flutter tests | PARTIAL | Unit/widget tests for queue, sync, location, onboarding, gallery, capture→preview Send/discard, pager navigation, bottom-nav state and memory action rules; no full device E2E suite. |
| CI checks, security workflow, staging deploy | DONE | Present in `.github/workflows`. |
| OWASP ZAP | MISSING | No workflow or script. |
| k6 load test | PARTIAL | Script exists; no CI execution evidence. |
| Release build | DONE | Signed/obfuscated release workflow present. |
| Backup/restore/incident docs | PARTIAL | Runbooks exist; no executed restore proof. |
| Privacy/store text | PARTIAL | Store listing includes precise location; privacy policy documents private originals, archive retention, exact-pin rounding, withdrawal and account deletion. Legal entity/date/contact placeholders and final Data safety wording still need owner input. |
| Real-device 25 acceptance scenarios (guide 3) | MISSING | No execution evidence in repo. |
| Entity imagery for sites, festivals, treks and gems | DONE | Curated Wikimedia Commons photos are hosted in Convex, mapped by id/name/category in Flutter and the API, and credited in `docs/image-credits.md`. Admin site photo replacement is wired into the app and API. |
| Production image backfill | PARTIAL | `npm run images:apply` fills only missing site photos and event/route covers. It needs an admin database connection and a dry run against a production copy before it is run. |

## Highest-value remaining work

1. Wire FCM notifications.
2. Set R2/storage credentials and an optional bucket lifecycle rule; rehearse restore on a DB copy.
3. Run the guide (3) 25 real-device acceptance scenarios (pager swipes, bottom-nav hiding, camera/GPS lifecycle, airplane-mode send/restart/reconnect) and a staging API pass.
4. Add integration tests for the API and a full Flutter E2E flow.
5. Add Sentry/App Check/OWASP ZAP if the project is moving to production hardening.
6. Fill remaining admin content CRUD/reconciliation endpoints only if those admin surfaces are actually needed; the current app uses a narrower admin workflow.

Items intentionally **not** planned from the older docs: separate admin web app, generated Dart client, MySQL, pg-boss worker, and `editor` role. They conflict with the current architecture and working implementation.
