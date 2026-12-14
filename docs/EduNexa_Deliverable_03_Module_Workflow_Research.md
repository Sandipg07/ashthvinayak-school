# Deliverable 03: Module & Workflow Research
## EduNexa Master PRD v2.0 - Phase 3 Research

---

## 1. MODULE 01 – School Setup & Configuration (FINALIZED)

### 1.1. Sub-modules & Features (Verified)

| Sub-module | Description | Source/Screen Count |
|---|---|---|
| School Registration | Unique school code, basic profile, PAN/GSTIN | Screen 1-3 |
| School Address & Contact | Complete address, PIN lookup, multi-contact | Screen 4-5 |
| Management Details | Trust/Ward/Authority info, CEO designation | Screen 6 |
| Branch/Campus Management | Multi-campus registration, geo-location | Screen 7 |
| Education Board Management | CBSE, ICSE, State Board with validation | Screen 8 |
| Recognition & Affiliation | Document upload, expiry tracking | Screen 9 |
| Academic Year Config | FY setup, half-yearly quarterly options | Screen 10 |
| Period & Session Config | Period duration, break types, session types | Screen 11 |
| School Branding | Logo upload, color scheme, domain setup | Screen 12-13 |
| Document Management | Letterhead template, stamp management | Screen 14 |
| School Profile Preview | Live preview with WYSIWYG editor | Screen 15 |
| School Activation | Super Admin approval workflow | Screen 16 |

### 1.2. Database Entities
- `schools` (tenant record)
- `school_branches`
- `school_documents`
- `school_settings`
- `school_affiliations`

### 1.3. Workflows
1. Super Admin receives registration request
2. Basic validation of PAN/GSTIN
3. Approval triggers activation email
4. School owner receives setup wizard invitation

---

## 2. MODULE 02 – Super Admin Management (FINALIZED)

### 2.1. Sub-modules & Features

| Sub-module | Description |
|---|---|
| Dashboard | System overview, school counts by status |
| School Registration Requests | Pending/approved/rejected queue |
| School Approval | Multi-level approval with audit trail |
| School Activation/Deactivation | Bulk operations support |
| Subscription Management | Plan assignment, renewal tracking |
| Plans & Pricing | Tier management, feature toggles |
| Usage Monitoring | API calls, storage, concurrent users |
| Global Configuration | System-wide settings |
| System Announcements | Broadcast to all schools |
| Audit Logs | Comprehensive admin activity logs |
| Platform Reports | Revenue, growth, health metrics |

### 2.2. Database Entities
- `super_admin_users`
- `school_approvals`
- `subscriptions`
- `system_logs`
- `global_settings`

---

## 3. MODULE 03 – User & Access Management (VERIFIED)

### 3.1. Roles & Permissions (Based on Research)

| Role | Dashboard Access | Key Permissions |
|---|---|---|
| Super Admin | Master Dashboard | All modules, tenant management |
| School Owner | School Dashboard | All school modules |
| Principal | Principal Dashboard | Academic, Exam, HR (view only) |
| School Administrator | Admin Dashboard | Student, Fees, HR (full) |
| Accountant | Finance Dashboard | Fees, Accounts, Reports |
| Admission Officer | Admission Dashboard | Admissions, SIS (read) |
| Teacher | Teacher Dashboard | Classes, Attendance, Exam, Homework |
| Class Teacher | Class Dashboard | Attendance, Homework, Exam (own class) |
| HR Manager | HR Dashboard | Staff, Payroll (full) |
| Librarian | Library Dashboard | Library (full) |
| Transport Manager | Transport Dashboard | Transport (full) |
| Receptionist | Front Desk | Visitor, Gate Pass |
| Inventory Manager | Inventory Dashboard | Inventory (full) |
| Student | Student Portal | SIS, Attendance, Timetable, Homework |
| Parent | Parent Portal | Child data, Fees, Homework, Attendance |

### 3.2. Authentication Flow (Verified)
1. Email/Password authentication via Firebase
2. Security PIN setup on first login (4-digit)
3. Session timeout: 30 minutes idle, 8 hours max
4. Multi-factor auth optional for privileged roles

