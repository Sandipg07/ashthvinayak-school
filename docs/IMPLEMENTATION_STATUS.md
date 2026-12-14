# EduNexa Implementation Status

This tracker maps the 30 modules in Deliverable 12 to the current code. A visible screen or sample-data interaction is a prototype, not a completed production module.

## Current delivery gates

| Gate | Status | Evidence / remaining work |
|---|---|---|
| Flutter Web starter | API-connected workspace | A single workspace shell now hosts Overview, Students, Admissions, Attendance, Academics, Fees, Reports, Staff, Library, Transport, Inventory, Visitors, Announcements and Settings screens. Each screen reads and writes the school API when live configuration and an authenticated user are present, and otherwise runs in labeled demo mode. Light and dark themes are available everywhere, chosen from the top bar or Settings → Appearance and remembered per device. |
| Server API | Phase 1 and selected domain foundations | Node.js/TypeScript service with Firebase token verification, membership check, tenant RLS context, Phase 1 workflows and early timetable/exam/LMS/HR/library/transport/inventory/visitor routes; selected Flutter screens are connected. |
| Hosting | Live static deployment | https://ashthvinayak-school.vercel.app serves the `dist/` bundle from the Sandipg07/ashthvinayak-school repository with a single-page fallback and no build step, running in UI preview mode. Linking the repository for automatic deploys on push still needs Vercel's GitHub account to be granted access to that repository. |
| Canonical data store | Schema authored, not provisioned | Three Neon/PostgreSQL migrations and tenant RLS policies are written; no Neon credentials were supplied, so migrations have not been applied. |
| Authentication | Prototype / backend foundation | Firebase client login exists, but user/school writes still use Firestore and the PIN hash is explicitly a placeholder. Firebase Admin verification is scaffolded but has no project credentials. |
| Tenant and role security | Implemented in API scaffold, not verified | API checks membership and sets transaction-local RLS context; runtime DB role, real database policies, and cross-tenant verification are not configured. |
| Persistent module data | Partial end-to-end connection | Student, admission, attendance, fee account/payment, academic, timetable, exam, assignment, staff, library, transport vehicle, inventory, visitor check-in, notice and settings flows call tenant-scoped API routes in live mode. Reports, audit and academic years/classes read from the API. Routes with no read endpoint yet (transport routes, library loans, leave requests, visitor list) start empty in live mode instead of showing sample rows. |
| External integrations | Not started | Provider credentials, sandboxes, official schemas and test environments are not configured. |

## Module tracker

| # | Module | Current status | Production completion evidence |
|---:|---|---|---|
| 01 | School Setup & Configuration | Prototype + API foundation | School profile read plus branch and academic-year create/list routes; initial registration, profile editing, board setup, approval and deeper workflows remain. |
| 02 | Super Admin Management | Not started | Platform-scoped approvals, plans, configuration and audited operations. |
| 03 | User & Access Management | Prototype + API foundation | Verified Firebase identity middleware and membership role check exist; Flutter integration, session policy and recovery remain. |
| 04 | Admission Management | API workflow foundation | Enquiry create/list and guarded review status transitions; documents, payment/confirmation automation, SIS handoff and deeper workflows remain. |
| 05 | Student Information System | API foundation | Student create/list/update with class/branch/status and guardian link routes; full address/identifier/document lifecycle and deeper workflows remain. |
| 06 | Parent & Guardian Management | API foundation | Create/list guardian links per student; verified consent, guardian identity, sibling access and parent portal remain. |
| 07 | Academic Management | Prototype + API foundation | Academic year, class/section and subject create/list/assignment routes; calendar, board templates, curriculum and deeper workflows remain. |
| 08 | Timetable Management | Prototype + API foundation | Period and schedule list/create routes check class, teacher and room clashes in a transaction; substitutions, availability and Flutter workflows remain. |
| 09 | Student Attendance | API workflow foundation | Daily batch marking, leave requests/review and correction request/approval with audit events; alerts, class scoping, summaries and deeper workflows remain. |
| 10 | Staff & HR Management | Prototype + API foundation | Staff directory create/list and leave request creation; attendance, workload, leave approval and lifecycle remain. |
| 11 | Payroll Management | Schema foundation | Salary structures and payroll run/entry tables exist; calculation policy, approval, payslips and payment records remain. |
| 12 | Examination Management | Prototype + API foundation | Exam create/list/status flow, marks batch entry, verification and guarded publication; schedules, grading, report cards and board exports remain. |
| 13 | Fees & Collection Management | API workflow foundation | Fee structures, student accounts and idempotent manual payment records persist; installments, receipts, gateway, refunds and reconciliation remain. |
| 14 | Finance & Accounting | Schema foundation | Accounts, debit/credit entries and reconciliation periods are modeled; balanced journal workflows, controls and exports remain. |
| 15 | Learning Management System | Prototype + API foundation | Class/subject assignments can be created and listed; materials, student submissions, evaluation and progress remain. |
| 16 | Question Bank & Paper Generator | Schema foundation | Question bank, paper templates and exam paper review states are modeled; authoring, generation, moderation and secure export remain. |
| 17 | Library Management | Prototype + API foundation | Book create/list and issue/return transaction routes; reservations, fines, staff workflows and digital library remain. |
| 18 | Transport Management | Prototype + API foundation | Vehicle, route, stop and student assignment create routes; route views, capacity/fee checks and live GPS provider setup remain. |
| 19 | Inventory & Asset Management | Prototype + API foundation | Inventory item create/list and atomic stock movements with nonnegative balance check; suppliers, purchases, approvals and asset assignment remain. |
| 20 | Communication & Notifications | Prototype + API foundation | Draft/scheduled/published in-app notices with audit events; recipient feed, preferences and configured email/SMS/WhatsApp/push delivery remain. |
| 21 | Visitor & Gate Management | Prototype + API foundation | Visitor registration with check-in and guarded check-out; pre-registration, OTP passes and appointment workflows remain. |
| 22 | Document & Certificate Management | Schema foundation | Template and generated-document metadata tables exist; private storage, PDF generation, signing and verification routes remain. |
| 23 | School Website & Public Portal | Schema foundation | Tenant-scoped pages and gallery metadata are modeled; public rendering, news/events CMS and media hosting remain. |
| 24 | Reports & Analytics | Prototype + API foundation | Tenant-scoped overview aggregates for students, admissions, daily attendance and fees; exports and advanced reports remain. |
| 25 | Student Portal | Schema foundation | Student identity mapping/session records are modeled; verified linking and own-record API/UI remain. |
| 26 | Teacher Portal | Schema foundation | Staff identity mapping/session records are modeled; verified linking and classroom-scoped API/UI remain. |
| 27 | Parent Portal | Schema foundation | Guardian portal identity mapping is modeled; verified guardian linking, child scoping and self-service UI remain. |
| 28 | Settings & System Configuration | Prototype + API foundation | Allowlisted school setting keys can be read/updated with audit actor metadata; validation policies and complete categories remain. |
| 29 | Integration Management | Schema foundation | Secret-reference-only provider configuration model exists; configuration APIs, health checks, webhook and retry workers remain. |
| 30 | Audit, Security & Compliance | Prototype + API foundation | Server-side audit events are written for key workflows and tenant-scoped read is available; login/security telemetry, change history and compliance review remain. |

