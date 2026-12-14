# Deliverable 12: EduNexa Master Blueprint
## Consolidated Product, Architecture & Delivery Plan

---

## 1. DOCUMENT PURPOSE

This blueprint consolidates the product scope, workflows, architecture, security, integrations, reporting, QA, risk controls, and delivery plan from Deliverables 01-11. It is the navigation and decision baseline for product planning. Detailed requirements remain in the individual deliverables; unresolved or externally dependent items are explicitly identified here.

This document describes a proposed system and roadmap. It does not certify that integrations, security controls, legal compliance, or production readiness have been achieved.

---

## 2. PRODUCT VISION AND BOUNDARIES

EduNexa is a multi-tenant School ERP for Indian schools, initially focused on Maharashtra and supporting CBSE, ICSE/ISC, and Maharashtra State Board workflows. The first release is a responsive English-language web application for school administrators, teachers, students, parents, and platform operators.

### Product outcomes

- A consistent student record across admission, academic, attendance, fee, and parent workflows.
- Role-appropriate tools for daily school operations.
- Tenant isolation and privacy protections designed into data and API access.
- Configurable board and state reporting, with evidence-backed integration maturity.
- A phased rollout that validates the core product with pilot schools before expanding scope.

### Phase 1 exclusions

- Native Android/iOS applications.
- Higher education and university administration.
- Multilingual user interface.
- Unconfirmed direct government APIs or board integrations.

---

## 3. PERSONAS AND ACCESS MODEL

| Persona | Primary needs |
|---|---|
| Platform Super Admin | School approval, plans, platform health, tenant administration, audit |
| School Owner / Administrator | Setup, staff and student operations, fees, configuration |
| Principal | Academic oversight, attendance, results, school reports |
| Accountant | Fee collection, reconciliation, finance reports |
| Admission Officer | Enquiries, applications, review, confirmation |
| Teacher / Class Teacher | Assigned classes, attendance, lessons, homework, marks |
| HR Manager / Staff | Staff records, leave, payroll workflows |
| Librarian / Transport / Inventory / Reception | Scoped operational modules |
| Parent / Guardian | Authorized child information, notices, attendance, fees, homework |
| Student | Own profile, timetable, attendance, results, homework |

Use server-enforced RBAC plus object- and field-level policies. The school/tenant context must be derived from verified identity and membership; a client-supplied school ID alone is not trusted. Class, branch, child, and staff relationships further limit access.

---

## 4. FUNCTIONAL SCOPE: 30 MODULES

| # | Module | Core capability | Phase direction |
|---:|---|---|---|
| 01 | School Setup & Configuration | Registration, campuses, board, affiliation, academic year, branding | Phase 1 |
| 02 | Super Admin Management | Approvals, subscriptions, platform settings, audit | Phase 1 |
| 03 | User & Access Management | Authentication, roles, permissions, sessions | Phase 1 |
| 04 | Admission Management | Enquiry, application, documents, review, confirmation | Phase 1 |
| 05 | Student Information System | Canonical student records and identifiers | Phase 1 |
| 06 | Parent & Guardian Management | Guardian links, siblings, consent, contacts | Phase 1 foundation |
| 07 | Academic Management | Academic years, curriculum, classes, subjects, calendar | Phase 2 |
| 08 | Timetable Management | Class/teacher schedules, rooms, substitutions | Phase 2 |
| 09 | Student Attendance | Daily marking, leave, correction, summaries | Phase 1 |
| 10 | Staff & HR Management | Staff records, attendance, leave, workload | Phase 3 |
| 11 | Payroll Management | Salary structures, payroll runs, payslips | Phase 3 |
| 12 | Examination Management | Schedules, marks, results, report cards | Phase 2 |
| 13 | Fees & Collection Management | Fee structures, installments, ledger, receipts | Phase 1 basic; expand later |
| 14 | Finance & Accounting | Accounts, transactions, reconciliation, exports | Phase 3 |
| 15 | Learning Management System | Lessons, materials, assignments, progress | Phase 2 |
| 16 | Question Bank & Paper Generator | Tagged questions, templates, paper review | Phase 2 |
| 17 | Library Management | Catalog, circulation, fines, digital materials | Phase 3 |
| 18 | Transport Management | Vehicles, routes, allocation, tracking | Phase 3; GPS later |
| 19 | Inventory & Asset Management | Stock, purchasing, suppliers, asset assignment | Phase 3 |
| 20 | Communication & Notifications | Notices, templates, SMS/email/WhatsApp/push | Foundation Phase 1; automate later |
| 21 | Visitor & Gate Management | Visitor logs, gate passes, appointments | Phase 3 |
| 22 | Document & Certificate Management | Templates, document generation, verification | Foundation Phase 1; expand later |
| 23 | School Website & Public Portal | Public pages, admissions, events, gallery | Later phase |
| 24 | Reports & Analytics | Operational, management, finance, compliance reports | Basic Phase 1; advanced later |
| 25 | Student Portal | Student self-service views | Later phase |
| 26 | Teacher Portal | Teacher daily workflows | Phase 1/2 role experience |
| 27 | Parent Portal | Multi-child access, notices, fees, attendance | Phase 1 basic |
| 28 | Settings & System Configuration | School policies, formats, security preferences | Phase 1 foundation |
| 29 | Integration Management | Provider configuration, status, webhooks | Foundation Phase 1 |
| 30 | Audit, Security & Compliance | Activity history, security events, compliance evidence | Phase 1 foundation |