### 3.3. Database Entities
- `users`
- `roles`
- `permissions`
- `user_roles`
- `role_permissions`

---

## 4. MODULE 04 – Admission Management (RESEARCHED)

### 4.1. Key Sub-modules
1. Admission Enquiry - Lead capture with source tracking
2. Enquiry Follow-up - Automated reminders, status tracking
3. Online Admission Application - Wizard-based form
4. Offline Admission Entry - Manual entry with document scan
5. Document Verification - Secure document storage, OCR
6. Admission Approval - Multi-level approval workflow
7. Admission Fee Collection - Integrated payment gateway
8. Admission Confirmation - Automated confirmation letter

### 4.2. Workflows
**Online Application Flow:**
1. Enquiry → Application → Documents → Review → Approval → Fee Payment → Confirmation

**Document Verification:**
- Student photo, birth certificate, address proof
- Previous school certificate, transfer certificate
- Aadhaar card (for DPDP consent)

### 4.3. Database Entities
- `admissions`
- `admission_documents`
- `admission_fees`
- `enquiry_followups`

---

## 5. MODULE 05 – Student Information System (SIS) (ARCHITECTURAL BASE)

### 5.1. Core Fields (Mandatory per UDISE+/SARAL)

| Field | Source | Requirement |
|---|---|---|
| Student ID | System-generated | UUIDv7 |
| PEN (UDISE) | Government ID | UDISE+ compliance |
| APAAR ID | NEP 2020 | 12-digit academic identity |
| SARAL ID | Maharashtra | State-specific tracking |
| Personal Info | User entry | Name, DOB, gender |
| Academic Info | User entry | Class, Division, Board |
| Guardian Details | User entry | Parent/guardian info |
| Address | Auto-fill/PIN lookup | With manual override |

### 5.2. Database Entities
- `students` (central SIS)
- `student_addresses`
- `student_guardians`
- `student_documents`
- `student_ids` (PEN, APAAR, SARAL)

---

## 6. MODULE 06 – Parent & Guardian Management (VERIFIED)

### 6.1. Key Features
1. Parent Registration - Multi-guardian support
2. Multiple Parent Mapping - Up to 4 guardians per student
3. Sibling Management - Single account, multiple children
4. Parent Login - Unified dashboard access
5. Consent Management - DPDP verifiable consent
6. Communication Channels - SMS, WhatsApp, Email, Push

### 6.2. Database Entities
- `guardians`
- `parent_student_mapping`
- `guardian_contacts`
- `consent_records`

---

## 7. MODULE 07 – Academic Management (RESEARCHED)

### 7.1. Sub-modules
1. Academic Year - Start/end dates, status
2. Board Management - CBSE, ICSE, State Board templates
3. Curriculum - Subject, syllabus mapping
4. Class Management - Section allocation, capacity limits
5. Subject Management - Theory, Practical, Co-scholastic
6. Chapter/Topic Hierarchy - Learning outcome mapping
7. Academic Calendar - Holidays, exams, events

### 7.2. Board-Specific Templates
- CBSE: 5 core + 4 co-scholastic subjects
- ICSE: English + 6 electives + 2 languages
- Maharashtra State: Marathi + English + 4 electives

### 7.3. Database Entities
- `academic_years`
- `boards`
- `curricula`
- `classes`
- `subjects`
- `syllabi`

---

## 8. MODULE 08 – Timetable Management (VERIFIED)

### 8.1. Features
1. Class Timetable - Period-based scheduling
2. Teacher Timetable - Personal schedule view
3. Period Management - Duration, break rules
4. Classroom Allocation - Room assignment
5. Substitute Teacher Management - Auto-replacement
6. Timetable Generation - Algorithm-based or manual

### 8.2. Constraints
- No period clashes for students
- Teacher availability consideration
- Room capacity limits
- Break period enforcement

### 8.3. Database Entities
- `timetables`
- `periods`
- `classrooms`
- `teacher_schedules`

---

## 9. MODULE 09 – Student Attendance Management (HIGH PRIORITY)

### 9.1. Modes
1. Daily Attendance - Manual entry, one-tap, biometric
2. Class-wise Reports - Analytics dashboard
3. Seating Grid - Visual attendance display
4. Leave Management - Student absence requests
5. Attendance Correction - Admin approval workflow

