# ASHTHVINAYAK INTERNATIONAL SCHOOL

Flutter Web school management workspace for ASHTHVINAYAK INTERNATIONAL SCHOOL, with the product research and delivery blueprint in `docs/`.

## Project structure

```text
ashthvinayak_international_school/
├── design/landing/          # Static landing concepts retained for reference
├── docs/                     # Deliverables 01–12 and development package
├── lib/
│   ├── app.dart
│   ├── main.dart
│   ├── screens/
│   │   ├── auth/             # Login, signup, PIN setup
│   │   ├── dashboard/        # Workspace shell and grouped navigation
│   │   ├── landing/
│   │   ├── students/         # Student directory
│   │   ├── admissions/       # Admission application queue
│   │   ├── attendance/       # Daily attendance
│   │   ├── academics/        # Subjects, timetable, exams, assignments
│   │   ├── fees/             # Fee accounts and payments
│   │   ├── reports/          # Enrollment, attendance and fee reporting
│   │   ├── staff/            # Staff directory and leave requests
│   │   ├── library/          # Catalogue, issue and return
│   │   ├── transport/        # Fleet, routes, stops, allocation
│   │   ├── inventory/        # Stock register and movements
│   │   ├── visitors/         # Gate log and check-in/out
│   │   ├── communication/    # Announcements and publishing
│   │   └── settings/         # Academic years, classes, settings, audit
│   ├── services/             # Auth service and shared API client
│   ├── core/                 # Firebase config and light/dark theme system
│   └── widgets/              # Shared module UI kit (theme-aware)
├── assets/                   # Images, icons, fonts
├── test/                     # Unit and widget tests
├── api/                      # Node.js API, Neon schema migrations, auth and RLS boundary
│   ├── migrations/
│   └── src/
├── web/                      # Flutter Web entry point and manifest
└── pubspec.yaml
```

## Run locally

1. Install Flutter. For a visual-only preview, skip Firebase setup; the landing page runs with auth actions disabled.
2. Install packages with `flutter pub get`.
3. Run with `flutter run -d chrome`.

## API foundation

The Node.js API is in `api/`. See [API setup](api/README.md) for environment configuration, Neon migration setup, verified Firebase token handling, tenant membership, and available routes. Selected Flutter screens connect when configured; no Firebase or Neon credentials are stored in this workspace.

To enable Firebase auth, provide the web client values when launching, for example `--dart-define=FIREBASE_API_KEY=...`, `--dart-define=FIREBASE_APP_ID=...`, `--dart-define=FIREBASE_MESSAGING_SENDER_ID=...`, and `--dart-define=FIREBASE_PROJECT_ID=...`. Optional auth domain and storage bucket values are also supported. No Firebase project values are included in the repository.

## Connect Flutter screens to the API

Every workspace module uses live API data when Firebase is initialized, a user is signed in, and both `EDUNEXA_API_BASE_URL` and `EDUNEXA_SCHOOL_ID` are supplied. Without those conditions the app stays in its clearly labeled demo mode with local sample records.

1. Configure `api/.env` using [API setup](api/README.md), apply the database migrations, and start the API with `npm run dev` from `api/`.
2. Add the exact Flutter web origin to `CORS_ORIGINS` in `api/.env`. The example below pins Flutter to port `55206`, which is already listed in `.env.example`.
3. Start Flutter with Firebase web settings and the school UUID that is active for the signed-in Firebase user:

```powershell
flutter run -d chrome --web-port=55206 `
  --dart-define=FIREBASE_API_KEY=YOUR_WEB_API_KEY `
  --dart-define=FIREBASE_APP_ID=YOUR_WEB_APP_ID `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=YOUR_SENDER_ID `
  --dart-define=FIREBASE_PROJECT_ID=YOUR_PROJECT_ID `
  --dart-define=EDUNEXA_API_BASE_URL=http://localhost:8080 `
  --dart-define=EDUNEXA_SCHOOL_ID=YOUR_ACTIVE_SCHOOL_UUID
