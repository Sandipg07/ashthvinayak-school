# Deliverable 09: Testing & Quality Assurance Plan
## EduNexa Master PRD v2.0 - Phase 9

---

## 1. PURPOSE AND QUALITY GOALS

This plan defines how EduNexa will verify product behavior, tenant isolation, privacy controls, integrations, accessibility, and release readiness. It covers the Flutter Web client, Node.js API, Neon PostgreSQL database, Firebase authentication and file storage, and connected services described in the project blueprint.

Quality goals:

- Protect student, guardian, staff, and financial records across school tenants.
- Verify critical school workflows end to end, including admissions, SIS, attendance, exams, fees, and parent access.
- Catch regressions early with repeatable automated checks and release gates.
- Confirm that exports and integrations fail safely and can be reconciled.
- Test usability across supported screen sizes, roles, and assistive technologies.

Testing establishes product behavior. It does not by itself establish legal compliance or certify a government integration; those require review by the appropriate legal, security, and government stakeholders.

---

## 2. SCOPE

### 2.1 In Scope

1. Flutter Web user interface and responsive layouts.
2. Authentication, session handling, role and permission checks.
3. Tenant context propagation and PostgreSQL Row-Level Security (RLS).
4. School setup, admissions, SIS, guardian consent, attendance, exams, fees, and reporting workflows.
5. API contracts, input validation, error handling, pagination, rate limits, and idempotency.
6. Payment, email, SMS, WhatsApp, storage, and government data export adapters.
7. Audit logging, backup and restore procedures, data retention jobs, and security monitoring.
8. Accessibility and supported browser/device behavior.

### 2.2 Out of Scope for Initial Release

- Native Android and iOS application acceptance, beyond API compatibility checks.
- Direct SARAL, APAAR, CBSE, or CISCE API certification until official access, specifications, and test environments are confirmed.
- Formal legal certification of DPDP Act or other regulatory compliance.
- Performance targets that have not been approved and provisioned in a representative environment.

---

## 3. TEST LEVELS AND METHODS

| Level | Purpose | Examples | Owner |
|---|---|---|---|
| Static analysis | Find code, dependency, formatting, and type issues early | Dart analyzer, TypeScript lint/type checks, dependency scanning | Engineering |
| Unit | Verify isolated business rules | PIN policy, fee calculation, grade calculation, validators | Engineering |
| Component | Verify UI, service, and API components with controlled dependencies | Forms, permission guards, repository methods | Engineering |
| Contract | Keep clients and services aligned | OpenAPI schema, webhook signature, export schema | Engineering / Integrations |
| Integration | Verify real component boundaries | Firebase token validation, Neon transactions, storage authorization | Engineering |
| System / E2E | Verify complete user journeys | Admission through SIS creation, payment through receipt | QA / Product |
| Security | Verify identity, permissions, isolation, and abuse controls | Tenant escape attempts, IDOR, session revocation | Security |
| Performance | Confirm capacity and latency under modeled load | Concurrent attendance entry, report generation | Engineering / DevOps |
| Accessibility | Verify WCAG 2.1 AA implementation targets | Keyboard, focus, semantics, contrast, zoom | QA / Design |
| UAT | Confirm workflows meet school operating needs | Pilot-school role-based scenarios | Product / School representatives |

Use deterministic test fixtures and isolated test tenants. Tests involving external providers should use sandbox accounts or controlled fakes; never use live student data.

---

## 4. PRIORITY WORKFLOWS AND ACCEPTANCE SCENARIOS

| Priority | Workflow | Minimum acceptance evidence |
|---|---|---|
| P0 | School registration and approval | Valid request is recorded once; approval state and audit trail are consistent; rejected or pending schools cannot use protected school features. |
| P0 | Sign-in, sign-out, recovery, and session expiry | Valid users authenticate; invalid/locked users receive safe errors; sign-out and expiry revoke access; user state follows Firebase auth state. |
| P0 | Tenant isolation | A user from School A cannot read, write, enumerate, export, or infer School B records through API, database, search, cache, or file paths. |
| P0 | Role and class authorization | Each role can perform only assigned actions and sees only authorized students, classes, and fields. Denied actions are logged without leaking record contents. |
| P0 | Admission to SIS | Approved application creates exactly one student record and required links; retries are idempotent; rejected applications do not create active SIS records. |
| P0 | Guardian consent | Consent state records subject, guardian, method, timestamp, policy/version, verification evidence reference, and revocation; processing gates honor pending/revoked state where required by policy. |
| P0 | Fee payment and receipt | Successful provider callback is signature-verified and idempotent; amount and currency match; receipt is issued once; failed, duplicate, delayed, or refunded events reconcile correctly. |
| P0 | Student attendance | Authorized marking saves correct date/class/student status; duplicate submission is handled; correction follows approval; parent visibility respects policy. |
| P1 | Exam marks and result publication | Only authorized staff enter/approve marks; grade calculations match configured rules; unpublished results remain private; publication and notification are auditable. |
| P1 | Government/compliance exports | Output matches the approved schema and mapping; invalid rows are reported; preview/approval and download are permission checked; export version is recorded. |
| P1 | Reports and analytics | Filters, totals, timezone boundaries, and role masking are correct; large reports do not block routine operations. |
| P1 | Documents and certificates | File type, size, malware scanning, access rules, expiry, and QR verification work as specified. |

