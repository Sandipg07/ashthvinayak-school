# Deliverable 11: Risks & Recommendations
## EduNexa Master PRD v2.0 - Phase 11

---

## 1. PURPOSE

This register consolidates the material product, architecture, security, compliance, integration, delivery, and commercial risks identified across Deliverables 01-10 and the starter code. Ratings are planning estimates and should be reviewed with accountable owners; they are not a substitute for legal advice, threat modeling, or vendor confirmation.

### Rating Scale

- **Likelihood**: Low / Medium / High
- **Impact**: Low / Medium / High / Critical
- **Priority**: P1 requires action before production or pilot exposure; P2 requires resolution before the affected feature is enabled broadly; P3 should be tracked and reviewed.

---

## 2. PRIORITIZED RISK REGISTER

| ID | Risk | Likelihood / Impact | Priority | Recommendation / Mitigation | Owner |
|---|---|---|---|---|---|
| R01 | Cross-tenant data exposure through missing or inconsistent RLS, tenant context, background jobs, or storage paths | Medium / Critical | P1 | Make tenant identity server-derived from verified claims and membership; enforce RLS on every tenant-owned table; set context transactionally; test pooling, exports, caches, and storage paths with hostile cross-tenant fixtures. | Tech Lead / Security |
| R02 | Authentication and data architecture are inconsistent across the documents and starter code | High / High | P1 | Select a single source of truth: Firebase Auth for identity, Neon PostgreSQL for application records, Firebase Storage only for files, and Node.js API as the trusted boundary. Remove or explicitly justify Firestore use and align schema, providers, and deployment. | Architect |
| R03 | Starter PIN hashing is not cryptographic and PIN is stored in a client-accessible Firestore record | High / Critical | P1 | Do not ship the placeholder XOR hash. Prefer a server-side step-up authentication mechanism; if PIN remains, store a salted slow hash server-side, rate-limit attempts, bind verification to session/device policy, audit resets, and never permit client-side writes to credentials. | Security / Engineering |
| R04 | DPDP obligations, rule dates, consent verification methods, retention, penalties, and exemptions may be incorrectly or prematurely represented as verified | Medium / Critical | P1 | Have Indian privacy counsel validate the applicable Act, Rules, commencement notifications, child-consent obligations, exemptions, processor/controller roles, breach process, retention, and verification methods. Keep consent policy configurable and versioned; avoid claims of compliance before review. | Legal / Privacy |
| R05 | Government and board integrations are described with conflicting levels of certainty, including direct APIs that may not be available to third parties | High / High | P1 | Treat each as an export/import adapter until official specifications, access authorization, credentials, and test facilities are obtained. Record source/version, preview mappings, validation errors, manual approval, and submission evidence. | Integrations Lead |
| R06 | Personal data concentration, including child records, identity numbers, documents, health-related fields, and guardian contacts, increases breach and misuse exposure | Medium / Critical | P1 | Apply data minimization, purpose limitation, role and field-level access, encryption/key management, access logging, retention/deletion rules, staff training, and incident response. Collect Aadhaar or other identity data only when a validated lawful purpose and process require it. | Privacy / Security |
| R07 | Multi-tenancy scale thresholds and database-per-tenant migration path are unvalidated; the docs use differing threshold language | Medium / High | P1 | Choose initial workload assumptions, pool and connection strategy, RLS policies, migration mechanics, tenant provisioning, backup/restore, and cost model. Benchmark representative data and traffic before making scale commitments. | Architect / DevOps |
| R08 | Roadmap targets (100K API calls/day, 99.9% uptime, <200 ms p95, 10K concurrent users) lack measurement definitions and evidence | High / High | P1 | Define workload, service boundary, uptime calculation, error budget, payloads, tenant mix, and environment. Establish a measured baseline and set achievable SLOs before external commitments. | Product / DevOps |
| R09 | Payment callback duplication, replay, out-of-order events, mismatched amounts, or reconciliation gaps could create incorrect balances or receipts | Medium / High | P1 | Verify provider signatures; use idempotency keys and immutable transaction records; reconcile against provider status; test refunds, partial payments, and delayed events; alert on unmatched entries. | Finance / Integrations |
| R10 | Direct client access to Firestore or Storage can bypass the intended Node API/Neon authorization model or create divergent records | Medium / High | P1 | Define which services are client-accessible. Keep privileged application writes behind the API; review Firebase rules and custom claims; test that client SDK permissions cannot bypass school-level and role-level controls. | Architect / Security |
| R11 | The sample implementation has correctness and maintainability hazards: generated school ID is not a UUID, school code collisions, non-atomic signup writes, timestamp inconsistency, and incomplete auth-state restoration | High / High | P1 | Replace generated IDs with database UUIDs; make signup provisioning transactional/idempotent; normalize timestamp types; implement auth-state subscription and cleanup; add compensation/retry handling for cross-service creation. | Engineering |
| R12 | Marketing and competitor claims may be inaccurate, stale, or unsupported, including market size, vendor features, pricing, awards, and “production-ready”/compliance wording | Medium / High | P1 | Verify externally before publication, keep dated source evidence, label estimates, and remove absolute claims that cannot be substantiated. Use neutral product capability descriptions until validated. | Product / Marketing |
| R13 | Database schema and module definitions are incomplete or internally inconsistent (for example, `student_id` ownership, guardian relationships, duplicate classes concepts, missing tenant keys) | Medium / High | P1 | Produce reviewed ERD and migration baseline with constraints, foreign keys, tenant-scoped uniqueness, deletion behavior, indexes, and data dictionary. Reconcile deliverables before implementation. | Data Architect |
| R14 | Security design includes aspirational controls marked “implemented” without evidence, creating false assurance | Medium / High | P1 | Distinguish proposed, implemented, and verified controls. Maintain control owners and evidence; remove implementation status claims until verified in deployed environments. | Security Lead |
| R15 | Large, complex scope (30 modules) and optimistic sequencing may delay core workflows and overwhelm pilot users | High / High | P1 | Freeze a thin Phase 1 scope around registration, identity, SIS, admissions, attendance, basic fees, consent, and essential reporting. Use pilot feedback and explicit exit criteria before expanding. | Product Lead |
| R16 | Third-party outages, rate changes, API deprecations, and delivery constraints affect authentication, payments, communications, storage, and maps | Medium / Medium | P2 | Maintain provider abstraction, status monitoring, bounded retries, fallback/manual procedures, cost alerts, and vendor exit/export plans. Avoid claiming SLAs beyond provider contracts. | Integrations / DevOps |
| R17 | Data retention durations and deletion behavior vary across documents and are not grounded in an approved records schedule | Medium / High | P1 | Create a legal-approved data inventory and retention schedule by purpose and record class; reconcile backups, logs, financial records, student records, and consent evidence. Implement tested deletion and legal-hold controls. | Legal / Data Governance |
| R18 | Accessibility, multilingual needs, low-bandwidth usage, and school-specific operational conditions may be underrepresented | Medium / Medium | P2 | Test with teachers, administrators, parents, keyboard and screen-reader users, small screens, low bandwidth, and representative school calendars. Prioritize critical daily flows and localization readiness. | UX / Product |
| R19 | No clear operational ownership for incidents, support, data requests, security alerts, backups, or vendor escalation | Medium / High | P1 | Define on-call ownership, severity matrix, escalation routes, response playbooks, access controls, and rehearsal schedule before pilot onboarding. | Operations Lead |
| R20 | Pricing, staffing, infrastructure, and revenue forecasts are estimates without validated unit economics | Medium / High | P2 | Model per-school onboarding and support cost, storage/egress, messaging and payment charges, taxes, churn, and tier limits. Validate through pilots before publishing pricing or break-even claims. | Finance / Product |