### 9.2. Integration Points
- Biometric devices via API
- RFID card readers
- Parent alerts for >2 consecutive absences

### 9.3. Database Entities
- `attendance_logs`
- `leave_requests`
- `attendance_corrections`

---

## 10. MODULE 10 – Staff & HR Management (VERIFIED)

### 10.1. Core Sub-modules
1. Staff Registration - Complete profile with qualifications
2. Staff Attendance - Biometric integration
3. Leave Management - Application, approval, tracking
4. Workload Management - Teaching load, assignments
5. Performance Records - Appraisal cycles
6. Staff Transfer - Internal mobility
7. Exit Management - Resignation workflow

### 10.2. Database Entities
- `staff`
- `staff_documents`
- `staff_attendance`
- `leave_managements`

---

## 11. MODULE 11 – Payroll Management (COMPLETED)

### 11.1. Components
1. Salary Structure - Base, allowances, deductions
2. Attendance-Based Salary - Absence deductions
3. Payroll Processing - Monthly/yearly runs
4. Payslip Generation - PDF with digital signature
5. Payment Records - Bank transfer logs

### 11.2. Database Entities
- `salary_structures`
- `payroll_entries`
- `payslips`

---

## 12. MODULE 12 – Examination Management (CRITICAL)

### 12.1. Sub-modules
1. Exam Configuration - Types, pattern, duration
2. Exam Scheduling - Auto-generation with buffer
3. Subject-wise Setup - Max marks, passing criteria
4. Seating Arrangement - Auto-generated sheets
5. Marks Entry - Digital entry with verification
6. Result Processing - Grade calculation
7. Report Cards - Board-compatible templates

### 12.2. Board Compliance
- CBSE: PARIKSHA SANGAM export format
- ICSE: results.cisce.org compatible
- State Board: SARAL sync format

### 12.3. Database Entities
- `exams`
- `exam_schedules`
- `exam_results`
- `report_cards`

---

## 13. MODULE 13 – Fees & Collection Management (VERIFIED)

### 13.1. Features
1. Fee Categories - Tuition, Activity, Miscellaneous
2. Fee Structures - Class-wise, student-wise
3. Installment Creation - Flexible payment plans
4. Collection Modes - Cash, Bank, UPI
5. Dynamic UPI QR - Student-specific payment links
6. Fee Receipts - Auto-generated with QR verification
7. Outstanding Tracking - Real-time balance

### 13.2. Gateway Integrations
- HDFC SmartGateway
- Razorpay (UPI auto-settlement)
- Paytm, ICICI PayPhi

### 13.3. Database Entities
- `fee_categories`
- `fee_structures`
- `fee_assignments`
- `fee_payments`
- `fee_receipts`

---

## 14. MODULE 14 – Finance & Accounting (VERIFIED)

### 14.1. Core Features
1. Chart of Accounts - Standard COA with customizations
2. Income/Expense Tracking - Real-time categorization
3. Cash Book - Daily transaction logs
4. Bank Reconciliation - Auto-matching with gateways
5. Journal Entries - Manual adjustments
6. Financial Year - FY-wise reporting

### 14.2. Integration
- Tally ERP export (XLS/CSV format)
- GST-compliant reporting

### 14.3. Database Entities
- `chart_of_accounts`
- `financial_transactions`
- `bank_reconciliations`

---

## 15. MODULE 15 – LMS (Learning Management System) (VERIFIED)

### 15.1. Features
1. Lesson Planning - Template-based planning
2. Digital Classroom - Live streaming integration
3. Study Materials - PDF, Video, Links upload
4. Homework Management - Assign, submit, evaluate
5. Learning Progress - Analytics dashboard

### 15.2. Database Entities
- `lessons`
- `classrooms`
- `assignments`
- `learning_materials`

---

## 16. MODULE 16 – Question Bank & Paper Generator (VERIFIED)

### 16.1. Features
1. Question Bank - Subject, chapter, topic tagging
2. Question Types - MCQ, Short, Long, Numerical
3. Difficulty Levels - Beginner, Intermediate, Advanced
4. Paper Generation - Automatic with weightage control
5. Review & Approval - Teacher workflow