Phase labels are sequencing guidance, not a claim that each module is complete. The detailed workflows and entities are in Deliverable 03; screen specifications are in Deliverable 05.

---

## 5. PRIORITIZED END-TO-END WORKFLOWS

### 5.1 School Provisioning

School owner submits registration → platform validates required details → platform operator reviews and approves/rejects → school tenant and owner membership become active → owner completes setup wizard → school policy and academic year are configured.

### 5.2 Admission to Student Record

Guardian enquiry → application and document upload → review and decision → fee/payment where configured → confirmation → exactly one canonical SIS student record → guardian relationship and consent state are linked → authorized users can access the student by role.

### 5.3 Attendance and Parent Visibility

Authorized teacher selects class/date → marks and submits attendance → corrections follow approval → summaries update → guardian notifications are sent according to school policy and communication preferences.

### 5.4 Fees and Reconciliation

School configures fee heads and assignments → parent or accountant initiates payment → provider event is authenticated and idempotently recorded → balance and receipt update → reconciliation flags discrepancies for review.

### 5.5 Exams and Results

School configures exam and subjects → schedules and hall-ticket details are generated → authorized staff enter and verify marks → results are calculated under configured grading rules → publication triggers permitted portal access and notifications.

### 5.6 Reports and Exports

Authorized user selects report/export → tenant and field permissions are checked → data is generated using a versioned mapping → validation errors are shown → sensitive exports are audited and made available through controlled access.

---

## 6. TARGET ARCHITECTURE

### 6.1 Logical View

```text
Flutter Web Client
        │ HTTPS + Firebase ID token
        ▼
Node.js / TypeScript API
  ├── Authentication token verification
  ├── Tenant membership and RBAC enforcement
  ├── Business workflows and audit events
  ├── Integration adapters / background jobs
  └── Rate limiting, validation, idempotency
        │ transaction-scoped tenant context
        ▼
Neon PostgreSQL (canonical application records, RLS)

Private Object Storage (student/school files)
External providers: payment, email/SMS/WhatsApp, maps, government portals
```

### 6.2 Core Principles

1. Neon PostgreSQL is the canonical store for application records, subject to final architecture approval.
2. Firebase Authentication may provide identity; the API verifies tokens and owns authorization decisions.
3. Use a shared schema with RLS for the initial multi-tenant design, with a documented scaling and migration plan before large-tenant isolation is promised.
4. Client UI visibility is not security. Enforce role, tenant, object, and field rules in the API and database.
5. File storage is private by default, tenant-scoped, and accessed through short-lived authorized links.
6. External integrations use adapters, idempotency, retries, reconciliation, health reporting, and manual fallback where needed.
7. Log security-relevant actions with minimal personal data and controlled retention.

### 6.3 Architecture Reconciliation Required

The starter implementation writes identity and school records to Firestore, while the architecture and development package identify Neon/PostgreSQL as the application database. Deliverable 07 and the security specification also describe Firebase Storage/Auth. Before implementation expands, approve a single source of truth and explicitly decide whether Firestore is removed or retained for a bounded purpose. The PIN implementation and direct client access also require security review before use with real student data.

---

## 7. DATA AND INTEGRATION BOUNDARIES

### 7.1 Core Data Domains

- Tenant and branch: schools, branches, affiliations, settings.
- Identity and access: users, school memberships, roles, permissions, sessions.
- Student and guardian: students, identifiers, addresses, guardians, documents, consent.
- Academics: academic years, classes, sections, subjects, timetables, attendance, exams, results.
- Finance: fee structures, assignments, payments, receipts, accounting entries.
- Operations: HR, payroll, transport, library, inventory, visitors.
- Platform operations: audit, integration configuration, webhooks, reports, subscriptions.