---

## 3. ARCHITECTURE AND PRODUCT RECOMMENDATIONS

### 3.1 Establish a Canonical System Boundary

Adopt and document a consistent responsibility split:

- **Flutter Web**: presentation and client-side input checks; no trusted authorization decisions.
- **Firebase Authentication**: user identity and token issuance, if retained as the approved identity provider.
- **Node.js / TypeScript API**: authorization, tenant resolution, business rules, integration orchestration, and audit events.
- **Neon PostgreSQL**: canonical school, student, financial, academic, and operational records with RLS.
- **Firebase Storage or an approved object store**: private document objects with server-issued, short-lived access and tenant-scoped paths.
- **Firestore**: remove from the canonical data path unless a specific, documented feature justifies it and its consistency/security model is reviewed.

The current starter code writes users and schools to Firestore while the architecture documents specify Neon. Resolve this before expanding implementation.

### 3.2 Resolve Tenant Identity and Authorization

Never trust a school identifier supplied only in a request header. Verify identity tokens on the server, resolve active school membership and role, then establish tenant context for the database transaction. Enforce tenant-scoped uniqueness and authorization for indirect access paths such as search, reports, exports, webhooks, and scheduled jobs.

### 3.3 Minimize Sensitive Data

Collect only fields needed for a defined educational or operational purpose. Store government identifiers separately with restricted access and masking. Avoid keeping raw biometrics; use provider/device identifiers or transient events if the approved use case supports it. Keep file access private by default and log sensitive reads and exports.

