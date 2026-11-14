# Release checklist

Use for every private-beta and public release. Tick items in the release PR.

## 1. Pre-flight (1 week before)

- [ ] `flutter analyze` clean
- [ ] `flutter test` green
- [ ] `npm test` and `npm run typecheck` green in `server/`
- [ ] `npm audit` reviewed; no unpatched critical/high issues
- [ ] Version bumped in `pubspec.yaml` (`version: x.y.z+N`)
- [ ] `CHANGELOG` / release notes drafted
- [ ] Terms, privacy and refund policy reviewed (see `docs/legal/`)
- [ ] Store listing text, screenshots and data-safety answers updated
- [ ] Android application id is final (currently `com.example.nepal_heritage` —
      change before the first Play upload, then never again)

## 2. Database and API

- [ ] Backup taken and verified (`docs/BACKUP_RESTORE.md`)
- [ ] Migration reviewed; it is backward-compatible with the previous app release
- [ ] `npx prisma migrate deploy` (not `migrate dev`) runs in staging first
- [ ] `npm run db:seed` only on a fresh environment, never over production data
- [ ] Production env passes startup validation:
      `NODE_ENV=production`, HTTPS `PUBLIC_API_URL` and `CORS_ORIGINS`,
      `QR_HMAC_SECRET` ≥ 32 chars, live gateway credentials if
      `PAYMENTS_MODE=live`
- [ ] Firebase service account present and not committed
- [ ] `GET /api/v1/health` returns `ok` after deploy
- [ ] Smoke test: sign in, list sites, create a mock booking, pay (mock or
      sandbox), open ticket, scan it as an operator, refund as an admin
- [ ] Audit log row exists for each operator/admin smoke action

## 3. Android release build

One-time signing setup:

```bash
keytool -genkeypair -v \
  -keystore android/upload-keystore.jks \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -alias nepal-heritage
```

Copy `android/key.properties.example` to `android/key.properties`, fill in the
passwords, and keep both the keystore and the properties file out of git. Store a
copy of the keystore and passwords in the team password manager.

Build:

```bash
flutter clean
flutter pub get
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/symbols/android
```

- [ ] `android/key.properties` existed during the build (Gradle logs a warning if not)
- [ ] Build ran without Kotlin incremental cache errors (this repo sets
      `kotlin.incremental=false` because the pub cache and project are on
      different Windows drives)
- [ ] `build/symbols/android` archived somewhere private for crash symbolication
- [ ] AAB installed from an internal track and smoke-tested on a real device
- [ ] App launches with Nepali locale and large text (200%) without clipping
- [ ] Camera permission prompt and QR scan work on a physical device
- [ ] Play Console data safety form matches what the app actually sends

## 4. iOS release build (when applicable)

```bash
flutter build ipa --release \
  --obfuscate \
  --split-debug-info=build/symbols/ios
```

- [ ] Bundle id, signing team and provisioning profile set in Xcode
- [ ] `GoogleService-Info.plist` added locally, not committed if the project
      treats it as a secret
- [ ] TestFlight build passes the same smoke test

## 5. Web / admin console

- [ ] `flutter build web --release` succeeds
- [ ] Admin console blocks non-admin users after sign-in (server + redirect)
- [ ] Deep links work behind the host's SPA fallback

## 6. Accessibility and device testing

- [ ] TalkBack/VoiceOver reads the primary flows (sign in, booking, ticket, scan)
- [ ] Text scale 200%: no clipped buttons or overlapping text
- [ ] All tappable controls are at least 48×48 dp
- [ ] Colour contrast meets WCAG AA for body and label text
- [ ] Dark mode is intentionally unsupported or tested (currently light only)
- [ ] Low-end Android device (2 GB RAM) completes a booking without OOM

## 7. Rollout

- [ ] API deployed before the app release
- [ ] Play staged rollout 10% → 50% → 100%, watching crash-free rate
- [ ] `/api/v1/health`, error rate and payment success rate watched for 1 h
- [ ] Canary checks pass (create booking, scan ticket, admin summary)
- [ ] Rollback plan known: previous API image + halt Play rollout
- [ ] Release notes posted and support channel staffed

## 8. After release

- [ ] Crash-free sessions ≥ 99.5% for 24 h
- [ ] No spike in `PAYMENT_FAILED`, `RATE_LIMITED` or 5xx logs
- [ ] Gateway settlement matches successful payments
- [ ] Symbols uploaded to the crash reporter
- [ ] Retro notes added to `docs/`