P0 scenarios block a production release unless a documented exception is approved by the release owner and security lead.

---

## 5. SECURITY, PRIVACY, AND TENANT ISOLATION TESTS

### 5.1 Identity and Authorization

- Test unauthenticated, expired-token, revoked-token, disabled-user, and locked-user requests.
- Test every protected API with missing, malformed, stale, and mismatched tenant context.
- Verify permissions server-side; hiding a UI control is not sufficient authorization.
- Test object-level and field-level access for student identifiers, contact details, documents, financial information, and consent records.
- Test privilege changes, role removal, school deactivation, and session revocation during active sessions.

### 5.2 RLS and Cross-Tenant Isolation

- Run positive and negative tests for every tenant-owned table and view.
- Verify connection-pool reuse cannot retain a previous request's tenant context; set and clear context transactionally.
- Test tenant context spoofing through request headers and JWT claims.
- Test background jobs, analytics, exports, search indexes, caches, and storage paths for tenant scoping.
- Include adversarial identifiers (valid IDs belonging to another tenant) in API and UI tests.

### 5.3 Privacy and Data Lifecycle

- Verify consent capture, access, revocation, and audit evidence.
- Verify retention and deletion jobs against policy, with legal holds and documented exceptions.
- Verify exports, backups, logs, and support tooling do not expose unnecessary personal data.
- Verify sensitive fields are masked in screens, logs, and reports according to role policy.
- Use synthetic or anonymized data in non-production environments.

### 5.4 Application Security

- Cover injection, cross-site scripting, CSRF where applicable, unsafe file uploads, SSRF, IDOR, rate-limit bypass, and secrets exposure.
- Validate webhook signatures and reject replayed or malformed events.
- Check security headers, TLS configuration, dependency vulnerabilities, and secret scanning as part of release review.

---

## 6. INTEGRATION AND FAILURE TESTING

| Integration | Test cases |
|---|---|
| Firebase Auth | Token signature/issuer/audience validation; disabled accounts; verification state; provider outage; refresh and revocation behavior. |
| Firebase Storage | Tenant- and role-scoped upload/download; oversized, unsupported, and malicious files; expired links; deletion and backup behavior. |
| Payment gateways | Valid/invalid signatures; duplicate, late, out-of-order, failed, refund, partial payment, and timeout callbacks; reconciliation against provider status. |
| SMS / WhatsApp / Email | Template validation; opt-out and preference handling; provider throttling; delivery failures; retry limits; no duplicate sends on retry. |
| UDISE+ / SARAL / APAAR / boards | Validate only against confirmed schemas and access paths; round-trip sample fixtures; detect unmapped fields; preserve manual review and upload evidence where integration is file-based. |
| Maps / GPS / hardware | Invalid coordinates, stale device events, lost connectivity, clock skew, duplicate scans, and device re-registration. |

All retryable operations must define idempotency behavior, bounded retries, dead-letter or manual recovery paths, and operator-visible status. A provider outage must not silently mark a payment, consent, message, or government export as complete.

---

## 7. PERFORMANCE, RELIABILITY, AND ACCESSIBILITY

### 7.1 Performance

The roadmap proposes 100,000 API calls/day, 99.9% uptime, and <200 ms API response time at the 95th percentile. Before treating these as release gates, define the measurement boundary, workload mix, payload sizes, tenant distribution, data volumes, and infrastructure profile.

Once baselined, test:

- Normal, peak, and burst traffic across representative school sizes.
- Concurrent attendance entry and fee collection.
- Large student searches, exports, dashboards, and report generation.
- Database connection pool saturation, RLS overhead, slow queries, and partition maintenance.
- Recovery from provider latency, database failover, and worker restarts.

Record p50/p95/p99 latency, throughput, error rate, queue delay, database utilization, and cost per workload. Establish numerical release thresholds after baseline results are reviewed.

### 7.2 Reliability and Recovery

