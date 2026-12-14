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
│   │   ├── dashboard/
│   │   ├── attendance/       # Daily attendance demo
│   │   ├── admissions/       # Admission application demo
│   │   ├── fees/             # Fee collection demo
│   │   ├── students/         # Student directory demo
│   │   └── landing/
│   └── services/             # Authentication service
├── assets/                   # Images, icons, fonts
├── test/                     # Unit, integration, and security test locations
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

The Students, Admissions, Attendance, Fees, and Overview screens use live API data when Firebase is initialized, a user is signed in, and both `EDUNEXA_API_BASE_URL` and `EDUNEXA_SCHOOL_ID` are supplied. Without those conditions the app stays in its clearly labeled demo mode.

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

The app includes responsive landing, login, school-account signup, first-login PIN setup, a school-admin workspace, a searchable student directory, an admission application queue, daily attendance marking, and fee collection. Choose **View demo** on the landing screen to open with sample data. With live API configuration and a signed-in Firebase account, Overview, Students, Admissions, Attendance, and Fees load and write school data through the API. See [Connect Flutter screens to the API](#connect-flutter-screens-to-the-api).

## Important implementation status

The product documents describe Neon PostgreSQL and a Node.js API as the target application data path. The main workspace screens now use that API in configured live mode, while school signup and PIN setup remain on the earlier Firestore starter path. Do not treat signup or PIN setup as production-ready; school membership provisioning and a reviewed server-side authentication design remain required.

See [Deliverable 12](docs/EduNexa_Deliverable_12_Master_Blueprint.md) for the consolidated architecture and [Deliverable 11](docs/EduNexa_Deliverable_11_Risks_Recommendations.md) for open risks.
