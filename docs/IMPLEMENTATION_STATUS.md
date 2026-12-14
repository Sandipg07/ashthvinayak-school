# EduNexa Implementation Status

This tracker maps the 30 modules in Deliverable 12 to the current code. A visible screen or sample-data interaction is a prototype, not a completed production module.

## Current delivery gates

| Gate | Status | Evidence / remaining work |
|---|---|---|
| Flutter Web starter | API-connected preview | Shared authenticated API client connects Overview, Students, Admissions, Attendance and Fees when live configuration and an authenticated user are present; otherwise the screens remain in labeled demo mode. |
| Server API | Phase 1 and selected domain foundations | Node.js/TypeScript service with Firebase token verification, membership check, tenant RLS context, Phase 1 workflows and early timetable/exam/LMS/HR/library/transport/inventory/visitor routes; selected Flutter screens are connected. |
| Canonical data store | Schema authored, not provisioned | Three Neon/PostgreSQL migrations and tenant RLS policies are written; no Neon credentials were supplied, so migrations have not been applied. |
| Authentication | Prototype / backend foundation | Firebase client login exists, but user/school writes still use Firestore and the PIN hash is explicitly a placeholder. Firebase Admin verification is scaffolded but has no project credentials. |
| Tenant and role security | Implemented in API scaffold, not verified | API checks membership and sets transaction-local RLS context; runtime DB role, real database policies, and cross-tenant verification are not configured. |
| Persistent module data | Partial end-to-end connection | Student, admission, attendance, fee account/payment, and overview screens call tenant-scoped API routes in live mode; guardian linking is used when creating students. Other modules and demo fallback remain local. |
| External integrations | Not started | Provider credentials, sandboxes, official schemas and test environments are not configured. |

## Module tracker

| # | Module | Current status | Production completion evidence |
|---:|---|---|---|
| 01 | School Setup & Configuration | API foundation | School profile read plus branch and academic-year create/list routes; initial registration, profile editing, board setup, approval and Flutter integration remain. |
| 02 | Super Admin Management | Not started | Platform-scoped approvals, plans, configuration and audited operations. |
| 03 | User & Access Management | Prototype + API foundation | Verified Firebase identity middleware and membership role check exist; Flutter integration, session policy and recovery remain. |
| 04 | Admission Management | API workflow foundation | Enquiry create/list and guarded review status transitions; documents, payment/confirmation automation, SIS handoff and Flutter integration remain. |
| 05 | Student Information System | API foundation | Student create/list/update with class/branch/status and guardian link routes; full address/identifier/document lifecycle and Flutter integration remain. |
| 06 | Parent & Guardian Management | API foundation | Create/list guardian links per student; verified consent, guardian identity, sibling access and parent portal remain. |
| 07 | Academic Management | API foundation | Academic year, class/section and subject create/list/assignment routes; calendar, board templates, curriculum and Flutter integration remain. |
| 08 | Timetable Management | API foundation | Period and schedule list/create routes check class, teacher and room clashes in a transaction; substitutions, availability and Flutter workflows remain. |
| 09 | Student Attendance | API workflow foundation | Daily batch marking, leave requests/review and correction request/approval with audit events; alerts, class scoping, summaries and Flutter integration remain. |
| 10 | Staff & HR Management | API foundation | Staff directory create/list and leave request creation; attendance, workload, leave approval and lifecycle remain. |
| 11 | Payroll Management | Schema foundation | Salary structures and payroll run/entry tables exist; calculation policy, approval, payslips and payment records remain. |
| 12 | Examination Management | API foundation | Exam create/list/status flow, marks batch entry, verification and guarded publication; schedules, grading, report cards and board exports remain. |
| 13 | Fees & Collection Management | API workflow foundation | Fee structures, student accounts and idempotent manual payment records persist; installments, receipts, gateway, refunds and reconciliation remain. |
| 14 | Finance & Accounting | Schema foundation | Accounts, debit/credit entries and reconciliation periods are modeled; balanced journal workflows, controls and exports remain. |
| 15 | Learning Management System | API foundation | Class/subject assignments can be created and listed; materials, student submissions, evaluation and progress remain. |
| 16 | Question Bank & Paper Generator | Schema foundation | Question bank, paper templates and exam paper review states are modeled; authoring, generation, moderation and secure export remain. |
| 17 | Library Management | API foundation | Book create/list and issue/return transaction routes; reservations, fines, staff workflows and digital library remain. |
| 18 | Transport Management | API foundation | Vehicle, route, stop and student assignment create routes; route views, capacity/fee checks and live GPS provider setup remain. |
| 19 | Inventory & Asset Management | API foundation | Inventory item create/list and atomic stock movements with nonnegative balance check; suppliers, purchases, approvals and asset assignment remain. |
| 20 | Communication & Notifications | API foundation | Draft/scheduled/published in-app notices with audit events; recipient feed, preferences and configured email/SMS/WhatsApp/push delivery remain. |
| 21 | Visitor & Gate Management | API foundation | Visitor registration with check-in and guarded check-out; pre-registration, OTP passes and appointment workflows remain. |
| 22 | Document & Certificate Management | Schema foundation | Template and generated-document metadata tables exist; private storage, PDF generation, signing and verification routes remain. |
| 23 | School Website & Public Portal | Schema foundation | Tenant-scoped pages and gallery metadata are modeled; public rendering, news/events CMS and media hosting remain. |
| 24 | Reports & Analytics | API foundation | Tenant-scoped overview aggregates for students, admissions, daily attendance and fees; exports and advanced reports remain. |
| 25 | Student Portal | Schema foundation | Student identity mapping/session records are modeled; verified linking and own-record API/UI remain. |
| 26 | Teacher Portal | Schema foundation | Staff identity mapping/session records are modeled; verified linking and classroom-scoped API/UI remain. |
| 27 | Parent Portal | Schema foundation | Guardian portal identity mapping is modeled; verified guardian linking, child scoping and self-service UI remain. |
| 28 | Settings & System Configuration | API foundation | Allowlisted school setting keys can be read/updated with audit actor metadata; validation policies and complete categories remain. |
| 29 | Integration Management | Schema foundation | Secret-reference-only provider configuration model exists; configuration APIs, health checks, webhook and retry workers remain. |
| 30 | Audit, Security & Compliance | API foundation | Server-side audit events are written for key workflows and tenant-scoped read is available; login/security telemetry, change history and compliance review remain. |

## Delivery order

1. API, database schema, tenant membership and server-side authorization.
2. Phase 1: school setup, identity, admission, SIS, guardians, attendance, basic fees, communication foundation, documents, reports and audit.
3. Phase 2: academics, timetable, exams, LMS, question bank and teacher workflows.
4. Phase 3: HR, payroll, accounting, library, transport, inventory and visitor operations.
5. Later modules: public website, student portal, integrations and advanced reporting.

Government integrations, payment collection, messaging delivery, legal compliance, and production readiness require official specifications, credentials, provider sandboxes and accountable review; the application must show these as unconfigured until evidence exists.
