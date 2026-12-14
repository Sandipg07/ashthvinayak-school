# EduNexa Development Package
## Project Kickoff - Landing, Auth, Onboarding, Dashboard

---

## 1. PROJECT STRUCTURE

```
edu_nexa/
├── web/                          # Flutter Web entry points
│   ├── index.html
│   └── manifest.json
├── lib/
│   ├── main.dart                 # Application entry
│   ├── app.dart                  # MaterialApp configuration
│   ├── core/
│   │   ├── constants.dart        # App constants, routes
│   │   ├── theme.dart            # Material 3 theme
│   │   └── utils.dart            # Helper functions
│   ├── services/
│   │   ├── auth_service.dart     # Firebase Auth wrapper
│   │   ├── api_service.dart      # HTTP API client
│   │   ├── storage_service.dart  # Firebase Storage
│   │   └── validator.dart      # Form validation
│   ├── models/
│   │   ├── user.dart             # User model
│   │   ├── school.dart           # School model
│   │   ├── student.dart          # Student model
│   │   └── guardian.dart         # Guardian model
│   ├── providers/
│   │   ├── auth_provider.dart    # Authentication state
│   │   ├── school_provider.dart  # School data
│   │   └── user_provider.dart    # Current user state
│   ├── screens/
│   │   ├── landing/
│   │   ├── auth/
│   │   ├── onboarding/
│   │   └── dashboard/
│   └── widgets/
│       ├── common/               # Reusable components
│       └── forms/                # Form fields
├── assets/
│   ├── images/
│   ├── icons/
│   └── fonts/
├── test/
└── pubspec.yaml
```

---

## 2. KEY ARCHITECTURE DECISIONS (From PRD)

### 2.1. Technology Stack
```yaml
# pubspec.yaml dependencies
dependencies:
  flutter: ^3.19.0
  flutter_web: ^0.0.1
  firebase_core: ^2.28.0
  firebase_auth: ^4.12.0
  cloud_firestore: ^4.15.0
  firebase_storage: ^11.6.0
  http: ^1.2.0
  provider: ^6.1.0
  shared_preferences: ^2.2.0
```

### 2.2. Authentication Flow
```
Landing Page → Sign Up/Login → Firebase Auth → PIN Creation (1st login only) → Role-based Dashboard
```

### 2.3. Multi-Tenant Strategy
- Shared-schema with Row-Level Security (RLS)
- `school_id` included in all queries
- Tenant context set from Firebase ID token

---

## 3. IMPLEMENTATION STEPS

### **STEP 1: Landing Page**

**File**: `lib/screens/landing/landing_page.dart`

```dart
// Key components:
// - Hero section with app screenshot
// - Features list
// - CTAs: "Sign In" / "Sign Up" / "View Demo"
// - Footer with links
```

**Route**: `/`

---

### **STEP 2: Authentication Flow**

**Files**:
- `lib/screens/auth/login_page.dart`
- `lib/screens/auth/signup_page.dart`
- `services/auth_service.dart`

**Login Flow**:
1. Email/Password entry
2. Firebase Auth sign-in
3. Check if first login (no PIN set)
4. If new: Navigate to PIN setup
5. If existing: Navigate to dashboard

**Signup Flow**:
1. School registration form
2. Firebase Auth create user
3. Create school record in Firestore
4. Send verification email
5. Navigate to login

---

### **STEP 3: Security PIN Setup (First Login)**

**File**: `lib/screens/auth/pin_setup_page.dart`

**Requirements** (from DPDP compliance):
- 4-digit PIN
- Confirmation entry
- Cannot be numeric sequences (1234, 1111)
- Stored encrypted in Firestore

**Validation Rules**:
- Min 4, Max 4 digits
- Required for children's data access
- Can only be reset by admin

---

### **STEP 4: School Onboarding Forms**

**File**: `lib/screens/onboarding/onboarding_wizard.dart`

**Pages in Wizard**:
1. **Basic Info** - School name, display code, type
2. **Address** - With PIN code lookup (auto-fills state/district)
3. **Contact** - Email, phone, website
4. **Board** - CBSE, ICSE, State Board selection
5. **Recognition** - Affiliation details (optional)
6. **Review** - Summary, terms acceptance

**API Endpoints Needed**:
```
POST /api/schools              # Create school
GET  /api/boards               # Get available boards
POST /api/pin-lookup           # Address auto-fill
```

---

### **STEP 5: Dashboard**

**File**: `lib/screens/dashboard/dashboard_page.dart`

**Role-based Widgets**:

#### **Super Admin Dashboard**
- Total schools count
- Monthly revenue
- New registrations
- System health
- Pending approvals

#### **School Owner Dashboard**
- Total students
- Fee collection %
- Recent admissions
- Staff count
- Upcoming events

#### **Principal Dashboard**
- Class-wise strength
- Attendance trend
- Exam results
- Fee status
- Staff activities

