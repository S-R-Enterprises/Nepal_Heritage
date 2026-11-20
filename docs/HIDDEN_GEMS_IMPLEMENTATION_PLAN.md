# Hidden Gems — Camera, GPS & Offline Sync Implementation Plan

Source: `Hidden Gems Camera, GPS and Offline Sync Implementation Guide.docx` (19 Nov 2026).
Target: this repository (`Nepal_Heritage`) — Flutter app at `lib/`, Express/Prisma API at `server/`.

> Status: **feature code implemented; static and unit verification complete** (19 Nov 2026).
> All items in the file map below exist in `lib/` and `server/`.
>
> Verified: `flutter analyze` clean, `flutter test` 28/28 pass, API `npm run typecheck` clean,
> `npm test` 63/63 pass. `flutter build apk --debug` succeeds and produces
> `build/app/outputs/flutter-apk/app-debug.apk`. `android/app/build.gradle.kts` uses
> `compileSdk = 37` because `permission_handler_android` 13 requires it (targetSdk is unchanged).
>
> Guide gaps closed during verification: the weak-location option is now gated behind the 45 s
> timer (scenario 7), sign-out warns about unsent gems (16), expired signed URLs are renewed and
> retried (12), and the editor queue now shows capture flags/accuracy (`AdminGem` + `_GemCard`).
>
> Not yet done: the 18 on-device scenarios, the migration against a production DB copy, and the
> Render/R2 credential setup. None of this work is committed yet.

## 1. Goal

Replace the current "Submit a gem" form (name, description, manual lat/lng, gallery upload) with a
camera-first flow:

1. Open camera → GPS accuracy chip → shutter enabled at ≤ 30 m (or after a 45 s weak-signal escape).
2. On shutter: save compressed photo + GPS fix to a local SQLite queue **before any network call**.
3. Fill a short optional form (name, category, note, sacred/private, optional pin adjust), tap Save.
4. Row becomes `pending`; foreground sync, connectivity change, or Workmanager uploads it.
5. Photo goes straight to S3/R2 with a signed URL; gem creation is idempotent via `local_uuid`.
6. Editor reviews in the existing admin queue; app shows the decision in "My submissions".

**Acceptance criteria (from the guide):** airplane-mode capture saved < 2 s and survives restart;
automatic upload when connectivity returns; retry/double-tap/drop never creates duplicate gems; editor
sees photo, coordinates, accuracy and suspicion flags.

**Out of scope (per guide):** editing after send, video, reward payouts, on-device place recognition.

## 2. Current state vs. target

| Area | What exists now | What must change |
|---|---|---|
| Submit screen | `lib/features/gems/submit_gem_screen.dart`: name ≥3, description ≥20, manual lat/lng, gallery via `image_picker`, direct upload then `POST /gems` | Replace with camera capture flow; optional manual fallback decision below |
| My submissions | `lib/features/gems/gems_screen.dart` `_MyGemsTab` reads `GET /me/gems` (online only) | Read local Drift DB with status chips; merge server decision on sync |
| State | Riverpod 3, `go_router` 18 | Use existing stack; add providers, no new state package |
| Network | `lib/core/network/api_client.dart`: Dio + Firebase ID token interceptor, `/api/v1` base | Add 2 min send timeout for signed PUT, raw Dio for PUT, keep auth interceptor |
| Location | `geolocator` 14 already used in `gems_screen.dart`; permissions already in Android manifest | Add dedicated `LocationService` with accuracy gate, stale-fix rejection, mock flag |
| Camera | `image_picker` (gallery only) | Add `camera` package; camera-only capture; compress with `flutter_image_compress`, EXIF off |
| Local storage | `shared_preferences` only | Add `drift`, `sqlite3_flutter_libs`, `path_provider`; WAL-mode `gems.sqlite` |
| Background | none | Add `workmanager` (Android one-off on Save + 15-min periodic) |
| API | `POST /gems`, `GET /gems/:id`, `GET /me/gems`, `POST /uploads` (one signed URL, 5 min) | Extend with batch upload slots, idempotent create, mine/status refresh, validation + flags |
| DB | Prisma `Gem` / `GemPhoto`, status enum `pending/approved/rejected/needs_changes`, `GemPhoto.url` | Add capture-evidence columns, unique `(submitted_by, client_uuid)`, flags, audit events, photo metadata |
| Editor | `GET/PATCH /admin/gems`, `lib/features/admin/admin_gems_screen.dart`, XP awarded on approval via `admin.service.ts` | Show accuracy, flags, original + adjusted pin, photo; suppress XP for flagged gems until cleared |
| Jobs | `server/src/jobs/scheduler.ts` in-process (holds + reconciliation) | Add gem photo processing job (decision: reuse scheduler vs. pg-boss worker) |
| API spec | `packages/api-spec/openapi.yaml` | Document new/updated endpoints and 409 response |