### 3.4 Use Explicit Integration Maturity Labels

For every external system, use one of: **Proposed**, **Sandbox-tested**, **Partner-approved**, **Production-verified**, or **Manual export/import**. Government and board connections should remain in the manual/export category until access and conformance are demonstrated.

### 3.5 Deliver in Risk-Ordered Slices

Before pilot: identity lifecycle, school provisioning, tenant-safe SIS, admission-to-student transition, guardian/consent records, attendance, basic fee ledger, secure file access, audit trail, restore drill, and support escalation. Defer direct government APIs, advanced analytics, AI, GPS, and broad hardware integrations until core controls and pilot usage are proven.

---

## 4. DECISIONS REQUIRED BEFORE PILOT

| Decision | Required participants | Exit evidence |
|---|---|---|
| Canonical data store and removal/retention of Firestore | Architect, Engineering, Security | Approved architecture diagram and migration plan |
| PIN versus step-up authentication | Security, Product, Privacy | Threat-reviewed design and implementation evidence |
| DPDP consent and child-data handling policy | Legal, Privacy, Product | Written legal review and versioned consent requirements |
| Tenant membership and RLS model | Architect, Security, Data | Reviewed policies and cross-tenant test results |
| Initial data fields and retention schedule | Product, Legal, School operations | Approved data inventory and retention matrix |
| Payment ledger and reconciliation behavior | Finance, Engineering, Provider | Signed-off event/state model and sandbox evidence |
| Pilot SLOs, supported browsers, and incident coverage | Product, DevOps, Operations | Published support and operational runbook |
| Scope and acceptance criteria for Phase 1 | Product, School representatives | Pilot charter, P0 scenarios, and exit criteria |

---

## 5. TOP RECOMMENDATIONS BY TIMING

### Before implementation expands

1. Reconcile Firebase/Firestore versus Neon/PostgreSQL responsibilities.
2. Replace the placeholder PIN implementation and review all client-side data access.
3. Confirm legal and privacy requirements for children's data, consent, identity collection, retention, and breach handling.
4. Define tenant context and RLS as mandatory API/database contracts.
5. Turn “verified” and “implemented” labels into evidence-backed statuses.

### Before pilot

1. Pass the P0 tests in Deliverable 09, including adversarial cross-tenant tests.
2. Complete restore, payment reconciliation, and incident response exercises.
3. Validate the focused workflow set with representative schools and roles.
4. Remove unsupported compliance, integration, market, and competitor claims from user-facing materials.

### Before broad production rollout

1. Demonstrate load behavior against approved SLOs.
2. Verify operational staffing, escalation, and provider failure procedures.
3. Complete legal/security reviews for the actual deployed data flows.
4. Reassess unit economics and vendor dependencies with pilot data.

---

## 6. REVIEW CADENCE

Review this register monthly during development, at each phase exit, before pilot expansion, and after any S0/S1 incident or material architecture/regulatory change. Each risk owner should record status, evidence, next action, and residual risk. Priority ratings should change only with a written rationale.

---

**Date of Report**: 2026-12-13  
**Author**: EduNexa Product, Engineering & Security Teams  
**Version**: 1.0 (Deliverable 11 - Risks & Recommendations)