## Workspace screens and tests

The Flutter workspace renders every module from one grouped sidebar. Each screen follows the same pattern: load from the school API when live, otherwise show labeled sample data; write actions call the API in live mode and update the local list in demo mode; every screen ends with a mode note that states what is live and what is illustrative.

| Area | Screens | API routes used in live mode |
|---|---|---|
| Core records | Overview, Students, Admissions, Attendance, Fees | `/students`, `/admissions`, `/attendance`, `/fees` |
| Academics | Subjects, timetable, exams, assignments | `/subjects`, `/timetable/*`, `/exams`, `/assignments` |
| Reporting | Reports | `/reports/overview` |
| People | Staff and leave requests | `/staff`, `/staff/:id/leave-requests` |
| Operations | Library, transport, inventory, visitors | `/library/*`, `/transport/*`, `/inventory/*`, `/visitors`, `/visits/:id/check-out` |
| Engagement | Announcements | `/notifications`, `/notifications/:id/publish` |
| Administration | Academic years, classes, settings, audit | `/academic-years`, `/classes`, `/settings`, `/audit/events` |

Automated checks: `flutter analyze` reports no issues, `flutter test` passes 16 unit and widget tests, and `flutter build web` produces `build/web`. The Playwright suite in `e2e/` runs 8 browser tests against that build: landing page, demo entry, sidebar modules, module search, student grade filter, inventory movement, announcement publish and a phone-size drawer. Start it with `cd e2e && npx playwright test`; see the README for setup.

### Theming

`lib/core/app_theme.dart` defines `AppThemes.light` and `AppThemes.dark`, a `ThemeNotifier` that persists the choice through `shared_preferences`, and the `context.kit*` colour helpers used by every module. The workspace top bar, landing page and sign-in bar carry a sun/moon toggle; Settings → Appearance offers System, Light and Dark. Chart painters and form controls receive their colours from the active theme, so neither mode falls back to hard-coded white surfaces.

## Delivery order

1. API, database schema, tenant membership and server-side authorization.
2. Phase 1: school setup, identity, admission, SIS, guardians, attendance, basic fees, communication foundation, documents, reports and audit.
3. Phase 2: academics, timetable, exams, LMS, question bank and teacher workflows.
4. Phase 3: HR, payroll, accounting, library, transport, inventory and visitor operations.
5. Later modules: public website, student portal, integrations and advanced reporting.

Government integrations, payment collection, messaging delivery, legal compliance, and production readiness require official specifications, credentials, provider sandboxes and accountable review; the application must show these as unconfigured until evidence exists.