## 3. Key adaptations from the guide (decisions to confirm)

1. **URLs:** the app already talks to `/api/v1/...`. We will extend the existing routes
   (`POST /gems`, `POST /uploads`, `GET /me/gems`) and add `POST /gems/uploads` + `GET /gems/mine`
   rather than creating a second `/v1/gems/*` namespace.
2. **Statuses:** keep the existing Prisma enum `pending → approved / rejected / needs_changes`.
   The guide's `pending_review/published/not_accepted` become local `serverStatus` values derived from
   the existing statuses. No destructive enum rename.
3. **Categories:** current enum is `viewpoint, temple, eatery, trail, other`; the guide uses
   `viewpoint, temple, trail, food, craft, other`. Recommendation: keep `eatery` for compatibility and
   add `food`/`craft` only if the editor/admin UI is updated in the same change.
4. **Manual fallback:** keep `submit_gem_screen.dart` as an online-only "Enter manually" path
   (`source = manual`) or delete it. Recommendation: keep it as a fallback, hidden behind a link.
5. **Job runner:** guide proposes `pg-boss` + separate Render background worker. This repo already has
   an in-process scheduler. Recommendation: add a DB-backed `process-gem` job to the existing scheduler
   first (no new infra); switch to pg-boss only if processing must survive web restarts independently.