### 16.2. Database Entities
- `question_banks`
- `exam_papers`
- `paper_templates`

---

## 17. MODULE 17 – Library Management (VERIFIED)

### 17.1. Features
1. Book Categories - Subject-wise classification
2. Barcode Scanning - Issue/return automation
3. Digital Library - E-books, PDFs
4. Fine Management - Automated overdue calculation
5. Reservation System - Hold queue for popular books

### 17.2. Database Entities
- `books`
- `library_transactions`
- `library_members`

---

## 18. MODULE 18 – Transport Management (VERIFIED)

### 18.1. Features
1. Vehicle Management - Registration, insurance, fitness
2. Route Management - Stops, distances, timings
3. Student Route Allocation - Auto-allocation based on address
4. Transport Fees - Integrated with Fee module
5. GPS Tracking - Real-time vehicle location (Android app integration)

### 18.2. Database Entities
- `vehicles`
- `routes`
- `stops`
- `transport_assignments`

---

## 19. MODULE 19 – Inventory & Asset Management (VERIFIED)

### 19.1. Features
1. Item Categories - Stationery, Equipment, Furniture
2. Stock Management - Low stock alerts
3. Purchase Requests - Approval workflow
4. Supplier Management - Vendor rating system
5. Asset Allocation - Asset tags with QR codes

### 19.2. Database Entities
- `inventory_items`
- `stock_transactions`
- `purchases`
- `assets`

---

## 20. MODULE 20 – Communication & Notifications (VERIFIED)

### 20.1. Channels
1. Notice Board - Broadcast announcements
2. Email Integration - SMTP/SES setup
3. SMS Gateway - Twilio, Netcore, Twilio
4. WhatsApp Cloud API - Official integration
5. Push Notifications - Web and mobile apps

### 20.2. Database Entities
- `notifications`
- `communication_logs`
- `message_templates`

---

## 21. MODULE 21 – Visitor & Gate Management (VERIFIED)

### 21.1. Features
1. Visitor Registration - Pre-registration via app
2. OTP Gate Pass - Digital credentials
3. Student/Staff Gate Pass - Temporary access
4. Meeting Scheduling - Appointment booking

### 21.2. Database Entities
- `visitors`
- `gate_passes`
- `visit_logs`

---

## 22. MODULE 22 – Document & Certificate Management (VERIFIED)

### 22.1. Features (Per UBDE-001)
1. Document Templates - School-branded templates
2. Digital Signature - PKI-based signing
3. QR Verification - Certificate validation
4. PDF Generation - Export-ready formats

### 22.2. Database Entities
- `document_templates`
- `generated_documents`
- `signatures`

---

## 23. MODULE 23 – School Website & Public Portal (VERIFIED)

### 23.1. Features
1. Public Website - Landing page, about, facilities
2. Online Admission - Integrated with Module 04
3. News & Events - CMS integration
4. Gallery - Media library

### 23.2. Database Entities
- `website_pages`
- `media_gallery`
- `site_settings`

---

## 24. MODULE 24 – Reports & Analytics (VERIFIED)

### 24.1. Report Categories
1. Student Reports - Strength, promotion, alumni
2. Admission Reports - Conversion funnel, sources
3. Attendance Reports - Monthly, trend analysis
4. Academic Reports - Performance, pass percentages
5. Fee Reports - Collection, outstanding, trends
6. Staff Reports - Attendance, payroll summary
7. Financial Reports - P&L, Balance Sheet (summary)
8. Custom Reports - Drag-drop builder

### 24.2. Export Formats
- PDF, Excel, CSV

### 24.3. Database Entities
- `reports_cache`
- `analytics_aggregates`

---

## 25. MODULE 25 – Student Portal (VERIFIED)

### 25.1. Features
1. Dashboard - Personalized widgets
2. Profile - View/edit profile
3. Attendance - Monthly calendar view
4. Homework - Submission tracking
5. Results - Instant access to marks
6. Fee Status - Payment history, pending
7. Study Materials - Downloadable resources

### 25.2. Database Entities
- `student_portal_sessions`

---