```

The API checks the Firebase ID token and the matching active `school_memberships` row for that school. A school UUID alone does not grant access. Configure a Firebase user, active school membership, database migration, runtime database role and CORS origin before expecting live requests to succeed. Never put Firebase Admin service-account credentials in Flutter defines.

## Current implementation slice

The app includes a responsive landing page, login, school-account signup, first-login PIN setup, and a school-admin workspace with grouped navigation. The workspace covers overview, students, admissions, attendance, academics (subjects, timetable, examinations, assignments), fees, reports, staff and leave requests, library issue and return, transport fleet and routes, inventory stock movements, visitors and the gate log, announcements, and settings with the audit trail. Choose **View demo** on the landing screen to open every module with sample data.

Widget tests cover the shared UI kit, tab switching in Academics, demo stock movements in Inventory, draft and publish flow in Announcements, sidebar and quick-action navigation, and the light/dark theme switch. Run `flutter test` to check them. The Playwright suite in `e2e/` repeats the main journeys in a real browser and adds the landing page, module search, the student grade filter and a phone-size screen.

## Light and dark theme

Every screen supports a light and a dark theme. Light keeps the original brand look (navy ink on a pale canvas with white panels); dark uses a deep navy canvas with lifted panels and light text.

1. The sun/moon button in the landing page, the sign-in bar and the workspace top bar flips between light and dark instantly.
2. **Settings → Appearance** offers System, Light and Dark, so the app can follow the device.
3. The choice is saved in browser storage (`shared_preferences`) and applies to every screen, including dialogs, forms, badges, charts and the demo-mode notes.

Theme tokens live in `lib/core/app_theme.dart` (`AppThemes`, `ThemeNotifier`, `ThemeToggleButton` and the `context.kit*` colour helpers). Module code reads surfaces and text colours from those helpers instead of hard-coded hex values, so a new screen inherits both themes automatically.

## Hosting on Vercel

The live site is **https://ashthvinayak-school.vercel.app** and it runs in UI preview mode, so **View demo** opens the full workspace with sample data. The source lives in [Sandipg07/ashthvinayak-school](https://github.com/Sandipg07/ashthvinayak-school).

The site is served as a static Flutter Web bundle. `flutter build web --release --output dist` writes the bundle to `dist/`, and `vercel.json` tells Vercel to serve that folder with a single-page fallback so every route returns `index.html`. `.vercelignore` keeps the source folders out of the upload, so Vercel does not try to compile `api/src` as serverless functions and `dist/assets` still ships.

1. Build the bundle with `flutter build web --release --output dist`.
2. Commit the refreshed `dist/` folder with the source change and push to `main`.
3. Start a production deployment from the repository (`vercel` CLI, or a Vercel deployment for commit `main`). The production alias above keeps the same URL.

Vercel connects GitHub repositories through the account that owns the Vercel team. That account currently has access to `samarthmultiservices07-star` repositories only, so the project cannot be linked for automatic deploys on push yet. Link it once in **Vercel → Project → Settings → Git** after granting that GitHub account access to `Sandipg07/ashthvinayak-school`, or keep deploying through the CLI. Until then use `cd e2e` and `node live-smoke.mjs https://ashthvinayak-school.vercel.app/ --demo` to check the live site.

The project runs in UI preview mode on Vercel because no Firebase or API values are supplied at build time. Live data stays unavailable until the `--dart-define` values below are added to the Vercel project.

## Tests

```powershell
flutter analyze
flutter test
```

## End-to-end tests (Playwright)

The `e2e/` folder holds a Playwright suite that drives the release web build in the browser. It runs the app in demo mode, so it needs no Firebase or API settings.

1. Install the tools once with `cd e2e` and `npm install`, then `npx playwright install chromium`.
2. Start the suite with `cd e2e` and `npx playwright test`.
3. Read the report with `npx playwright show-report`. Use `npx playwright test --headed` to watch the browser.

`e2e/serve.mjs` serves `build/web` on `http://127.0.0.1:4173` and builds the bundle when it is missing. The config starts this server for you and reuses one that already runs. Run `flutter build web --release` again after you change the app code, because the suite tests the built bundle, not the source files.

Flutter Web paints into a canvas. The suite first activates the hidden `Enable accessibility` button, then finds elements by role and text in the DOM tree that Flutter writes for screen readers. Keep that in mind when you add a step: widgets with a label such as a tooltip or a button text are easy to target, plain canvas pixels are not.

## Important implementation status

The product documents describe Neon PostgreSQL and a Node.js API as the target application data path. The main workspace screens now use that API in configured live mode, while school signup and PIN setup remain on the earlier Firestore starter path. Do not treat signup or PIN setup as production-ready; school membership provisioning and a reviewed server-side authentication design remain required.

See [Deliverable 12](docs/EduNexa_Deliverable_12_Master_Blueprint.md) for the consolidated architecture and [Deliverable 11](docs/EduNexa_Deliverable_11_Risks_Recommendations.md) for open risks.
