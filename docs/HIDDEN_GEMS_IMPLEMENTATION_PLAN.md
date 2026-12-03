# Hidden Gems — Camera, GPS & Offline Sync Implementation Plan

Source: `Hidden Gems Camera, GPS and Offline Sync Implementation Guide.docx` (19 Nov 2026), plus
`Hidden Gems Camera, GPS and Offline Sync Implementation Guide (3).docx` for the Discover / Camera /
Memories pager and scenarios 19–25.
Target: this repository (`Nepal_Heritage`) — Flutter app at `lib/`, Express/Prisma API at `server/`.

> Status: **camera-first flow and Discover / Camera / Memories pager implemented; static and unit
> verification complete** (30 Nov 2026).
> The guide's typing-based submit/details/pin screens were intentionally removed: the photographer
> only captures, previews, then chooses Send / Save to phone / discard. Editors fill in the details.
>
> Verified after the final edits: `flutter analyze` clean, `flutter test` 68/68 pass, API
> `npm run typecheck` clean, `npm test` 134/134 pass. `flutter build apk --debug` succeeded earlier;
> `android/app/build.gradle.kts` uses `compileSdk = 37` because `permission_handler_android` 13
> requires it (targetSdk is unchanged).
>
> Guide gaps closed: EXIF-free capture, worker-side EXIF stripping/auto-orient/resize, private
> `gems/incoming/` photos hidden from public URLs with short-lived editor reads, private original
> archive with 30-day cleanup, best-effort reverse geocoding, redacted request logs, sensitive-pin
> rounding, editor edits with `moved_pin_far` and `sacred_or_private` flags and clearable flags,
> review gating/audit trail, owner withdrawal of pending gems, account-deletion cleanup, local JPEG
> cleanup after a terminal decision, one-time background-tip, location prompt only in onboarding or
> via the camera help card, Save-to-gallery independent of Send, and the guide (3) Discover / Camera /
> Memories pager with a 3-column local-photo grid.
>
> Not yet done: all 25 on-device scenarios from guide (3), the migration against a production DB
> copy, and the Render/R2 credential setup. None of this work is committed yet.

## 1. Goal

Replace the old "Submit a gem" form (name, description, manual lat/lng, gallery upload) with the
guide's no-typing flow:

1. Ask for location permission only in first-launch onboarding, or from the camera help card.
2. Open camera → GPS runs silently (no accuracy chip or location readout) → shutter enabled at
   ≤ 30 m (or after a 45 s weak-signal escape, capped at the API's 100 m maximum). Camera boot
   calls `checkStatus()` only.
3. Shutter writes a temporary EXIF-free JPEG to cache. It is **not** queued.
4. Preview offers **Send to Hidden Gems**, **Save to phone** and discard, with no location readout.
   Send copies the shot into app storage, queues it as `pending` and triggers sync silently; Save
   uses the gallery independently.
5. The worker uploads to private `gems/incoming/`, then cleans/resizes and publishes only the
   `ready` copy. Creation is idempotent via `(submitted_by, client_uuid)`.
6. An editor fills in name/category/description, the sacred/private switch and the final pin.
   The server records `moved_pin_far` (> 500 m) and `sacred_or_private`, gates approval on photos
   being `ready`, and shows the decision in "My submissions".

**Acceptance criteria (from the guide):** airplane-mode capture saved < 2 s and survives restart;
automatic upload when connectivity returns; retry/double-tap/drop never creates duplicate gems; editor
sees photo, coordinates, accuracy and suspicion flags.

**Out of scope (per guide):** editing after send, video, reward payouts, on-device place recognition.

## 2. Current state vs. target

| Area | What exists now | What must change |
|---|---|---|
| Submit screen | `lib/features/gems/submit_gem_screen.dart`: name ≥3, description ≥20, manual lat/lng, gallery via `image_picker`, direct upload then `POST /gems` | Deleted; replaced by camera → preview → Send/Save/discard. Editors fill in details. |
| My submissions | `lib/features/gems/gems_screen.dart` `_MyGemsTab` reads `GET /me/gems` (online only) | Read local Drift DB with status chips; merge server decision on sync |
| Gems navigation (guide 3) | `GemsScreen` uses two tabs plus separate `/gems/capture` and `/gems/mine` routes | Replace with `GemsPager`: Discover → full-screen Camera → Memories grid; hide bottom tabs and stop camera/GPS off the camera page |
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
4. **Manual fallback:** deleted intentionally. Guide `(1)` says the photographer types nothing;
   `submit_gem_screen.dart`, `gem_details_form.dart` and `adjust_pin_screen.dart` were removed.
5. **Job runner:** guide proposes `pg-boss` + separate Render background worker. This repo already has
   an in-process scheduler. Recommendation: add a DB-backed `process-gem` job to the existing scheduler
   first (no new infra); switch to pg-boss only if processing must survive web restarts independently.
6. **Pin adjust:** moved to the editor. The photographer never edits the pin offline; the Flutter
   admin review dialog moves it and the server flags a > 500 m shift as `moved_pin_far`.
7. **Storage:** reuse existing `STORAGE_*` S3-compatible env vars. Incoming photos go to a **private**
   prefix `gems/incoming/<uid>/<localUuid>/`, processed public copies to `gems/processed/<gemId>/`.
   Signed PUTs: 15 min, `image/jpeg` only, size checked server-side with `HeadObject` (≤ 6 MB).
8. **XP:** already awarded on admin approval. Extend the rule so `mocked_location` / `near_duplicate`
   gems do **not** award XP until an editor clears the flag on approval.
9. **Private originals:** incoming rows store a `private://` marker in `gem_photos.url`; the public
   mapper emits only `ready` photos, and editors receive short-lived signed GET URLs. After publishing
   the clean copy, the original moves to `gems/archive/` and is deleted after 30 days.
10. **Logging:** paths are logged with the gem id but without query strings, coordinates or object keys.
11. **Withdrawal:** owners may `DELETE /gems/:id` only while `pending`; decided gems stay for audit.
    Account deletion removes submitted gems, photo rows and their storage objects.
12. **Local cleanup:** the app deletes queued JPEGs when sync reports `approved`/`rejected`; the status
    row stays so "My submissions" still shows the editor decision. A one-time tip explains background
    sync after the first successful Send.
13. **Guide (3) pager:** the Gems tab is now Discover / Camera / Memories. The camera and GPS start
    only while the camera page is active. Memories reads the same local queue, uses a 3-column grid,
    and offers Save / Send now / Delete for local rows. Sent rows are never deleted locally; an
    in-review row can still be withdrawn via the server endpoint. `/gems/mine` remains available for
    the fuller list.

## 4. File-by-file implementation map

### Flutter app (`lib/`)

**New**
- `lib/features/gems/data/models/captured_fix.dart` — lat/lng, accuracy, timestamp, `isMocked`, altitude, heading.
- `lib/features/gems/data/location_service.dart` — permission handling, best-fix stream (last 10 s), 30 m gate, 20 s stale rule, 45 s weak override.
- `lib/features/gems/data/local/app_database.dart` (+ generated `.g.dart`) — Drift tables `gem_submissions`, `gem_photos_local` per guide §5.
- `lib/features/gems/data/local/database_provider.dart` — single shared opener, `gems.sqlite`, WAL mode, usable from background isolate.
- `lib/features/gems/data/queue_repository.dart` — `createDraft`, `markPending`, `claimDue`, `markSent/Failed/Rejected`, `photosFor`, `setUploadedKey`, `deleteSubmission`, `watchAll`.
- `lib/features/gems/data/gems_api.dart` — `requestUploads`, `putPhoto`, `createGem`, `mine`.
- `lib/features/gems/data/sync_service.dart` — one `runOnce()`: network check → signed URLs → PUT → create → status refresh.
- `lib/features/gems/application/capture_controller.dart` — `capture()` writes a temp EXIF-free JPEG;
  `send()` copies it to app storage, queues a `pending` row and schedules sync; `discard()` deletes it.
- `lib/features/gems/application/sync_trigger.dart` — start after login; connectivity + resume triggers.
- `lib/features/gems/application/providers.dart` — Riverpod providers for all of the above.
- `lib/features/gems/presentation/capture_screen.dart`, `capture_preview_screen.dart`,
  `location_onboarding_screen.dart`, `my_submissions_screen.dart`.
- `lib/features/gems/presentation/discover_page.dart`, `gems_pager.dart`, `memories_screen.dart` —
  guide (3) Discover / Camera / Memories pager, local-photo grid and full-screen memory viewer.
- `lib/features/gems/presentation/widgets/accuracy_chip.dart`, `shutter_button.dart`, `sync_status_chip.dart`, `location_help_dialog.dart`.
- `lib/core/background/background_sync.dart`, `lib/core/background/build_sync_for_background.dart` — Workmanager dispatcher + isolate-safe rebuild of Dio/DB/Firebase token source.

**Modified**
- `pubspec.yaml` — add `camera`, `drift`, `drift_dev`, `sqlite3_flutter_libs`, `path_provider`, `path`, `workmanager`, `flutter_image_compress`, `uuid`, `permission_handler` (keep current versions of Riverpod/GoRouter/Dio/Firebase).
- `lib/main.dart` — `initBackgroundSync()` after Firebase init (guard when Firebase unavailable).
- `lib/core/router/app_router.dart` — routes `/gems/capture`, `/gems/new` (alias), `/gems/preview`,
  `/gems/location-onboarding`, `/gems/mine`; removed `/gems/submit` and the old details/pin routes.
- `lib/features/gems/gems_screen.dart` — thin route entry point that returns `GemsPager`.
- `lib/features/shell/app_shell.dart` — watches `showBottomNavProvider` and hides the bottom tabs on
  the camera and Memories pages.
- `lib/l10n/app_en.arb`, `app_ne.arb` + regenerated `lib/l10n/generated/*` — new strings (accuracy states, sync chips, help dialog, privacy line).
- `android/app/src/main/AndroidManifest.xml` — add `ACCESS_NETWORK_STATE`, Workmanager `WAKE_LOCK` if required; `minSdk >= 21` in `android/app/build.gradle.kts`.
- `ios/Runner/Info.plist` — location/camera usage strings (next-app-open sync on iOS).

### Backend (`server/`)

**New / modified**
- `server/prisma/migrations/20261119_gems_camera_sync/migration.sql` — extend `gems`/`gem_photos`, add `gem_status_events`, `haversine_m`, `gems_within_radius`, unique `(submitted_by, client_uuid)`; safe/re-runnable, adapted to existing column names and enum statuses.
- `server/prisma/schema.prisma` — add the new fields/models matching the guide §8, preserving BigInt IDs and existing enums.
- `server/src/modules/gems/gems.schemas.ts` — extend create schema (camera fields, `localUuid`, `photoKeys`, strict unknown-field rejection) + upload slot schema.
- `server/src/modules/gems/gems.service.ts` — idempotent create (`ON CONFLICT DO NOTHING`, 409 with same id), flags, `mine()` status projection, distance helper.
- `server/src/modules/gems/gems.controller.ts`, `gems.routes.ts` — `POST /gems/uploads`, updated `POST /gems`, `GET /gems/mine`, owner-only `DELETE /gems/:id`, 201/409 responses.
- `server/src/modules/uploads/uploads.service.ts` (+ schema/controller/routes) — 1–3 signed URLs/15 min, private key prefix, `HeadObject` checks, short-lived editor reads and object deletion helpers.
- `server/src/jobs/processGem.ts` — decode/re-encode with `sharp`, strip EXIF, resize ≤ 1600 px, save
  metadata/hash, near-duplicate via `gems_within_radius`, best-effort reverse geocoding, private original archive.
- `server/src/jobs/scheduler.ts` — pick up `incoming` photos and delete archived originals after the retention window.
- `server/prisma/migrations/20261129120000_gem_photo_archive/migration.sql` — re-runnable archive columns/index for the private original lifecycle.
- `server/src/common/utils/logger.ts`, `server/src/app.ts`, `errorHandler.ts` — redact coordinates/storage keys and log only a safe pathname plus gem id.
- `server/src/common/middleware/rateLimit.ts` — gem-specific 20/day + upload 30/hour limiters keyed by UID.
- `server/src/modules/admin/admin.service.ts`, `admin.schemas.ts`, `admin.controller.ts` — queue includes accuracy, flags, original/adjusted pins, pin-moved distance; decision can clear a flag before XP award.
- `server/src/modules/progress/xp.rules.ts` / `admin.rules.ts` — suppress XP for flagged gems unless cleared.
- `server/src/config/envSchema.ts`, `render.yaml` — new env vars (limits, retention, job config, optional reverse-geocoder template).
- `server/src/modules/users/users.service.ts` — account deletion removes submitted gems, photo rows and storage objects.
- `packages/api-spec/openapi.yaml` — new endpoints, request/response schemas, 409 response.

### Tests & docs
- Flutter: `location_service_test.dart`, `location_onboarding_test.dart`, `gallery_service_test.dart`,
  `location_help_card_test.dart`, `capture_controller_test.dart`, `capture_preview_screen_test.dart`,
  `queue_repository_test.dart`, `sync_service_test.dart`.
- Server: `gems.create.test.ts`, `gems.idempotency.test.ts`, `gems.process.test.ts`,
  `gems.public.test.ts`, `gems.withdraw.test.ts`, `gems.privacy.test.ts`, `admin.review.test.ts`,
  `payments.config.test.ts`, `security.test.ts`.
- `docs/legal/PRIVACY.md`, `docs/STORE_LISTING.md` — precise location, private originals, 30-day archive,
  exact-pin rounding, withdrawal/account deletion and Data safety form wording.

## 5. Phased build order

| Phase | Deliverable | Verify |
|---|---|---|
| 0. Prereqs | Confirm decisions in §3; backup Render DB; create private R2 bucket + token; add env vars | Staging DB accessible; storage credentials present |
| 1. DB + contract | Prisma migration, schema, OpenAPI update | Migration runs on a **copy** of production; `npx prisma generate` and API typecheck pass |
| 2. Backend | Upload slots, idempotent create, mine, rate limits, processing job, admin queue fields, XP rule | Vitest validation/idempotency tests pass; curl replay returns 201 then 409 with same id |
| 3. Flutter foundations | Packages, permissions, Drift DB (WAL), queue repo, providers, token-aware API | `flutter analyze`; drift migration test; queue backoff unit tests |
| 4. Camera + GPS + UI | LocationService, CaptureController, capture/preview/onboarding/my-submissions screens + chips/dialogs | Real phone outdoors: chip green ≤ 15 m; shutter blocked > 30 m; 45 s override capped at 100 m; Send/Save/discard |
| 5. Sync | GemsApi, SyncService, foreground triggers | Online full flow; airplane-mode capture then reconnect; drop after photo 1 of 3 |
| 6. Background | Workmanager registration + isolate builder | One-off after Send; 15-min periodic; app-closed upload on Android |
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
- Keep `eatery` for compatibility; the editor review dialog uses the existing category enum.
- Existing in-process `scheduler.ts` is the agreed job runner; no pg-boss worker was added.
- Pin adjustment is editor-only; the photographer never edits the pin or types details.
- Confirm iOS scope (guide: next-app-open only; Workmanager is Android).

## 8. Definition of done

All 25 guide (3) scenarios pass on a real Android device; migration verified on a restored copy of the
production database; flagged gems render correctly in the editor queue; `flutter analyze`, `flutter test`,
`npm test` and `npm run typecheck` are green (last run: 30 Nov 2026); privacy/Data safety placeholders
filled and text approved before release.