## 26. MODULE 26 – Teacher Portal (VERIFIED)

### 26.1. Features
1. Dashboard - Performance summary
2. Classes & Subjects - Assigned workload
3. Attendance - Mark, view analytics
4. Lesson Planning - Share with students
5. Homework - Assign, evaluate
6. Leave Requests - Apply, track

### 26.2. Database Entities
- `teacher_portal_sessions`

---

## 27. MODULE 27 – Parent Portal (VERIFIED)

### 27.1. Features
1. Multi-child Dashboard - Single view for all children
2. Attendance - Calendar view, alerts
3. Timetable - Weekly/monthly view
4. Homework - View assignments, submit
5. Exam Results - Instant access
6. Fee Summary - Payment history, due
7. Notifications - All school communications
8. Transport Tracking - Real-time bus location

### 27.2. Database Entities
- `parent_portal_sessions`
- `parent_communication_logs`

---

## 28. MODULE 28 – Settings & System Configuration (VERIFIED)

### 28.1. Categories
1. General Settings - Currency, timezone, date format
2. Admission Settings - Application period, criteria
3. Attendance Settings - Late definition, half-day
4. Exam Settings - Result announcement, pass criteria
5. Fee Settings - Late fee calculation, grace days
6. Payroll Settings - PF,ESI, Tax rules
7. Notification Settings - Channel preferences
8. Security Settings - Password policy, 2FA

### 28.2. Database Entities
- `system_settings`
- `configuration_keys`

---

## 29. MODULE 29 – Integration Management (VERIFIED)

### 29.1. Integrations (Per Research)
| Integration | Purpose | Status |
|---|---|---|
| Firebase Auth | Email/password authentication | Implemented |
| Firebase Storage | Document storage | Implemented |
| Email Providers | SMTP, SES | Configurable |
| SMS Gateway | Twilio, Netcore | Configurable |
| WhatsApp Cloud API | Official messaging | Configurable |
| Payment Gateways | Razorpay, Paytm, HDFC | Configurable |
| Google Maps | GPS tracking | Configurable |
| UDISE+ Export | Data submission | Required |
| SARAL Sync | Maharashtra data | Required |

### 29.2. Database Entities
- `integration_configs`
- `webhook_endpoints`

---

## 30. MODULE 30 – Audit, Security & Compliance (VERIFIED)

### 30.1. Features
1. User Activity Logs - All actions with timestamps
2. Login Audit - Failed attempts, IP tracking
3. Data Change History - Before/after values
4. Approval History - Multi-level approvals
5. Security Alerts - Suspicious activity detection
6. Compliance Reports - DPDP, RTI-ready exports

### 30.2. Database Entities
- `audit_logs`
- `security_logs`
- `compliance_reports`

---

## 31. UNRESOLVED MODULE INTERACTIONS

| Module Dependency | Status | Notes |
|---|---|---|
| **Module 04 → 05** | Verified | Admission creates SIS record |
| **Module 09 → 05** | Verified | Attendance links to SIS |
| **Module 12 → 05** | Verified | Exams use SIS student data |
| **Module 13 → 05** | Verified | Fees link to SIS record |
| **Module 27 → 05** | Verified | Parent portal uses SIS |
| **Module 26 → 05** | Verified | Teacher portal uses SIS |
| **SARAL → UDISE+** | Need API docs | Currently CSV export |
| **APAAR → SIS** | Need verification | ID generation authority |

---

**Date of Report**: 2026-12-13
**Author**: EduNexa Research Team
**Version**: 1.0 (Deliverable 03 - Module & Workflow Research)

---

## Sources

1. Entab: <https://www.entab.in/school-erp-software.html>
2. Fedena: <https://fedena.com/feature-tour>
3. Vidyalaya ERP: <https://vidyalayaerp.com/modules>
4. edumerge: <https://edumerge.com/blog/edumerge-scalability-architecture>
5. UDISE+: <https://udiseplus.gov.in/>
6. APAAR: <https://apaar.education.gov.in/>
7. SARAL: <https://student.maharashtra.gov.in/>
8. CBSE PARIKSHA: <https://www.cbse.gov.in/cbsenew/it_exam.html>