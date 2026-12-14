# EduNexa API

This Node.js/TypeScript API is the server boundary for the Flutter client. It verifies Firebase ID tokens, checks school membership, applies tenant context inside a PostgreSQL transaction, and exposes early Phase 1 endpoints for students, admissions, guardians, attendance, and basic fee collection.

## Local setup

1. Install Node.js 22 or later.
2. Run `npm install` in `api/`.
3. Copy `.env.example` to `.env` and fill the Firebase project, database URLs, and allowed Flutter web origin.
4. Apply the schema with `npm run migrate`.
5. Start the API with `npm run dev`.

The API starts without credentials so the liveness endpoint remains available. Readiness and authenticated routes return a configuration error until the database and Firebase project are configured.

## Database credentials

- `MIGRATION_DATABASE_URL` is an owner/migrator credential used only to apply schema changes.
- `DATABASE_URL` is the API runtime credential. Give it only the necessary table privileges; it must not be a superuser or have `BYPASSRLS`. Do not run the API with the migration role.
- Use the pooled Neon connection string for the long-running API. Configure `sslmode=require`.

RLS is enabled and forced on tenant tables. The API sets `app.current_school_id` with PostgreSQL `set_config(..., true)` after beginning each tenant transaction, so the setting resets when that transaction ends. Membership lookup is restricted to the verified Firebase UID and the selected school ID. The `X-School-ID` header only selects a membership; it does not grant access by itself.

## Firebase credentials

For local development, use Application Default Credentials or set `FIREBASE_SERVICE_ACCOUNT_BASE64` to a base64-encoded service-account JSON value and `FIREBASE_PROJECT_ID` to the matching project. Never commit service-account credentials or put them in Flutter `--dart-define` values.

## Current routes

- `GET /health/live` — process liveness.
- `GET /health/ready` — database readiness.
- `GET /api/v1/me` — authenticated identity and active school membership.
- `GET /api/v1/school` — current school profile.
- `GET/POST /api/v1/branches` — list and create school branches.
- `GET/POST /api/v1/academic-years` — list and create academic years.
- `GET/POST /api/v1/classes` — list and create class/section records.
- `GET /api/v1/students` — tenant-scoped student list/search.
- `POST /api/v1/students` — create a student; school owner/admin or principal only.
- `GET /api/v1/admissions` — tenant-scoped application queue.
- `POST /api/v1/admissions` — create an admission application.
- `PATCH /api/v1/admissions/:admissionId/status` — advance/reject an application through validated review transitions.
- `PATCH /api/v1/students/:studentId` — update class, branch or student lifecycle status.
- `GET /api/v1/students/:studentId/guardians` and `POST /api/v1/students/:studentId/guardians` — read and link guardian records; consent remains pending until a verified workflow exists.
- `GET /api/v1/attendance?date=YYYY-MM-DD` and `PUT /api/v1/attendance` — read daily attendance and batch mark/upsert records.
- `GET/POST /api/v1/fees/structures` — list or create basic fee structures.
- `POST /api/v1/fees/accounts` and `GET /api/v1/fees/accounts?studentId=<uuid>` — assign and list student fee accounts.
- `POST /api/v1/fees/accounts/:accountId/payments` — record an idempotent manual payment (cash, bank transfer, UPI, or card). This does not charge a payment method or call a provider.
- `POST /api/v1/students/:studentId/leave-requests`, `GET /api/v1/leave-requests`, `PATCH /api/v1/leave-requests/:leaveRequestId` — submit and review student leave.
- `POST/GET /api/v1/attendance/corrections`, `PATCH /api/v1/attendance/corrections/:correctionId` — request, review and apply attendance corrections.
- `GET/POST /api/v1/notifications`, `POST /api/v1/notifications/:notificationId/publish` — manage in-app notice records; publish does not send external messages.
- `GET /api/v1/settings`, `PUT /api/v1/settings/:key` — access an allowlist of school configuration settings.
- `GET /api/v1/reports/overview` — tenant-scoped student, admission, today-attendance and fee aggregates.
- `GET /api/v1/audit/events` — read recent tenant audit events.
- `GET/POST /api/v1/subjects`, `POST /api/v1/classes/:classId/subjects` — create/list subjects and assign them to classes.
- `GET/POST /api/v1/timetable/periods`, `GET/POST /api/v1/timetable` — manage periods and class schedules with class/teacher/room conflict checks.
- `GET/POST /api/v1/exams`, `PATCH /api/v1/exams/:examId/status` — create exams and advance exam lifecycle.
- `PUT/GET /api/v1/exams/:examId/results`, `POST /api/v1/exams/:examId/verify-results` — enter, verify and read marks; publication is blocked until saved marks are verified.
- `GET/POST /api/v1/assignments` — create and list class assignments.
- `GET/POST /api/v1/staff`, `GET/POST /api/v1/staff/leave-requests` and `POST /api/v1/staff/:staffId/leave-requests` — staff directory and leave requests. The list route accepts `?status=pending|approved|rejected|cancelled|all`.
- `GET/POST /api/v1/library/books`, `GET/POST /api/v1/library/loans`, `POST /api/v1/library/loans/:loanId/return` — catalog and circulation. The loan list accepts `?status=active|returned|all` and returns the book title, the borrower name and an overdue flag.
- `GET/POST /api/v1/transport/vehicles`, `GET/POST /api/v1/transport/routes`, `POST /api/v1/transport/routes/:routeId/stops`, `GET/POST /api/v1/transport/assignments` — transport setup, stops and student allocation. The route list returns each route with its vehicle and ordered stops.
- `GET/POST /api/v1/inventory/items`, `POST /api/v1/inventory/items/:itemId/stock-transactions` — inventory and stock ledger basics.
- `GET/POST /api/v1/visitors`, `POST /api/v1/visits/:visitId/check-out` — visitor gate log. The list accepts `?status=open|closed|all` and returns the visitor, host, purpose and check-in/out times.

Authenticated API requests require `Authorization: Bearer <Firebase ID token>` and `X-School-ID: <UUID>`. The API verifies both identity and active membership server-side.

For Flutter Web, include the exact web origin in `CORS_ORIGINS`. The client reads `EDUNEXA_API_BASE_URL` and `EDUNEXA_SCHOOL_ID` from Flutter `--dart-define` values and gets a fresh Firebase ID token for each request. See the root README for a full local run command.

Migrations `0002_remaining_domains.sql` and `0003_extended_domains.sql` add tenant-isolated schema foundations across the remaining timetable, exams, LMS, HR/payroll, accounting, question bank, library, transport, inventory, visitor, public site, portal, documents, settings, integrations, reports and security domains. These schemas do not mean those modules are complete: module-specific APIs and workflows, Flutter integration, fee installments/receipts, provider processing/webhooks, private file storage, deployment secrets, production rate limits, penetration testing, and security review remain outstanding.
