# Document-to-code gap report

Reviewed 25 Nov 2026 against:

- `Blueprint.txt`
- `Database and API.txt`
- `Build plan.txt`
- `Hidden Gems Camera, GPS and Offline Sync Implementation Guide.txt`
- `docs/HIDDEN_GEMS_IMPLEMENTATION_PLAN.md`

Legend: **DONE** = implemented in the current repo, **PARTIAL** = present but narrower than the document, **MISSING** = not found.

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
| Signed uploads | PARTIAL | `uploads.service.ts` works; R2/storage env and lifecycle config are not in `render.yaml`. |
| FCM push notifications | MISSING | No `firebase_messaging` dependency or notification handling. |
| Sentry + uptime monitoring | PARTIAL | Placeholder only; no SDK wired. |
| Cloudflare/WAF, Play Integrity, App Check | MISSING | No config or code found. |
| Generated Dart client / admin web app | MISSING | Hand-written client and Flutter admin UI only. |
| Core database schema | DONE | 24 Prisma models with snake_case/BigInt/UTC conventions. |
| Gem capture database columns, radius helper, idempotency | DONE | Migration includes evidence columns, Haversine helper, unique `(submitted_by, client_uuid)`, status events. |
| Reverse geocoding | MISSING | `processGem.ts` still has a TODO. |
| Worker-side EXIF stripping / auto-orient / resize | PARTIAL | Phone compresses with EXIF off; worker validates/copies JPEG only. |
| 30-day upload lifecycle cleanup | MISSING | No bucket lifecycle configuration in repo. |
| Migration rehearsal on production copy | MISSING | No restore-drill evidence; migration explicitly did not touch a live DB. |
| `/api/v1` API conventions | DONE | Pagination, JSON, UTC, auth, errors, OpenAPI. |
| Account/content/booking/payment/ticket/operator/progress APIs | DONE | Present under `server/src/modules/**`. |
| Full admin CRUD + reconciliation | PARTIAL | Gems, bookings, users, hotels, events and audit exist; full content CRUD and reconciliation endpoints do not. |
| Hidden Gems API behavior | PARTIAL | Uploads, create, mine, review/decision implemented; paths/roles/status names differ from the guide. |
| Idempotent gem create, validation, rate limits, suspicion flags | DONE | Implemented and tested. |
| OpenAPI updated for gems | DONE | OpenAPI includes gems and admin gem fields. |
| Camera/GPS/offline queue/sync implementation | DONE | Drift queue, signed URL upload, idempotent create, sync triggers, background sync, weak GPS gating. |
| Background sync app-closed acceptance run | PARTIAL | Code present; no real-device closed-app evidence in repo. |
| Admin review evidence panel | DONE | Photo, coordinates, accuracy, flags, both pins and pin-moved distance are shown. |
| Audit logs | DONE | Admin/operator actions logged and visible in app. |
| Backend unit tests | DONE | Booking, XP, admin rules, gems, idempotency, security, headers tests. |
| Backend Supertest integration tests | MISSING | No integration-style test files found. |
| Flutter tests | PARTIAL | Unit/widget + offline capture integration test; no full E2E suite. |
| CI checks, security workflow, staging deploy | DONE | Present in `.github/workflows`. |
| OWASP ZAP | MISSING | No workflow or script. |
| k6 load test | PARTIAL | Script exists; no CI execution evidence. |
| Release build | DONE | Signed/obfuscated release workflow present. |
| Backup/restore/incident docs | PARTIAL | Runbooks exist; no executed restore proof. |
| Privacy/store text | PARTIAL | Store listing exists; `docs/legal/PRIVACY.md` absent. |
| Real-device 18 acceptance scenarios | MISSING | No execution evidence in repo. |

## Highest-value remaining work

1. Add privacy/legal text and wire FCM notifications.
2. Set R2/storage env values and 30-day lifecycle cleanup; rehearse restore on a DB copy.
3. Add worker-side image processing with `sharp` (EXIF strip, auto-orient, resize).
4. Add integration tests for the API and a full Flutter E2E flow.
5. Add Sentry/App Check/OWASP ZAP if the project is moving to production hardening.
6. Fill remaining admin content CRUD/reconciliation endpoints only if those admin surfaces are actually needed; the current app uses a narrower admin workflow.

Items intentionally **not** planned from the older docs: separate admin web app, generated Dart client, MySQL, pg-boss worker, and `editor` role. They conflict with the current architecture and working implementation.