- Exercise backup restoration in a non-production environment at least monthly before launch and after material backup changes.
- Verify RPO/RTO targets with timed restore drills; current architecture documents propose targets but do not provide measured evidence.
- Test graceful degradation, durable queues, retries, and reconciliation after service interruption.
- Confirm monitoring alerts reach an owned channel and include actionable context without exposing PII.

### 7.3 Accessibility and Compatibility

- Target WCAG 2.1 AA for critical workflows: keyboard operation, visible focus, semantic names, contrast, error announcement, and zoom/reflow.
- Verify mobile, tablet, and desktop breakpoints in the UI specification.
- Maintain a supported browser matrix and test current stable releases plus the previous supported release, as selected by product.
- Check date/time display and export boundaries for the configured school timezone.

---

## 8. ENVIRONMENTS, TEST DATA, AND DEFECT MANAGEMENT

### 8.1 Environments

| Environment | Purpose | Data policy |
|---|---|---|
| Local | Developer feedback and unit/component checks | Synthetic fixtures only |
| CI | Repeatable automated checks per change | Ephemeral synthetic tenants |
| Staging | Integrated regression, UAT, load/security rehearsal | Synthetic or irreversibly anonymized data; sandbox providers |
| Production | Live service | Real data; no exploratory testing without an approved operational procedure |

### 8.2 Test Data

Create fixtures for multiple schools, branches, boards, academic years, roles, siblings, consent states, payment outcomes, and large rosters. Include boundary values, Unicode names, missing optional values, duplicate submissions, timezone edges, and records outside a user's scope.

Never copy production student records into test environments. Masking must be validated before any approved production-derived dataset is used.

### 8.3 Defect Severity

| Severity | Definition | Release treatment |
|---|---|---|
| S0 Critical | Cross-tenant exposure, unauthorized access to sensitive data, data corruption, or unrecoverable financial inconsistency | Stop release; immediate incident process if live |
| S1 High | Core workflow blocked, material privacy/security weakness, or broad incorrect results | Stop release unless corrected and retested |
| S2 Medium | Workaround exists; limited workflow or role impact | Product owner accepts or schedules before release |
| S3 Low | Cosmetic or low-impact issue | Track in backlog |

Every defect includes environment, build, reproduction steps, expected/actual result, impact, evidence with sensitive data removed, severity, owner, and retest status.

---

## 9. RELEASE GATES AND EVIDENCE

### 9.1 Release Gates

1. P0 acceptance scenarios pass on the release candidate.
2. No open S0/S1 defects; accepted S2 defects have named owners and workarounds.
3. RLS, authorization, webhook, and sensitive-data tests pass for affected components.
4. Database migrations are reviewed, repeatable, and have a rollback or forward-fix plan.
5. Backup/restore and operational alerts are verified for the release scope.
6. UAT sign-off is recorded for the workflows included in the release.
7. Security, privacy, and legal reviews are recorded where the release changes those controls.
8. Release notes, monitoring dashboards, support procedures, and rollback decision owner are ready.

### 9.2 Evidence to Retain

- Build identifier and source revision.
- Automated run summaries and relevant logs.
- Security review findings and remediation status.
- UAT scenarios, participant roles, outcomes, and sign-off.
- Load-test workload and results when performance claims are made.
- Migration, backup, restore, and rollback evidence.
- Integration test fixtures and mapping/schema version.

---

## 10. OWNERSHIP AND REVIEW CADENCE

Engineering owns unit, component, static, and contract checks. QA owns system regression and defect evidence. Security owns threat-focused and tenant-isolation review. Product and school representatives own UAT acceptance. DevOps owns environment health, observability, backup, restore, and load execution. Legal/compliance reviewers validate regulatory interpretations and consent policies.

Review this plan at each major phase boundary, after a material architecture change, and after a high-severity incident. Phase 1 should establish the automated CI suite and P0 gates before onboarding pilot schools.

---

## 11. OPEN QA DECISIONS

| Decision | Needed from | Proposed next step |
|---|---|---|
| Supported browser/version matrix | Product / Support | Set policy before pilot UAT |
| API performance measurement boundary and workload | Engineering / DevOps | Baseline a representative staging environment |
| Consent, retention, and deletion acceptance criteria | Legal / Privacy | Approve policy-specific test cases |
| Government export schemas and test fixtures | Integrations / Authorities | Obtain current official specifications before claiming conformance |
| Provider sandbox accounts and webhook secrets | Integrations | Provision managed test credentials |
| Release sign-off roles | Product / Engineering leadership | Name accountable approvers per environment |

---

**Date of Report**: 2026-12-13  
**Author**: EduNexa Quality Engineering Team  
**Version**: 1.0 (Deliverable 09 - Testing & QA Plan)
