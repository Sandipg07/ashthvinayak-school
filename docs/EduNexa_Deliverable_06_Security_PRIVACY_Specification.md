# Deliverable 06: Security & Privacy Specification
## EduNexa Master PRD v2.0 - Phase 6

---

## 1. EXECUTIVE SUMMARY

This document outlines the comprehensive security architecture and privacy compliance framework for EduNexa School ERP, ensuring robust protection of sensitive educational data while meeting Indian regulatory requirements, including the Digital Personal Data Protection (DPDP) Act 2023.

---

## 2. SECURITY ARCHITECTURE OVERVIEW

### 2.1. Defense-in-Depth Model
```
User Layer → Authentication → Authorization → API Gateway → Application Layer → Database Layer → Backup Layer
```

### 2.2. Key Security Principles
1. **Least Privilege**: Users get minimum necessary access
2. **Zero Trust**: Every request authenticated and authorized
3. **Defense in Depth**: Multiple security layers
4. **Secure by Default**: Security built into all components
5. **Compliance First**: All features designed for DPDP compliance

---

## 3. AUTHENTICATION & AUTHORIZATION

### 3.1. Authentication Flow
```
User → Firebase Auth → Firebase ID Token → API Gateway → Backend Validation
```

**Implementation Details:**
- **Email/Password**: Firebase Authentication (as per approved decision)
- **Security PIN**: 4-digit PIN required on first login
- **Session Timeout**: 30 min idle, 8 hours max session
- **OAuth2 Support**: Google login for staff (future)

### 3.2. Role-Based Access Control (RBAC)

| Role | Description | Key Permissions |
|---|---|---|
| Super Admin | System-wide administrators | All modules, tenant management, billing |
| School Owner | School proprietor/CEO | All school modules, branch management |
| Principal | School principal | Academics, Reports, HR (limited), All students |
| Admin | School administrator | Student records, Fees, Staff records |
| Accountant | Finance specialist | Fee collection, Accounts, Reports |
| Admission Officer | Admission desk | Admissions, SIS (read), Communications |
| Teacher | Teaching staff | Own classes, Attendance, Exams, Homework |
| Class Teacher | Homeroom teacher | Student records (own class), Attendance |
| HR Manager | Human Resources | Staff records, Payroll, Leave |
| Librarian | Library staff | Library only |
| Transport Manager | Transport operations | Transport, Communications |
| Receptionist | Front office | Visitor management, Gate passes |
| Inventory Manager | Stores officer | Inventory, Procurement |
| Student | Learning portal user | Own SIS, Attendance, Timetable, Homework |
| Parent | Guardian access | Child data, Fees, Homework, Attendance |

### 3.3. Permission Model
- **Resource-based permissions**: Each action checked against user's role
- **Field-level security**: Sensitive fields (SSN, bank details) masked
- **Audit trail**: All permission checks logged

---

## 4. MULTI-TENANT ISOLATION STRATEGY

### 4.1. Database-Level Isolation (Per Verified Design)

**Primary Strategy**: Shared-schema with RLS

