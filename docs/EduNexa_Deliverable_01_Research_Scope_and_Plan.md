# Deliverable 01: Research Scope, Methodology & Evidence Plan
## Product: EduNexa School ERP

---

## 1. RESEARCH SCOPE & BOUNDARIES

The research for EduNexa focuses on designing a production-grade, multi-tenant School Management System tailored for the Indian educational ecosystem, with a primary focus on Maharashtra.

### 1.1. Core Objectives
- **Functional Discovery**: Exhaustive mapping of 30+ modules and their internal workflows.
- **Compliance Integration**: Deep-dive into UDISE+, SARAL (Maharashtra), APAAR, and NEP 2020 standards.
- **Competitive Benchmarking**: Identification of market gaps and differentiation opportunities.
- **Architectural Blueprinting**: Validating the Flutter Web + Node.js + Neon PostgreSQL stack for scale.

### 1.2. Geographic & Regulatory Focus
- **Primary Market**: India (Maharashtra State).
- **Education Boards**: CBSE, ICSE/ISC, Maharashtra State Board (SSC/HSC).
- **Compliance Frameworks**: Digital Personal Data Protection (DPDP) Act 2023, NEP 2020 Holistic Progress Card (HPC).

### 1.3. Out of Scope (Phase 1)
- Native Android/iOS development (Logic-only preparation).
- Multilingual UI (System remains English-only).
- Higher Education/University ERP features (System remains School-focused).

---

## 2. RESEARCH METHODOLOGY & EVIDENCE PLAN

To ensure high-fidelity results, we utilize a tiered verification approach.

### 2.1. Evidence Hierarchy
| Tier | Source Category | Examples |
|---|---|---|
| **Tier 1** | Official Govt Portals | udiseplus.gov.in, education.maharashtra.gov.in, sansad.in |
| **Tier 2** | Regulatory Bodies | cbse.gov.in, cisce.org, ncert.nic.in |
| **Tier 3** | Competitor Technical Docs | Product manuals, API docs (Fedena, Entab), Demo videos |
| **Tier 4** | Market Intelligence | EdTech reports, G2/Capterra reviews, Juris Eagle (Legal) |

### 2.2. Verification Protocol
1. **Fact Checking**: Every legal or technical claim must be backed by a URL from Tier 1 or 2.
2. **Validity Audit**: Sources must be checked for 2025-2026 relevance (especially for DPDP and APAAR).
3. **Cross-Referencing**: Competitor features must be verified across at least two independent sources (e.g., website + user manual).

---

## 3. SOURCE STRATEGY (LIVE INDEX)