6. **Offline pin adjust:** no offline map tiles are bundled. Recommendation: show a plain grid with the
   fix offline, and enable `flutter_map` drag-pin adjust only when online (guide's v1 suggestion).
7. **Storage:** reuse existing `STORAGE_*` S3-compatible env vars. Incoming photos go to a **private**
   prefix `gems/incoming/<uid>/<localUuid>/`, processed public copies to `gems/processed/<gemId>/`.
   Signed PUTs: 15 min, `image/jpeg` only, size checked server-side with `HeadObject` (≤ 6 MB).
8. **XP:** already awarded on admin approval. Extend the rule so `mocked_location` / `near_duplicate`
   gems do **not** award XP until an editor clears the flag on approval.

## 4. File-by-file implementation map

### Flutter app (`lib/`)

**New**
- `lib/features/gems/data/models/captured_fix.dart` — lat/lng, accuracy, timestamp, `isMocked`, altitude, heading.
- `lib/features/gems/data/location_service.dart` — permission handling, best-fix stream (last 10 s), 30 m gate, 20 s stale rule, 45 s weak override.
- `lib/features/gems/data/local/app_database.dart` (+ generated `.g.dart`) — Drift tables `gem_submissions`, `gem_photos_local` per guide §5.
- `lib/features/gems/data/local/database_provider.dart` — single shared opener, `gems.sqlite`, WAL mode, usable from background isolate.
- `lib/features/gems/data/queue_repository.dart` — `createDraft`, `saveDetails`, `claimDue`, `markSent/Failed/Rejected`, `photosFor`, `setUploadedKey`, `watchAll`.
- `lib/features/gems/data/gems_api.dart` — `requestUploads`, `putPhoto`, `createGem`, `mine`.
- `lib/features/gems/data/sync_service.dart` — one `runOnce()`: network check → signed URLs → PUT → create → status refresh.
- `lib/features/gems/application/capture_controller.dart` — take picture, compress (EXIF off), copy to app documents, create draft row.
- `lib/features/gems/application/sync_trigger.dart` — start after login; connectivity + resume triggers.
- `lib/features/gems/application/providers.dart` — Riverpod providers for all of the above.
- `lib/features/gems/presentation/capture_screen.dart`, `gem_details_form.dart`, `adjust_pin_screen.dart`, `my_submissions_screen.dart`.
- `lib/features/gems/presentation/widgets/accuracy_chip.dart`, `shutter_button.dart`, `sync_status_chip.dart`, `location_help_dialog.dart`.
- `lib/core/background/background_sync.dart`, `lib/core/background/build_sync_for_background.dart` — Workmanager dispatcher + isolate-safe rebuild of Dio/DB/Firebase token source.

**Modified**
- `pubspec.yaml` — add `camera`, `drift`, `drift_dev`, `sqlite3_flutter_libs`, `path_provider`, `path`, `workmanager`, `flutter_image_compress`, `uuid`, `permission_handler` (keep current versions of Riverpod/GoRouter/Dio/Firebase).
- `lib/main.dart` — `initBackgroundSync()` after Firebase init (guard when Firebase unavailable).
- `lib/core/router/app_router.dart` — add `/gems/new`, `/gems/new/:id/details`, `/gems/new/:id/pin`, `/gems/mine`; keep `/gems/submit` for manual fallback.
- `lib/features/gems/gems_screen.dart` — route FAB to capture; `My submissions` tab uses local queue stream.
- `lib/l10n/app_en.arb`, `app_ne.arb` + regenerated `lib/l10n/generated/*` — new strings (accuracy states, sync chips, help dialog, privacy line).
- `android/app/src/main/AndroidManifest.xml` — add `ACCESS_NETWORK_STATE`, Workmanager `WAKE_LOCK` if required; `minSdk >= 21` in `android/app/build.gradle.kts`.
- `ios/Runner/Info.plist` — location/camera usage strings (next-app-open sync on iOS).

### Backend (`server/`)

**New / modified**
- `server/prisma/migrations/20261119_gems_camera_sync/migration.sql` — extend `gems`/`gem_photos`, add `gem_status_events`, `haversine_m`, `gems_within_radius`, unique `(submitted_by, client_uuid)`; safe/re-runnable, adapted to existing column names and enum statuses.
- `server/prisma/schema.prisma` — add the new fields/models matching the guide §8, preserving BigInt IDs and existing enums.
- `server/src/modules/gems/gems.schemas.ts` — extend create schema (camera fields, `localUuid`, `photoKeys`, strict unknown-field rejection) + upload slot schema.
- `server/src/modules/gems/gems.service.ts` — idempotent create (`ON CONFLICT DO NOTHING`, 409 with same id), flags, `mine()` status projection, distance helper.
- `server/src/modules/gems/gems.controller.ts`, `gems.routes.ts` — `POST /gems/uploads`, updated `POST /gems`, `GET /gems/mine`, 201/409 responses.
- `server/src/modules/uploads/uploads.service.ts` (+ schema/controller/routes) — 1–3 signed URLs/15 min, private key prefix, `HeadObject` checks.
- `server/src/jobs/processGem.ts` — decode/re-encode with `sharp`, strip EXIF, resize ≤ 1600 px, save metadata/hash, near-duplicate via `gems_within_radius`, reverse geocode (non-blocking).
- `server/src/jobs/scheduler.ts` (or new `boss.ts`/`worker.ts` if pg-boss chosen) — pick up `incoming` photos and process.
- `server/src/common/middleware/rateLimit.ts` — gem-specific 20/day + upload 30/hour limiters keyed by UID.
- `server/src/modules/admin/admin.service.ts`, `admin.schemas.ts`, `admin.controller.ts` — queue includes accuracy, flags, original/adjusted pins, pin-moved distance; decision can clear a flag before XP award.
- `server/src/modules/progress/xp.rules.ts` / `admin.rules.ts` — suppress XP for flagged gems unless cleared.
- `server/src/config/envSchema.ts`, `render.yaml` — new env vars (limits, retention, job config; worker service only for pg-boss).
- `packages/api-spec/openapi.yaml` — new endpoints, request/response schemas, 409 response.

### Tests & docs
- Flutter: `test/features/gems/location_service_test.dart`, `queue_repository_test.dart`, `sync_service_test.dart`, `integration_test/offline_capture_test.dart`.
- Server: `server/test/gems.create.test.ts`, `gems.idempotency.test.ts`.
- `docs/legal/PRIVACY.md`, `docs/STORE_LISTING.md` — location/photo disclosure, Data safety form wording.

## 5. Phased build order

| Phase | Deliverable | Verify |
|---|---|---|
| 0. Prereqs | Confirm decisions in §3; backup Render DB; create private R2 bucket + token; add env vars | Staging DB accessible; storage credentials present |
| 1. DB + contract | Prisma migration, schema, OpenAPI update | Migration runs on a **copy** of production; `npx prisma generate` and API typecheck pass |
| 2. Backend | Upload slots, idempotent create, mine, rate limits, processing job, admin queue fields, XP rule | Vitest validation/idempotency tests pass; curl replay returns 201 then 409 with same id |
| 3. Flutter foundations | Packages, permissions, Drift DB (WAL), queue repo, providers, token-aware API | `flutter analyze`; drift migration test; queue backoff unit tests |
| 4. Camera + GPS + UI | LocationService, CaptureController, capture/details/pin/my-submissions screens + chips/dialogs | Real phone outdoors: chip green ≤ 15 m; shutter blocked > 30 m; 45 s override; permission/denied dialogs |
| 5. Sync | GemsApi, SyncService, foreground triggers | Online full flow; airplane-mode capture then reconnect; drop after photo 1 of 3 |
| 6. Background | Workmanager registration + isolate builder | One-off after Save; 15-min periodic; app-closed upload on Android |
| 7. Hardening | All 18 guide scenarios, code cross-review, privacy/store docs | `flutter test`, `flutter analyze`, `npm test`, `npm run typecheck`, internal test build |

## 6. Test scenarios (from guide §12)

1. Airplane-mode capture → saved < 2 s, Pending sync. 2. Force-stop + reboot → rows/photos survive.
3. Network returns with app open → uploads, chip → In review. 4. Network returns with app closed → Workmanager uploads.
5. Drop during photo 2 of 3 → photo 1 not re-uploaded, gem created once. 6. Replay POST /gems twice → 201 then 409, one row.
7. Weak signal → red chip, 45 s continue, low_accuracy flag. 8. Deny location forever → settings dialog.
9. Location off → clear message, no located photo. 10. Fake GPS → mocked_location flag, no XP.
11. Clock ahead → bad_time → rejected_local. 12. >15 min before upload → new signed URLs.
13. Render asleep → 2 min timeout/retry. 14. 20 offline gems → drain 3 at a time, no duplicates.
15. Storage full → clear error, no half-save. 16. Sign out/in as another user → no cross-account send.
17. Two gems < 50 m → near_duplicate. 18. Editor approves → status syncs to phone, XP once.

## 7. Risks / open questions

- Are R2/S3 credentials and a staging Render database available for end-to-end testing?
- Confirm category set (`eatery` vs `food`/`craft`) and whether the manual-entry screen stays.
- Confirm job runner: existing `scheduler.ts` vs new pg-boss Render worker.
- Confirm whether offline pin adjustment is required for v1 (otherwise online-only).
- Confirm iOS scope (guide: next-app-open only; Workmanager is Android).

## 8. Definition of done

All 18 scenarios pass on a real Android device; migration verified on a restored copy of the production
database; flagged gems render correctly in the editor queue; `flutter analyze`, `flutter test`,
`npm test` and `npm run typecheck` are green; privacy/Data safety text updated before release.
