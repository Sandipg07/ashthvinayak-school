# Deliverable 04: Database & API Architecture
## EduNexa Master PRD v2.0 - Phase 4

---

## 1. DATABASE ARCHITECTURE

### 1.1. Multi-Tenant Strategy (VERIFIED)

Based on [Neon's Multi-Tenancy Documentation](https://neon.com/docs/guides/multitenancy), three approaches are evaluated:

| Strategy | Description | EduNexa Recommendation |
|---|---|---|
| **Database-per-tenant** | Separate PostgreSQL database per school | Recommended for 5000+ students |
| **Shared-schema with RLS** | Single schema, tenant isolation via Row-Level Security | Recommended for 500-5000 students |
| **Schema-per-tenant** | Separate schema in shared database | Not recommended (complexity) |

**Decision**: **Shared-schema with RLS** for all schools, with option to migrate large schools to dedicated databases.

---

## 2. CENTRAL STUDENT INFORMATION SYSTEM (SIS) - CORE ENTITIES

### 2.1. Entity Relationship Diagram (Text Format)

```
schools (tenant)
    └── school_branches
    │       └── academic_years
    │           └── classes
    │               ├── divisions
    │               ├── registrations
    │               │   └── students ← [CENTRAL SIS CORE]
    │               │       ├── student_addresses
    │               │       ├── student_guardians
    │               │       ├── student_phones
    │               │       ├── student_documents
    │               │       ├── student_ids (PEN, APAAR, SARAL)
    │               │       └── student_activities
    │               ├── subjects
    │               │   └── syllabus_chapters
    │               ├── timetables
    │               └── examinations
    │                   ├── exam_schedules
    │                   ├── attendance_logs
    │                   ├── exam_results
    │                   └── report_cards
    │
    └── users
        ├── user_roles
        ├── role_permissions
        └── user_sessions
```

---

## 3. DATABASE SCHEMA DETAILS

### 3.1. Core Tables (SIS Foundation)

#### Table: `students`
```sql
student_id UUID (PK, UUIDv7)
school_id UUID (FK, tenant)
udise_pen VARCHAR(12) (Unique per school)
apaar_id VARCHAR(15) (Generated post-registration)
saral_id VARCHAR(12) (For Maharashtra)
enrollment_number VARCHAR(20) (Auto-generated)
first_name VARCHAR(100)
last_name VARCHAR(100)
date_of_birth DATE
gender CHAR(1)
blood_group VARCHAR(10)
category VARCHAR(20)
caste VARCHAR(20)
religion VARCHAR(50)
nationality VARCHAR(50)
admission_number VARCHAR(30)
admission_date DATE
current_academic_year_id UUID (FK)
current_class_id UUID (FK)
current_section_id UUID (FK)
status VARCHAR(20) (Active, Inactive, Graduated, Transferred)
created_at TIMESTAMP
updated_at TIMESTAMP
created_by UUID
tenant_isolation_field school_id (for RLS)
```

#### Table: `guardians`
```sql
guardian_id UUID (PK, UUIDv7)
student_id UUID (FK)
relation_type VARCHAR(30) (Father, Mother, Guardian, Other)
full_name VARCHAR(150)
occupation VARCHAR(100)
designation VARCHAR(100)
email VARCHAR(200)
primary_phone VARCHAR(20)
secondary_phone VARCHAR(20)
address TEXT
is_primary BOOLEAN
consent_given BOOLEAN
consent_date TIMESTAMP
dpdp_consent_verified BOOLEAN (For Rule 10 compliance)
```

#### Table: `schools` (Multi-tenant)
```sql
school_id UUID (PK, UUIDv7)
school_code VARCHAR(10) (System-generated, immutable)
display_code VARCHAR(10) (Optional, customizable)
school_name VARCHAR(200)
school_type VARCHAR(50)
address JSONB
contact_info JSONB
board_affiliation VARCHAR(50)
recognition_status VARCHAR(50)
affiliation_up_to DATE
established_year INTEGER
total_students INTEGER
total_staff INTEGER
logo_url VARCHAR(500)
settings JSONB
is_active BOOLEAN
superadmin_approved BOOLEAN
display_code_enabled BOOLEAN
created_at TIMESTAMP
```

#### Table: `users` (Auth System)
```sql
user_id UUID (PK, UUIDv7)
school_id UUID (FK)
email VARCHAR(255) (Unique)
password_hash VARCHAR(255)
first_name VARCHAR(100)
last_name VARCHAR(100)
phone VARCHAR(20)
role_id UUID (FK)
status VARCHAR(20)
security_pin_set BOOLEAN
last_login TIMESTAMP
failed_login_attempts INTEGER
locked_until TIMESTAMP
created_at TIMESTAMP
```

---

## 4. API ARCHITECTURE

### 4.1. API Design Principles

1. **RESTful** with resource-oriented URLs
2. **JSON** request/response format
3. **JWT-based authentication** via Firebase
4. **Tenant context** via school_id header or sub-domain
5. **Rate limiting** per API key/tenant
6. **Pagination** via cursor-based approach
7. **API versioning** : `/api/v1/`

### 4.2. Core API Endpoints

#### Authentication API
| Endpoint | Method | Purpose | Auth |
|---|---|---|---|
| `/auth/signup` | POST | Parent/student registration | None |
| `/auth/login` | POST | Firebase email/password auth | None |
| `/auth/forgot-password` | POST | Password reset | None |
| `/auth/verify-pin` | POST | Security PIN verification | Bearer |

#### Student API (Module 05)
| Endpoint | Method | Purpose | Auth |
|---|---|---|---|
| `/students` | GET | List students (paginated) | Bearer |
| `/students` | POST | Create new student | Bearer |
| `/students/{id}` | GET | Get student details | Bearer |
| `/students/{id}` | PATCH | Update student | Bearer |
| `/students/{id}/transfer` | POST | Transfer request | Bearer |
| `/students/{id}/documents` | GET | Get student documents | Bearer |
| `/students/search` | GET | Search by name/PAN/UDISE | Bearer |

#### Admission API (Module 04)
| Endpoint | Method | Purpose |
|---|---|---|
| `/admissions/enquiry` | POST | Create enquiry |
| `/admissions/applications` | POST | Submit application |
| `/admissions/status/{id}` | GET | Track application status |
| `/admissions/documents/verify` | POST | Verify documents |

#### Attendance API (Module 09)
| Endpoint | Method | Purpose |
|---|---|---|
| `/attendance/daily` | POST | Mark attendance |
| `/attendance/student/{id}` | GET | Student attendance history |
| `/attendance/class/{id}` | GET | Class attendance summary |
| `/attendance/leave/request` | POST | Leave application |

#### Exams API (Module 12)
| Endpoint | Method | Purpose |
|---|---|---|
| `/exams/schedule` | POST | Create exam schedule |
| `/exams/{id}/hall-ticket` | GET | Generate hall ticket |
| `/exams/{id}/results` | POST | Enter marks |
| `/exams/{id}/publish` | POST | Publish results |

#### Fees API (Module 13)
| Endpoint | Method | Purpose |
|---|---|---|
| `/fees/structures` | GET | List fee structures |
| `/fees/collection` | POST | Process payment |
| `/fees/outstanding` | GET | Outstanding fees report |
| `/fees/receipt/{id}` | GET | Download receipt |

#### Communication API (Module 20)
| Endpoint | Method | Purpose |
|---|---|---|
| `/notifications/broadcast` | POST | Send notice |
| `/notifications/template` | POST | Save template |
| `/communications/history` | GET | Message history |

### 4.3. Sample Request/Response

**Get Student Details:**
```http
GET /api/v1/students/sa7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2
Authorization: Bearer eyJhbGciOiJSUzI1NiIs...
X-School-ID: sch-001-mh
Content-Type: application/json

Response: 200 OK
{
  "student_id": "sa7b8c9d0e1f2-a3b4c5d6-e7f8-9a0b",
  "enrollment_number": "2026/EDU/001234",
  "first_name": "Amit",
  "last_name": "Sharma",
  "date_of_birth": "2012-05-15",
  "current_class": "Class 8",
  "section": "A",
  "board": "CBSE",
  "udise_pen": "23360100123456",
  "apaar_id": "123456789012",
  "guardians": [...],
  "documents": [...]
}
```

**Generate Hall Ticket:**
```http
POST /api/v1/exams/class10-2027/hall-tickets/generate
Authorization: Bearer ...
X-School-ID: sch-001-mh
Content-Type: application/json

Response: 200 OK
{
  "exam_code": "CBSE-HT-2027-001",
  "generated_count": 845,
  "download_url": "/api/v1/hall-tickets/download?batch=20270515"
}
```

---

## 5. SECURITY & COMPLIANCE ARCHITECTURE

### 5.1. Authentication Flow
```
User → Firebase Auth → Firebase ID Token → API Gateway → Backend Validation
```

### 5.2. Authorization Model
- **RBAC** with 15+ roles
- **Granular permissions** per module
- **Row-level access** based on school_id + class_id

### 5.3. Data Privacy (DPDP Act 2023)
Per [DPDP Rules 2025](https://dpdpr.in/rules/rule-10):
- **Section 9**: Verifiable parental consent for children < 18
- **Verification Methods**: Aadhaar OTP, DigiLocker token, SMS OTP
- **Data Retention**: 7 years for student records
- **Encryption**: AES-256 at rest, TLS 1.3 in transit

### 5.4. Tenant Isolation
1. **RLS Policies** on all tables with tenant_id
2. **Database-level isolation** for large schools (>5000 students)
3. **API Gateway** enforces tenant context

---

## 6. INTEGRATION BLUEPRINT

### 6.1. Authentication Integrations
| Service | Purpose | Integration Method |
|---|---|---|
| Firebase Auth | Email/password management | Official SDK |
| Firebase Storage | Document storage | Official SDK |
| Firebase Functions | Webhook processing | Cloud Functions |

### 6.2. Communication Integrations
| Service | API | Notes |
|---|---|---|
| Twilio | SMS API | Verified sender ID |
| WhatsApp Cloud | Graph API | Official integration |
| SendGrid | Email | Domain authentication |

### 6.3. Payment Integrations
| Gateway | API | EduNexa Status |
|---|---|---|
| Razorpay | REST API | Tier 1 (Recommended) |
| Paytm | SDK/API | Tier 2 |
| HDFC SmartGateway | Webhook | Tier 3 |
| ICICI PayPhi | API | Tier 3 |

### 6.4. Government Integrations
| System | Data Flow | Integration Type |
|---|---|---|
| UDISE+ | Export | CSV/XML |
| SARAL (MH) | Sync | API (TBD) |
| APAAR | Export | CSV via portal |
| CBSE PARIKSHA | Export | API available |
| Tally | Export | TDL/Excel |

---

## 7. API RATE LIMITING & THROTTLING

| User Type | Rate Limit | Window |
|---|---|---|
| Anonymous | 100 req | 15 min |
| Authenticated | 1000 req | 15 min |
| School Admin | 5000 req | 15 min |
| Super Admin | Unlimited | - |

### 7.1. Idempotency
- Idempotency-Key header for POST requests
- 24-hour key validity

### 7.2. Error Response Format
```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Validation failed",
    "details": [
      {"field": "email", "message": "Invalid email format"}
    ],
    "request_id": "req-abc123"
  }
}
```

---

## 8. DATABASE INDEXES & PERFORMANCE

### 8.1. Critical Indexes
| Table | Index | Purpose |
|---|---|---|
| students | idx_students_school_status | School-filtered queries |
| students | idx_students_udise_pen | UDISE lookups |
| users | idx_users_email_school | Login lookups |
| exams_results | idx_results_exam_student | Result queries |

### 8.2. Partitioning Strategy
- **attendance_logs**: Monthly partitioning
- **exam_results**: Per academic year
- **fee_payments**: Monthly partitioning
- **audit_logs**: Weekly archiving

---

## 9. DATA RETENTION POLICY

| Data Type | Retention Period | Notes |
|---|---|---|
| Student Records | 7 years after leaving | After graduation/transfers |
| Attendance | 5 years | Daily records |
| Exam Results | Indefinite | Historical records |
| Fee Payments | 10 years | Financial compliance |
| Audit Logs | 3 years | Security compliance |
| Communication | 2 years | Parent communications |

---

**Date of Report**: 2026-12-13
**Author**: EduNexa Architecture Team
**Version**: 1.0 (Deliverable 04 - Database & API Architecture)