Each tenant-owned record needs an explicit tenant key, lifecycle policy, ownership rules, and tenant-scoped uniqueness constraints. Data dictionary and final ERD are implementation prerequisites.

### 7.2 Integration Maturity

| Integration | Intended use | Current planning status |
|---|---|---|
| Firebase Auth | Identity/token issuance | Proposed; verify end-to-end token and membership design |
| Firebase Storage | Private documents and school media | Proposed; security rules and access pattern require validation |
| Razorpay / HDFC / Paytm | Fee payment and reconciliation | Proposed; provider sandbox and ledger model required |
| Email / SMS / WhatsApp | Transactional notices and alerts | Proposed; consent, preferences, templates, and provider limits required |
| UDISE+ | School/student data reporting | Export workflow pending official schema validation |
| SARAL Maharashtra | State reporting | Direct API unconfirmed; use validated manual/export pathway until access is documented |
| APAAR | Student academic identifier workflow | Authority and supported exchange process require confirmation |
| CBSE / CISCE | Board/exam workflows | Confirm current formats and authorized submission path; do not assume public APIs |
| Maps / GPS / Biometric / RFID | Transport and attendance signals | Later phase; vendor/device security and privacy review required |
| Tally | Accounting export | Later phase; validate mapping and reconciliation |

Do not label an integration “verified” or “implemented” without dated test evidence and an identified environment. See Deliverable 07 for the integration inventory and Deliverable 11 for related risks.

---

## 8. PRIVACY, SECURITY, AND GOVERNANCE

- Define purposes and minimum required data fields before collection.
- Complete a legal-reviewed privacy and consent model for children's data and guardian relationships.
- Use verified tenant membership and least-privilege access; log sensitive access and export actions.
- Protect credentials with provider-managed identity and server-side secret management; never store raw PINs or weak reversible substitutes.
- Encrypt data in transit and at rest using reviewed, managed configurations; document key ownership and recovery.
- Establish retention, deletion, backup, legal hold, incident response, and data-subject request processes.
- Validate rate limiting, file scanning, webhook authenticity, audit immutability, and security monitoring.
- Keep proposed, implemented, and independently verified control states distinct.

Applicable legal requirements, commencement dates, exemptions, and technical verification methods must be confirmed by qualified counsel and the relevant authorities before product compliance claims are made.

---

## 9. QUALITY AND RELEASE APPROACH

Deliverable 09 defines test levels, P0 workflows, security and tenant isolation checks, integration failure tests, performance baselines, accessibility targets, and release gates. No production release should proceed with an unresolved critical cross-tenant issue, unreconciled financial inconsistency, or unreviewed high-severity security defect.

The roadmap's performance and availability targets are provisional until their measurement boundaries and load profiles are approved and demonstrated. Pilot acceptance requires evidence from synthetic-data security tests, representative UAT, operational recovery exercises, and provider sandbox flows.

---

## 10. DELIVERY ROADMAP

The phase structure is aligned to Deliverable 10; durations are planning estimates and should be reset after discovery and pilot feedback.

| Phase | Focus | Exit criteria |
|---|---|---|
| 1: Core foundation | Tenant setup, identity/access, SIS, admission, attendance, basic fees, consent foundation, dashboards, audit | P0 workflows pass; tenant isolation reviewed; payment sandbox reconciliation; restore and incident procedures demonstrated; pilot UAT signed |
| 2: Academic operations | Academics, timetable, exams/results, question bank, LMS | Board-specific requirements confirmed; mark/result flows and templates validated; role-based access accepted |
| 3: Administration & finance | HR/payroll, accounting, library, transport, inventory, visitor operations | Financial calculations and exports reconciled; operational roles and workflows accepted |
| 4: Advanced capabilities | Advanced analytics, communication automation, digital library, GPS, integrations | Privacy/security review complete; data quality and external-provider behavior verified |
| Future / gated | Direct SARAL API, additional government/board APIs, native apps, advanced automation | Official access and specifications obtained; security/privacy review and business case approved |

### Phase 1 scope control

Keep pilot scope narrow: school provisioning, core identity, student and guardian records, admission, attendance, basic fee collection, parent visibility, essential reports, and audit/security controls. Expand only after agreed exit evidence is met.

---

## 11. OPERATING MODEL