---

## 4. DATABASE LAYER (Neon PostgreSQL)

### 4.1. Core Tables (First Phase)

```sql
-- schools table
CREATE TABLE schools (
    school_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    school_code VARCHAR(10) UNIQUE NOT NULL,
    display_code VARCHAR(10),
    school_name VARCHAR(200) NOT NULL,
    address JSONB,
    contact_info JSONB,
    board_affiliation VARCHAR(50),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT NOW(),
    superadmin_approved BOOLEAN DEFAULT false
);

-- users table
CREATE TABLE users (
    user_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    school_id UUID REFERENCES schools(school_id),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255),
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    phone VARCHAR(20),
    role_id UUID,
    status VARCHAR(20) DEFAULT 'pending',
    security_pin_set BOOLEAN DEFAULT false,
    last_login TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);

-- RLS Policy Example
CREATE POLICY tenant_isolation ON students
FOR ALL TO authenticated
USING (school_id = current_setting('app.current_school_id')::UUID);
```

---

## 5. API ENDPOINTS (First Phase)

### 5.1. Authentication Endpoints

```http
POST /api/v1/auth/signup
Request: {email, password, name, schoolCode}
Response: {userId, schoolId, requiresPinSetup: true}

POST /api/v1/auth/login
Request: {email, password}
Response: {idToken, userId, schoolId, requiresPinSetup: true/false}

POST /api/v1/auth/verify-pin
Request: {userId, pin}
Response: {success: true/false}
```

### 5.2. Onboarding Endpoints

```http
POST /api/v1/schools
Request: {name, code, address, contact, board}
Response: {schoolId, status: "pending_approval"}

GET /api/v1/boards
Response: ["CBSE", "ICSE", "Maharashtra State Board", ...]

POST /api/v1/pin-lookup
Request: {pinCode}
Response: {state, district, taluk}
```

### 5.3. Dashboard Endpoints

```http
GET /api/v1/dashboard/overview
Response: {
  studentCount: 500,
  feeCollectionRate: 85.5,
  pendingAdmissions: 12,
  monthlyRevenue: 125000
}
```

---

## 6. SECURITY IMPLEMENTATION

### 6.1. Firebase Security Rules

```javascript
// Firestore rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /schools/{schoolId} {
      allow read, write: if request.auth != null 
        && request.auth.token.school_id == schoolId;
    }
    match /students/{studentId} {
      allow read, write: if request.auth != null 
        && request.auth.token.school_id == resource.data.school_id;
    }
  }
}
```

### 6.2. Firebase Storage Rules

```javascript
service firebase.storage {
  match /b/{bucket}/o {
    match /school_documents/{schoolId}/{allPaths=**} {
      allow read, write: if request.auth != null
        && request.auth.token.school_id == schoolId;
    }
  }
}
```

---

## 7. TESTING STRATEGY

### 7.1. Unit Tests (First Module)

| Module | Test Count | Focus Areas |
|---|---|---|
| Auth Service | 15 | Login, signup, PIN validation |
| Validator | 20 | Form validation rules |
| API Service | 10 | HTTP methods, error handling |

### 7.2. Integration Tests

| Flow | Test Points |
|---|---|
| Login → Dashboard | Auth → Tenant context → Role routing |
| Signup → Onboarding | Registration → School creation → PIN setup |
| Onboarding completion | Multi-step validation → Data persistence |

### 7.3. Security Tests

| Test | Tool |
|---|---|
| RLS Bypass | Custom test scripts |
| Auth Bypass | Firebase emulator |
| Input Validation | OWASP ZAP |
| Rate Limiting | Artillery |

---

## 8. FIRST SPRINT GOALS

**Duration**: 2 weeks

**Deliverables**:
1. ✅ Landing page with CTAs
2. ✅ Login screen with Firebase integration
3. ✅ Signup screen with school registration
4. ✅ Security PIN setup flow
5. ✅ Basic dashboard with loading states
6. ✅ Error handling and validation
7. ✅ Unit tests for auth service

**Definition of Done**:
- All screens functional in web browser
- Firebase Auth working
- PIN creation/verification implemented
- User can log in and reach dashboard
- All unit tests passing (>80% coverage)

---

## 9. VERIFIED SOURCES

1. Firebase Auth: <https://firebase.google.com/docs/auth/web/email-link-authentication>
2. Flutter Web: <https://flutter.dev/web>
3. Firestore Security Rules: <https://firebase.google.com/docs/rules>
4. Neon RLS: <https://neon.com/docs/guides/row-level-security>
5. DPDP Act: <https://dpdpr.in/rules/rule-10>

---

**Ready for Development Start**
This package provides the implementation roadmap for the first 5 core screens: Landing → Auth → PIN → Onboarding → Dashboard. All technical decisions are aligned with the approved EDUNEXA PRD v2.0.