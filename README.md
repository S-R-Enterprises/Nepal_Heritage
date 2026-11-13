# Nepal Heritage

A Flutter app for discovering Nepal's heritage sites, festivals, treks, and
locally submitted hidden gems. The app is backed by a Node/Express + Prisma +
MySQL API in `server/` and uses Firebase Authentication.

## Requirements

- Flutter 3.47+ / Dart 3.13+
- Node.js 20+
- MySQL 8+
- A Firebase project with Email/Password and Google sign-in enabled

## Backend setup

1. Create the database and a MySQL user:

   ```sql
   CREATE DATABASE nepal_heritage CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   CREATE USER 'nepal'@'localhost' IDENTIFIED BY 'change-me';
   GRANT ALL PRIVILEGES ON nepal_heritage.* TO 'nepal'@'localhost';
   FLUSH PRIVILEGES;
   ```

2. Copy `server/.env.example` to `server/.env` and fill in `DATABASE_URL`,
   `FIREBASE_PROJECT_ID`, `FIREBASE_CLIENT_EMAIL`, and `FIREBASE_PRIVATE_KEY`.
   Set the `STORAGE_*` values if photo uploads should work.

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

4. Seed data is for development/staging only. `SAMPLE_PHOTOS=true` can attach
   sample image URLs; production seed runs are blocked.

## Firebase setup

1. Create a Firebase project and register the Android app
   `com.example.nepal_heritage` plus a web app if needed.
2. Place `google-services.json` in `android/app/`.
3. Add the Firebase service account credentials to `server/.env`.
4. Google sign-in needs a web/server client ID:

   ```powershell
   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=... --dart-define=GOOGLE_WEB_CLIENT_ID=...
   ```

   For Android Google sign-in also add the app's SHA-1/SHA-256 fingerprints in
   Firebase. Until Firebase is configured, the app shows a developer setup
   screen instead of crashing.

## Running the app

The app automatically uses:

- Android: `http://10.0.2.2:8080/api/v1` (emulator loopback)
- Web/desktop: `http://localhost:8080/api/v1`

Override the URL when using a physical device or a hosted API:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080/api/v1
```

Debug builds allow cleartext HTTP for local development. Release builds must
use HTTPS.

If Google Fonts cannot be downloaded at runtime, bundle the font assets or
pre-cache them; the app otherwise falls back to the platform font.

## Project layout

```text
lib/
  core/        theme, config, networking, storage, shared widgets, router
  features/    auth, onboarding, home, sites, treks, events, gems, tickets,
               progress, search, profile, shell, splash, setup
  l10n/        English/Nepali ARB files plus generated localizations
server/
  prisma/      schema, migrations, seed
  src/         config, middleware, modules, utilities
```

The five main tabs are Home, Gems, Festivals, Tickets, and Profile. The Tickets
tab currently shows real ticket prices from `/sites/{id}/ticket-types` through
the site detail screen; booking checkout and QR ticket issuance are not yet
implemented in the API.

## Checks

```powershell
flutter analyze
flutter test
flutter build web --release

cd server
npx tsc --noEmit
```

## Localization

Add user-facing strings to both `lib/l10n/app_en.arb` and
`lib/l10n/app_ne.arb`, then run `flutter gen-l10n`. Content localization is
selected by the API using the `Accept-Language` header.