Named owners are required for product decisions, platform operations, security incidents, privacy requests, provider escalation, backups, and school support. Before pilot, publish:

- Role and tenant provisioning procedure.
- Support and escalation contacts with service hours.
- Payment discrepancy and refund runbook.
- Data correction and school transfer procedures.
- Backup, restoration, and incident response playbooks.
- Integration outage and manual fallback instructions.
- Release approval and rollback ownership.

---

## 12. SUCCESS MEASURES

Define and baseline each metric before publishing targets. Candidate measures include:

### Product and adoption

- Time to configure a school and complete first student import.
- Completion and error rates for admission, attendance, and fee workflows.
- Weekly active staff and parent users by role and school.
- Pilot satisfaction, support volume, and school retention.

### Service quality

- Availability and latency by API workflow, with p95/p99 boundaries.
- Failed and retried payment/webhook events; reconciliation backlog age.
- Cross-tenant/security test coverage and high-severity defect counts.
- Backup restore success, measured RPO/RTO, and incident response time.

### Business health

- Cost to onboard and support a school.
- Infrastructure and third-party cost per active school/student.
- Revenue, gross margin, churn, and payment success rate.

Targets and definitions must be agreed with Product, Engineering, Operations, and Finance before external commitments.

---

## 13. MASTER OPEN-DECISION LOG

| ID | Decision / dependency | Owner | Required evidence |
|---|---|---|---|
| D01 | Resolve canonical data store and Firestore role | Architect | Approved logical/data architecture and migration path |
| D02 | Approve authentication, tenant membership, and session model | Security / Engineering | Threat review, token validation design, test evidence |
| D03 | Replace or remove the starter PIN design | Security / Product | Reviewed step-up policy and secure implementation |
| D04 | Confirm DPDP and child-data requirements | Legal / Privacy | Dated legal review of rules, consent, retention, and breach processes |
| D05 | Confirm SARAL, APAAR, UDISE+, CBSE, and CISCE access/formats | Integrations | Current official specifications and authorized test path |
| D06 | Finalize ERD, tenant keys, data dictionary, lifecycle | Data Architect | Reviewed schema and migration baseline |
| D07 | Set initial SLOs and performance workload | Product / DevOps | Staging baseline and agreed calculations |
| D08 | Confirm supported browsers, accessibility acceptance, localization plans | Product / UX | Published support matrix and user validation |
| D09 | Confirm payment ledger, refund, and reconciliation states | Finance / Engineering | State model and sandbox evidence |
| D10 | Validate pricing, staffing, and unit economics | Finance / Product | Pilot cost data and sensitivity analysis |

---

## 14. SOURCE DOCUMENT INDEX

| Deliverable | Title | Role in this blueprint |
|---|---|---|
| 01 | Research Scope, Methodology & Evidence Plan | Research boundaries, evidence expectations, open dependencies |
| 02 | Market & Competitor Research | Market context, competitor comparisons, opportunities |
| 03 | Module & Workflow Research | Functional scope, entities, and workflows |
| 04 | Database & API Architecture | Proposed tenant model, data architecture, API conventions |
| 05 | UI/UX & Screens | Navigation, screen inventory, interaction and accessibility targets |
| 06 | Security & Privacy Specification | Proposed security, privacy, retention, and incident controls |
| 07 | Integrations Blueprint | Provider and external-system integration inventory |
| 08 | Reports & Analytics | Report types, dashboards, exports, analytics |
| 09 | Testing & QA Plan | Test approach, acceptance scenarios, release gates |
| 10 | Development Roadmap | Phases, milestones, resourcing, targets |
| 11 | Risks & Recommendations | Prioritized risks, mitigations, decisions required |
| 12 | Master Blueprint | Consolidated product and delivery baseline |

---

## 15. GOVERNANCE AND CHANGE CONTROL

Product owns scope and acceptance criteria; Engineering owns architecture and implementation evidence; Security and Privacy own their reviews; Legal validates legal interpretation; Operations owns readiness and recovery; school representatives validate operational fit. Changes to tenant isolation, sensitive data collection, authentication, payment processing, or external submission paths require review by the relevant owners and updates to the affected deliverables.

Review this blueprint at each phase boundary and after major legal, regulatory, architectural, or provider changes. Keep source claims dated, link evidence to the version being reviewed, and record decisions in the open-decision log.

---

**Date of Report**: 2026-12-13  
**Author**: EduNexa Product & Engineering Teams  
**Version**: 1.0 (Deliverable 12 - Master Blueprint)