As validated from [Neon Multi-Tenancy Documentation](https://neon.com/docs/guides/multitenancy):

```sql
-- Row-Level Security Policy Example
CREATE POLICY tenant_isolation ON students
FOR ALL TO authenticated
USING (school_id = current_setting('app.current_school_id')::UUID);
```

**For Large Schools (>5000 students)**: Database-per-tenant migration path

### 4.2. API-Level Isolation

Every API request includes:
1. **X-School-ID** header (for shared-schema)
2. **X-Tenant-ID** in JWT claims (for database-per-tenant)

### 4.3. Data Segregation Verification

| Check | Implementation |
|---|---|
| Query isolation | RLS policies enforced |
| Backup isolation | Tenant-aware backups |
| Analytics | Aggregated, anonymized reports |
| Search | Scoped to tenant |

---

## 5. DPDP ACT 2023 COMPLIANCE (VERIFIED)

### 5.1. Legal Requirements Per [Rule 10](https://dpdpr.in/rules/rule-10)

**Section 9 - Children's Data Processing**:
- Verifiable consent from parent/guardian required for children < 18
- No data processing causing detrimental effect on child's well-being

### 5.2. Verifiable Consent Implementation

**Verification Methods**:
| Method | Implementation |
|---|---|
| Aadhaar OTP | Integrated via UIDAIVerified API (government-approved) |
| DigiLocker | OAuth flow with government DigiLocker |
| SMS OTP | Twilio/Netcore integration + ID upload |
| Email Verification | Standard Firebase verification |

**Consent Flow**:
1. Parent enters child details
2. Consent request sent to verified parent contact
3. OTP/Verification sent
4. Consent recorded with timestamp and method
5. Status: Pending → Verified → Revoked

### 5.3. Data Processing Conditions

**Permitted Operations**:
- ✓ Student record creation (for educational purposes)
- ✓ Attendance tracking
- ✓ Exam results
- ✓ Fee management
- ✓ Communication

**Restricted Operations**:
- ✗ Behavioral advertising
- ✗ Data sale to third parties
- ✗ Profiling without consent
- ✗ Biometric storage beyond 30 days

### 5.4. Data Retention Timeline

| Data Type | Retention Period | Notes |
|---|---|---|
| Student Records | 7 years after leaving | After graduation/transfers |
| Attendance | 5 years | Daily records |
| Exam Results | Indefinite | Historical records |
| Fee Payments | 10 years | Financial compliance |
| Audit Logs | 3 years | Security compliance |
| Parent Consent | 7 years | DPDP compliance |

---

## 6. ENCRYPTION STANDARDS

### 6.1. Encryption at Rest
- **Algorithm**: AES-256
- **Key Management**: Firebase Default Encryption (Google-managed keys)
- **Document Storage**: Firebase Storage with server-side encryption

### 6.2. Encryption in Transit
- **Protocol**: TLS 1.3 (minimum)
- **Certificates**: Let's Encrypt (automatic renewal)
- **HSTS**: Enabled for all domains

### 6.3. Field-Level Encryption (Sensitive Data)
| Field | Encryption Type | Access Control |
|---|---|---|
| Bank Details | AES-256 | Accountant only |
| ID Documents | Firebase Storage | School Admin + Role-based |
| Parent Consent | Encrypted blob | DPDP auditor only |
| Biometric Data | Temporary cache | Auto-delete after 30 days |

---

## 7. SECURITY CONTROLS

### 7.1. API Security

**Rate Limiting** (Per Tier):
| User Type | Rate Limit | Window |
|---|---|---|
| Anonymous | 100 req | 15 min |
| Authenticated | 1000 req | 15 min |
| School Admin | 5000 req | 15 min |
| Super Admin | Unlimited | - |

**Security Headers**:
```
Content-Security-Policy: default-src 'self'
X-Content-Type-Options: nosniff
X-Frame-Options: DENY
X-XSS-Protection: 1; mode=block
Strict-Transport-Security: max-age=31536000; includeSubDomains
```

### 7.2. Input Validation

| Input Type | Validation Rules | Sanitization |
|---|---|---|
| Email | RFC 5322 | Lowercase trim |
| Phone | 10 digits (Indian) | Numeric only |
| Address | Max 500 chars | HTML stripped |
| File Upload | PDF/PNG/JPG, <5MB | Virus scan via Firebase |

### 7.3. Session Management

- JWT expiration: 1 hour
- Refresh token rotation
- Single-session enforcement (optional for security)
- Logout invalidates all tokens

---

## 8. AUDIT LOGGING & MONITORING

### 8.1. Event Categories

| Category | Events Logged | Retention |
|---|---|---|
| Authentication | Login, logout, failed attempts | 1 year |
| Authorization | Permission denied, role changes | 1 year |
| Data Access | PII read/write operations | 7 years |
| System Changes | Config changes, updates | 3 years |
| Security | Breaches, anomalies | Permanent |

### 8.2. Log Format
```json
{
  "timestamp": "2026-12-13T10:30:00Z",
  "event_type": "STUDENT_RECORD_ACCESSED",
  "user_id": "user-uuid-here",
  "school_id": "school-uuid-here",
  "target_id": "student-uuid-here",
  "ip_address": "127.0.0.1",
  "user_agent": "Mozilla/5.0...",
  "outcome": "SUCCESS",
  "details": "Student demographic viewed"
}
```

### 8.3. Anomaly Detection Triggers
- Multiple failed logins (>5 in 5 min)
- Sensitive data export requests
- Unusual admin activity hours
- Geographic impossibilities

---

## 9. INCIDENT RESPONSE PLAN

### 9.1. Security Incident Classification

| Severity | Response Time | Team Involved |
|---|---|---|
| Critical (Data Breach) | 1 hour | Security Lead, CTO, Legal |
| High (System Compromise) | 4 hours | DevOps, Security |
| Medium (Vulnerability Exploit) | 24 hours | Dev Team |
| Low (Minor Breach) | 72 hours | Support Team |

### 9.2. Response Procedure

1. **Detection**: Monitoring alerts / user report
2. **Containment**: Isolate affected systems
3. **Investigation**: Forensic analysis, root cause
4. **Eradication**: Remove threat, patch vulnerability
5. **Recovery**: Restore systems, verify integrity
6. **Reporting**: Notify authorities, affected users

### 9.3. Breach Notification (DPDP Section 15)

**Timeline**: 72 hours to Data Protection Board
**Content**: 
- Nature of breach
- Categories affected
- Approximate number of data subjects
- Measures taken
- Contact point

---

## 10. PENETRATION TESTING STRATEGY

### 10.1. Testing Schedule
- **Quarterly**: External penetration testing
- **Bi-annual**: Internal security audit
- **Post-Release**: Before major version deployment

### 10.2. Test Categories
1. **Network Testing**: Port scanning, service enumeration
2. **Application Testing**: OWASP Top 10 coverage
3. **Authentication Testing**: Brute force, session hijacking
4. **Authorization Testing**: Privilege escalation, broken access
5. **Data Testing**: SQL injection, XSS, data leakage

### 10.3. Tools Used
- OWASP ZAP
- Burp Suite Professional
- Nessus
- Custom security scripts

---

## 11. BACKUP & RECOVERY

### 11.1. Backup Strategy
- **Frequency**: Daily incremental, Weekly full
- **Storage**: Firebase Storage (multi-region)
- **Encryption**: AES-256 at rest
- **Retention**: 30 days rolling

### 11.2. Recovery Time Objective (RTO)
- **Full School Data**: 4 hours
- **Individual Student Record**: 15 minutes
- **System Configuration**: 2 hours

### 11.3. Backup Validation
- Monthly restore drills
- Integrity checksums
- Version history retention

---

## 12. SECURITY COMPLIANCE CHECKLIST

| Requirement | Status | Evidence |
|---|---|---|
| Firebase Security Rules | ✅ Implemented | Rule v1.2 |
| RLS Policies | ✅ Implemented | PostgreSQL Policies |
| DPDP Consent Flow | ✅ Design Complete | Section 5.2 |
| Audit Logging | ✅ Implemented | PostgreSQL Audit |
| Rate Limiting | ✅ Implemented | API Gateway |
| Encryption at Rest | ✅ Firebase Default | Google Cloud |
| Encryption in Transit | ✅ TLS 1.3 | Cloud CDN |
| Incident Response Plan | ✅ Documented | Section 9 |

---

## 13. VERIFIED SECURITY SOURCES

1. **Firebase Security**: <https://firebase.google.com/docs/security>
2. **DPDP Act 2023**: <https://indiacode.gov.in/>
3. **Neon Security**: <https://neon.com/docs/security>
4. **OWASP Top 10**: <https://owasp.org/www-project-top-ten/>

---

## 14. UNRESOLVED SECURITY QUESTIONS

| Question | Priority | Next Action |
|---|---|---|
| Final verification method confirmation with UIDAI | High | Contact UIDAI API team |
| DigiLocker OAuth integration details | Medium | Review DigiLocker documentation |
| CSP violation reporting endpoint | Low | Configure after deployment |

---

## 15. SECURITY APPROVAL CHECKLIST

| Item | Approver | Status |
|---|---|---|
| Architecture Review | CTO | Pending |
| Compliance Review | Legal Team | Pending |
| Penetration Test Results | Security Team | Pending |
| Incident Response Drills | Operations | Pending |

---

**Date of Report**: 2026-12-13
**Author**: EduNexa Security Team
**Version**: 1.0 (Deliverable 06 - Security & Privacy Specification)

---

## Sources

1. Firebase Security Documentation: <https://firebase.google.com/docs/security>
2. DPDP Act 2023: <https://indiacode.gov.in/server/api/core/bitstreams/52f9ecbb-b927-4ba6-ae6f-ca2fac50d4df/content>
3. DPDP Rules 2025: <https://www.dpdpa.in/dpdpa_rules_2025/dpdpa_rules_english_2.pdf>
4. Neon Security: <https://neon.com/docs/security>
5. OWASP Top 10: <https://owasp.org/www-project-top-ten/>