# Security checklist — Nepal Heritage

Phase 7 sign-off document. It records what is implemented in the repository, what
was verified locally, and what still needs a staging or production environment.
Update the status column and sign the bottom of the file before private beta.

Legend: **Done** = implemented and verified locally, **Staging** = implemented but
must be exercised against a real environment, **Open** = not implemented yet.

## 1. Authentication and authorization

| Control | Where | Status |
| --- | --- | --- |
| Firebase ID token verified on every private route | `server/src/common/middleware/authenticate.ts` | Done |
| Revoked/expired tokens rejected (`verifyIdToken(token, true)`) | same | Done |
| Role hierarchy: traveler < operator < admin | `server/src/common/middleware/requireRole.ts` | Done |
| Operator routes limited to assigned sites | `operator.rules.ts`, `canManageSite` | Done |
| Admin-only routes guarded server-side, not just in the app | `admin.routes.ts` `requireRole('admin')` | Done |
| Last admin cannot be demoted | `admin.rules.ts` `blocksLastAdmin` | Done |
| Booking and ticket reads scoped to the owner | `bookings.service.ts`, `tickets.service.ts` | Done |
| Refunds restricted to admins and paid bookings | `admin.rules.ts`, `admin.controller.ts` | Done |
| Every operator/admin mutation writes an audit row | `common/utils/audit.ts` | Done |
| Sign-in sync is rate-limited by IP | `auth.routes.ts` | Done |
| Provider tokens are never trusted for role | role read from `users.role` in the database | Done |

Tests: `server/test/security.test.ts`, `server/test/admin.rules.test.ts`,
`server/test/booking.rules.test.ts`.

## 2. Request and transport hardening

| Control | Where | Status |
| --- | --- | --- |
| Helmet security headers | `app.ts` | Done |
| CORS allow-list from `CORS_ORIGINS` | `app.ts` | Done |
| JSON body limit 256 kB | `app.ts` | Done |
| Pagination capped at 50 rows | `common/utils/pagination.ts` | Done |
| Zod validation on params, query and body | every `*.routes.ts` | Done |
| Idempotency-Key format enforced | `common/middleware/idempotency.ts` | Done |
| Default per-user limit 100 req/min | `rateLimit.ts` | Done |
| Public webhook/checkout limit 60 req/min per IP | `publicRateLimit` on `paymentsPublicRoutes` | Done |
| HTTPS-only API URL and CORS origins in production | `config/envSchema.ts` | Done |
| Production refuses to start without QR secret / gateway creds | `config/envSchema.ts` | Done |
| Firebase Admin credentials required in production | `config/firebase.ts` | Done |
| Trust proxy set for the platform load balancer | `app.ts` (`trust proxy`, 1 hop) | Staging |

Tests: `server/test/headers.test.ts` starts the app on a random port and asserts
the CSP, `nosniff`, `frame-ancestors`, unknown-route behaviour and that health
checks are not rate-limited.

## 3. Payments and tickets

| Control | Where | Status |
| --- | --- | --- |
| App never sends prices; server computes the total | `bookings.service.ts` | Done |
| Country category comes from the user profile, not the request | `bookings.service.ts`, `ticketCategoryFor` | Done |
| Stock is decremented only inside a transaction | `bookings.service.ts` | Done |
| Holds expire after `HOLD_MINUTES` | `bookings.service.ts` | Done |
| Payment amount re-checked against the booking | gateway adapters | Done |
| eSewa webhook HMAC verified with timing-safe compare | `esewa.adapter.ts` | Done |
| Khalti payment status looked up server-side | `khalti.adapter.ts` | Staging |
| Duplicate webhook is idempotent | `handlePaymentWebhook` | Done |
| Tickets issued only after verified payment | `payments.service.ts` `finalizePayment` | Done |
| QR tokens are 32 random bytes, HMAC-wrapped when `QR_HMAC_SECRET` is set | `common/utils/qr.ts` | Done |
| Scan requires operator role and checks site ownership | `tickets.service.ts` | Done |
| QR token replay is recorded in `ticket_scans` | `tickets.service.ts` | Done |
| Live refunds are disabled until gateway support lands | `payments.service.ts` returns `REFUND_GATEWAY_NOT_ENABLED` | Done by design |

**Before private beta:** run one real sandbox payment for each gateway, confirm the
webhook path, then refund it in the gateway dashboard and reconcile.

## 4. Data protection and logging

| Control | Where | Status |
| --- | --- | --- |
| Authorization, cookies, tokens, email and phone redacted from logs | `common/utils/logger.ts` | Done |
| `.env`, keystores and `key.properties` gitignored | root and `server/.gitignore`, `android/.gitignore` | Done |
| Account deletion supported (`DELETE /me`) | `users.controller.ts` | Done |
| Data export supported (`GET /me/export`) | `users.controller.ts` | Done |
| Card data never touches the server | hosted gateway checkout only | Done |
| Raw webhook body kept for signature verification | `app.ts` `verify` hook | Done |
| MySQL backups encrypted at rest | hosting provider | Open / hosting |
| Crash reporting and alerting (Sentry) | `SENTRY_DSN` placeholder, not wired | Open |

## 5. Dependency and build security

| Control | Status |
| --- | --- |
| `npm audit` run before each release | Staging (no lockfile policy yet) |
| `flutter pub outdated` reviewed before each release | Staging |
| Release APK/AAB signed with an upload key from `android/key.properties` | Done in Gradle; key not created here |
| Release build obfuscated with `--obfuscate --split-debug-info` | Documented in `docs/RELEASE_CHECKLIST.md` |
| Debug signing refuses to publish (Play rejects it) | Gradle warns and falls back for local runs only |
| App Check / Play Integrity for API calls | Open — needs Firebase project and device testing |
| ZAP baseline scan of the API | Staging (needs a deployed environment) |

## 6. Known gaps accepted for private beta

1. No live gateway credentials in this repository, so sandbox payment and refund
   flows are unverified.
2. No staging host, so TLS, proxy headers, CORS in production and ZAP cannot be
   exercised.
3. Sentry is configured as an environment placeholder only.
4. App Check / Play Integrity is documented but not enabled; the API still
   requires a valid Firebase token, which is the primary control.
5. MySQL backup and restore drill has not run because no MySQL instance is
   available here. Procedure is in `docs/BACKUP_RESTORE.md`.
6. Rate limiting is in-memory; a multi-instance deployment needs a shared store
   (Redis) before public launch.

## 7. Sign-off

Add name, role, date and evidence links (CI run, ZAP report, sandbox payment IDs)
for each line.

- [ ] Person A — backend, payments, security, deployment
- [ ] Person B — Flutter app, accessibility, release build
- [ ] Product owner — policies and store listing