| Authority | Focus Area | Official URL |
|---|---|---|
| **UDISE+** | National Enrolment & School Data | [udiseplus.gov.in](https://udiseplus.gov.in/) |
| **APAAR** | Student Digital Identity | [apaar.education.gov.in](https://apaar.education.gov.in/) |
| **SARAL (MH)** | Maharashtra Student Tracking | [student.maharashtra.gov.in](https://student.maharashtra.gov.in/) |
| **NEP 2020** | HPC & Academic Frameworks | [parakh.ncert.gov.in/hpc](https://parakh.ncert.gov.in/hpc) |
| **DPDP Act** | Data Privacy & Consent | [dpdpr.in](https://dpdpr.in/act/section-9) |
| **CBSE IT Exams** | Digital Exam Systems | [cbse.gov.in](https://www.cbse.gov.in/cbsenew/it_exam.html) |
| **CISCE 2027** | ICSE Results Date | [cisce.org](https://cisce.org/examination) |

---

## 4. COMPETITOR SELECTION & BENCHMARKING

The following 10 products have been selected for deep-dive research based on market share, regional relevance (Maharashtra), and functional depth.

| Product | Selection Rationale | Focus for EduNexa |
|---|---|---|
| **Vidyalaya ERP** | Strong Maharashtra/State Board legacy | SARAL compatibility & local workflows |
| **Entab** | High-end CBSE/ICSE market leader | UI/UX sophistication & SQAAF modules |
| **Fedena** | Global modular standard | Modular architecture & pricing models |
| **Teachmint** | Modern cloud-native disruptor | LMS integration & high-speed UX |
| **Edunext** | Large-scale multi-branch expert | Multi-tenant hierarchy & RFID/GPS |
| **MyClassCampus** | All-in-one mid-market player | Pricing tiers & Parent portal engagement |
| **Campus 365** | Modern API-first design | Integration patterns & reports |
| **edumerge** | Data-unified architecture | Sync logic & zero-duplicate records |
| **MCB (MyClassboard)** | Established Urban Premium | Dashboard structure for Principals/Trustees |
| **Vawsum** | Growth leader in simplified ERP | Communication & Notification workflows |

---

## 5. OVERALL RESEARCH PLAN & ROADMAP

| Phase | Milestone | Focus Modules |
|---|---|---|
| **01** | **Scope & Plan** | Methodology, Competitor Selection, Baseline |
| **02** | **Market & Domain** | Deep research into Competitors & Govt Compliance |
| **03** | **Functional Blueprint** | Detailed workflows for 30 Modules & FRS |
| **04** | **Data & Architecture** | ER Diagrams, API Design, Technical Stack Review |
| **05** | **UI/UX & Prototypes** | Screen-level wireframes & Design System |
| **06** | **Delivery & Roadmap** | Final Master Blueprint & PRD Preparation |

---

## 6. RESOLVED RESEARCH INSIGHTS (Phase 2 Evidence)

### 6.1. Competitor Analysis (Verified Features)

| Product | Core Modules | Pricing Model | Maharashtra/SARAL | CBSE/ICSE Compliance |
|---|---|---|---|---|
| **Entab** | 45+ modules, SQAAF | Per-student, custom quotes | Indirect via UDISE+ sync | Full PARIKSHA SANGAM |
| **Fedena** | 18 core, 26 paid | Tiered annual ($999-$1,699) | CSV export path | Manual board config |
| **Vidyalaya** | 15+ operational | Quote-based | Legacy integration claims | Custom board templates |
| **Edunext** | Multi-branch, RFID, GPS | Multi-tier enterprise | Via UDISE+ pathway | Standard integrations |
| **Teachmint** | LMS + ERP focus | Tiered per-school | Limited public info | UPI payment gateway |
| **Vawsum** | 5 platforms (ERP, Connect, Scholar, Secure+, Growth) | Quote-based per student | State-board templates | CBSE, CISCE, WB Board |
| **MCB (MyClassBoard)** | Integrated ERP/CRM/LMS | Tiered subscription | Via UDISE+ exports | Online result publishing |
| **edumerge** | One Codebase, One Database | Enterprise pricing | Multi-campus focus | Centralised data flow |

### 6.2. Government Compliance Requirements (Verified)

| Regulation | Scope | Data Fields Required | Implementation Notes |
|---|---|---|---|
| **UDISE+** | All recognized schools | PEN, Enrollment, Dropout rates | [udiseplus.gov.in](https://udiseplus.gov.in/) |
| **SARAL (MH)** | State Board schools | Student transfer, attendance | [student.maharashtra.gov.in](https://student.maharashtra.gov.in/) |
| **APAAR ID** | NEP 2020 compliance | 12-digit academic ID | [apaar.education.gov.in](https://apaar.education.gov.in/) |
| **DPDP Act 2023** | Student/Child data | Parental consent logs | [dpdpr.in](https://dpdpr.in/act/section-9) |
| **NEP 2020 HPC** | Holistic assessment | Multi-domain metrics | [parakh.ncert.gov.in/hpc](https://parakh.ncert.gov.in/hpc) |
| **CBSE Digital Payments** | Fee collection | UPI, BBPS, multiple gateways | [cbse.gov.in](https://www.cbse.gov.in/cbsenew/documents/Promoting_Digital_Payment_01102026.pdf) |
| **CBSE PARIKSHA SANGAM** | Exam management | Hall tickets, results, LOC | [cbse.gov.in](https://www.cbse.gov.in/cbsenew/it_exam.html) |
| **CISCE 2027 Exam** | ICSE/ISC results | Class 10, 12 timelines | May 2027 results date |

### 6.3. Technical Architecture Validation (Verified)

#### 6.3.1. Multi-Tenant PostgreSQL Design (Neon)
Three viable patterns emerge from [Neon's documentation](https://neon.com/docs/guides/multitenancy):
1. **Database-per-tenant** (Recommended for large schools) - Maximum isolation, per-school PostgreSQL database
2. **Shared-schema with RLS** - Row-level security via `school_id` with policies
3. **Schema-per-tenant** - Separate schemas (complex at scale)

Real-world implementation example: [YFT School System](https://github.com/Bosiakoba/YFT-SCHOOL-MANAGEMENT-SYSTEM) uses Flutter + Next.js + Cloudflare Workers with tenant isolation.

#### 6.3.2. Flutter Web + Node.js Stack Assessment
Validated by [ThinkSchool](https://www.thinkschool.live/) and [YFT School System](https://github.com/Bosiakoba/YFT-SCHOOL-MANAGEMENT-SYSTEM):
- Flutter Web handles UI layer with consistent experience
- Node.js/TypeScript API serves REST endpoints
- Neon PostgreSQL with RLS enables cost-effective multi-tenancy

#### 6.3.3. CBSE 2027 Exam Schedule (Verified)
- **Class 10 Exams**: February 16 - March 9, 2027 ([Date Sheet PDF](https://www.cbse.gov.in/cbsenew/documents/Datesheet_ClassX%20_XII_2027_Main_06112026.pdf))
- **Class 12 Exams**: February 16 - April 9, 2027
- **Results**: Class X (April 2027), Class XII (May 2027)
- **Hall Tickets**: Expected mid-November 2026

### 6.4. Payment Gateway Integration (Verified)

| Provider | CBSE Compliance | Integration Pattern |
|---|---|---|
| **HDFC SmartGateway** | ✓ | Webhook callbacks for auto-reconciliation |
| **Razorpay** | ✓ | UPI + auto-settlement flows |
| **Paytm** | ✓ | Standard PG integration |
| **ICICI PayPhi** | ✓ | Bank-native API (per Edupi case) |

### 6.5. Exam Management Requirements (Verified)

**CBSE**:
- **PARIKSHA SANGAM** portal handles all exam logistics
- ERP must export: List of Candidates (LOC), Hall tickets, Results
- [Emplotec integration](https://www.emplotec.com/school-erp/for/cbse) provides model

**ICSE/CISCE**:
- Results declared via [results.cisce.org](https://results.cisce.org/)
- Hall ticket publication typically 2-3 weeks before exam
- No public API; PDF/download based workflow

### 6.6. DPDP Act 2023 - Children's Data (Verified)

**Key Provisions per [Rule 10](https://dpdpr.in/rules/rule-10):**
- **Section 9**: Verifiable parental consent required for children under 18
- **Verification Methods**: Aadhaar OTP, DigiLocker token, or other government-issued identity verification
- **Exemption Timeline**: Rules fully enforceable from **May 13, 2027**
- **Penalty**: Up to ₹200 crore for violations

### 6.7. edumerge Architecture (Verified - Unique Insight)

**One Codebase, One Database** approach from [edumerge documentation](https://www.edumerge.com/blog/edumerge-scalability-architecture):
- All modules (ERP, College, HRMS, Finance) run on single codebase
- **edumergeOS** provides group-level governance with campus autonomy
- Eliminates data silos common in traditional school ERPs
- Trusted by 800+ institutions across 50+ Indian cities

---

## 7. UNRESOLVED QUESTIONS & DEPENDENCIES

1. **SARAL Direct API Access**: Need to contact Maharashtra Education Department for official API documentation. Current pathway is UDISE+ export -> SARAL sync.
2. **APAAR ID Generation Authority**: Research whether third-party ERPs can generate IDs or must defer to official APAAR portal.
3. **Flutter Web Performance at Scale**: Validate Neon RLS overhead with simulated 10,000+ concurrent users.

---

## 8. NEXT PHASE PRIORITIES

| Priority | Action Item | Owner |
|---|---|---|
| **P1** | Contact Maharashtra SARAL support team for API access protocol | Research Lead |
| **P2** | Deep-dive into 3 remaining competitors (Vawsum, MCB, edumerge) | Research Team |
| **P3** | Validate Flutter Web + Neon RLS performance benchmark | Tech Team |
| **P4** | Draft Module 01-03 detailed specifications | Product Team |

---

**Date of Report**: 2026-12-13
**Author**: EduNexa Research Team
**Version**: 1.0 (Deliverable 01 - Research Scope & Evidence Plan)