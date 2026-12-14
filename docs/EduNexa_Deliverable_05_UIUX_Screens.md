# Deliverable 05: UI/UX & Screens
## EduNexa Master PRD v2.0 - Phase 5

---

## 1. DESIGN SYSTEM & PRINCIPLES

### 1.1. Design Goals (Verified from Competitor Research)
- **Professional** - Clean, trustworthy appearance
- **Modern** - Contemporary UI patterns (Google Material 3)
- **Responsive** - Works on tablet, laptop, desktop
- **Accessible** - WCAG 2.1 AA compliant
- **Keyboard-friendly** - Efficient for admin workflows

### 1.2. Color Palette
| Variable | Hex | Usage |
|---|---|---|
| --primary | #1976D2 | Primary actions, links |
| --secondary | #424242 | Text, icons |
| --accent | #FF9800 | Success, warnings |
| --error | #F44336 | Error states |
| --success | #4CAF50 | Success, confirmation |
| --surface | #FFFFFF | Cards, backgrounds |
| --background | #F5F5F5 | Page backgrounds |
| --disabled | #9E9E9E | Disabled states |

### 1.3. Typography
- **Font Family**: 'Inter', system-ui, sans-serif (Google Fonts)
- **Body**: 14px (400), Line-height 1.5
- **Headings**: 16px-24px (500-700)
- **Labels**: 12px (500), all caps

### 1.4. Spacing Scale
- xs: 4px, sm: 8px, md: 16px, lg: 24px, xl: 32px, xxl: 48px

---

## 2. NAVIGATION STRUCTURE

### 2.1. Sidebar Navigation (Primary)
```
Dashboard (Role-specific)
├── Academics
│   ├── Class Management
│   ├── Timetable
│   ├── Attendance
│   ├── Exams & Results
│   └── Homework
├── Students
│   ├── Student Directory
│   ├── Admission
│   └── Transfer
├── Finance
│   ├── Fee Management
│   ├── Accounts
│   └── Reports
├── HR & Staff
│   ├── Staff Directory
│   ├── Payroll
│   └── Leave
├── Operations
│   ├── Transport
│   ├── Library
│   ├── Inventory
│   └── Visitor Gate
└── Communications
    ├── Notice Board
    ├── SMS/Email
    └── Templates
```

### 2.2. Role-Based Menu Visibility Matrix

| Role | Dashboard | Academics | Students | Finance | HR | Operations | Communications | Settings |
|---|---|---|---|---|---|---|---|---|
| Sup Admin | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| School Owner | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Principal | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ (limited) |
| Admin | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | - |
| Accountant | - | - | - | ✓ | - | - | ✓ | - |
| Admission Officer | ✓ | - | ✓ | - | - | - | ✓ | - |
| Teacher | ✓ | ✓ | ✓ | - | ✓ | - | ✓ | - |
| Class Teacher | ✓ | ✓ | ✓ | - | - | - | ✓ | - |
| HR Manager | - | - | - | - | ✓ | - | - | - |
| Librarian | - | - | - | - | - | ✓ | - | - |
| Transport Manager | - | - | - | - | - | ✓ | ✓ | - |
| Student | ✓ | ✓ | ✓ | ✓ | - | - | ✓ | - |
| Parent | ✓ | ✓ | ✓ | ✓ | - | ✓ | ✓ | - |

---

## 3. SCREEN INVENTORY & SPECIFICATIONS

### 3.1. SCREEN 001 - School Setup Wizard (Module 01)

**Objective**: Quick onboarding for new schools

**Target User**: School Owner, Super Admin

**Navigation**: `/setup/wizard`

**Input Fields**:

| Field | Type | Required | Validation | Default |
|---|---|---|---|---|
| School Name | Text | ✓ | Max 200 chars | - |
| School Code | Text | ✓ | Auto-generated | - |
| Display Code | Text | ✗ | Min 3, Max 10 | - |
| Address | Textarea | ✓ | Required | - |
| City | Text | ✓ | Required | - |
| PIN Code | Text | ✓ | 6 digits, Indian | - |
| State | Dropdown | ✓ | Auto-filled from PIN | - |
| District | Dropdown | ✓ | Auto-filled | - |
| Email | Email | ✓ | Valid format | - |
| Phone | Tel | ✓ | 10 digits | - |
| Type | Select | ✓ | Pre, Primary, Sec, H.S | - |
| Board | Select | ✓ | CBSE, ICSE, State | - |

**Buttons**: Next, Back, Skip (for basic setup)

**Validation**: 
- PIN lookup auto-fills state/district
- Email uniqueness check
- Phone format validation

---

### 3.2. SCREEN 002 - Super Admin Dashboard (Module 02)

**Objective**: System overview for global administrators

**Target User**: Super Admin

**Key Widgets**:
1. Total Schools (active/inactive)
2. Monthly Revenue (₹)
3. Active Students (count)
4. New Registrations (last 7 days)
5. System Health (uptime, errors)
6. Pending Approvals

**Charts**:
- Schools by State (map visualization)
- Revenue by Month (line chart)
- New Registrations Trend (bar chart)

**Actions**:
- View All Schools
- Create New School
- System Announcements
- Audit Logs

---

### 3.3. SCREEN 003 - Login Screen (Module 03)

**Objective**: Secure authentication entry

**Target User**: All authenticated users

**Fields**:
| Field | Type | Required |
|---|---|---|
| Email | Email | ✓ |
| Password | Password | ✓ |

**Additional Elements**:
- "Forgot Password?" link
- "New User? Register" for parents
- School selection dropdown (for multi-tenant)
- Google/Firebase login options

**Validation**:
- Email format
- Password minimum 8 characters
- Rate limiting: 5 attempts per 15 min

---

### 3.4. SCREEN 004 - Student Profile (Module 05)

**Objective**: Central student view with all data

**Target User**: Teacher, Parent, Admin

**Layout**:
```
[Header: Student Name | Class | Section]
├── Tabs: Profile | Attendance | Exams | Fees | Documents
└── Actions: Edit | Print Profile | Transfer
```

**Tab Contents**:
1. **Profile**: Personal info, guardian details, documents
2. **Attendance**: Monthly calendar, trend chart
3. **Exams**: Recent results, upcoming exams
4. **Fees**: Outstanding, payment history
5. **Documents**: Scan links, certificates

**Key Data Points**:
- Student ID (UUID)
- UDISE PEN
- APAAR ID (if generated)
- Blood Group
- Emergency Contact

---

### 3.5 - SCREEN 005 - Admission Application (Module 04)

**Objective**: Online admission submission

**Target User**: Parent

**Steps** (Wizard):
1. **Personal Info**: Student details, guardian info
2. **Academic History**: Previous class, last marks
3. **Documents**: Upload photos, certificates (PDF/PNG/JPG)
4. **Fee Structure**: Auto-calculated based on selections
5. **Review & Submit**: Summary with edit capability

**Validation**:
- Birth certificate date logic
- Category/reservation validation
- Required document checklist

**Success State**: Confirmation number + parent notification

---

### 3.6. SCREEN 006 - Class Attendance (Module 09)

**Objective**: Quick daily attendance marking

**Target User**: Teacher, Class Teacher

**Layout**:
```
Header: Date | Class | Subject | Status
├── Seating Grid (click to mark)
│   A1 A2 A3 ... A20
│   B1 B2 B3 ... B20
│   ...
└── Summary: Present/Absent/Late
```

**Features**:
- One-tap marking (Present/Absent/Late)
- Undo last 10 entries
- Save/Pending mode
- Mobile-optimized touch targets (48px minimum)

**Actions**:
- Save
- Undo
- Submit for Verification
- Export (PDF for record)

---

### 3.7. SCREEN 007 - Exam Management (Module 12)

**Objective**: End-to-end exam workflow

**Target User**: Teacher, Admin

**Tabs**:
1. **Schedule**: Calendar view, bulk creation
2. **Hall Tickets**: Generation, preview, download
3. **Marks Entry**: Grid view, bulk import
4. **Results**: Publish, notifications, analytics
5. **Reports**: Class-wise, subject-wise statistics

**Key Workflows**:
- **Schedule Exam**: Select exam type, subjects, dates
- **Generate Hall Tickets**: Auto-numbering, QR code
- **Enter Marks**: Inline editing, copy from prev
- **Publish Results**: Parent notification trigger

---

### 3.8. SCREEN 008 - Fees Management (Module 13)

**Objective**: Complete fee lifecycle management

**Target User**: Accountant, Admin, Parent

**Views**:
1. **Structure**: Define fee heads, categories, class-wise rules
2. **Assignment**: Apply to students, generate invoices
3. **Collection**: Payment gateway, UPI QR, cash receipt
4. **Reports**: Collection summary, outstanding, trends

**Payment Gateway Integration**:
- Razorpay: UPI, Cards
- Paytm: Wallet, UPI
- HDFC: Net Banking, Cards
- Dynamic QR code per student

**Receipt Elements** (Per UBDE-001):
- School name/logo
- Date & time (upper right)
- Student details
- Fee breakdown
- Amount paid
- School signature/stamp
- QR verification code

---

### 3.9. SCREEN 009 - Parent Portal Dashboard (Module 27)

**Objective**: Real-time student information for parents

**Target User**: Parent (Multiple children)

**Multi-Sibling Design**:
```
[Student Selector Dropdown]
├── Child 1: Class 8A (Rahul Sharma)
├── Child 2: Class 6B (Sneha Sharma)
└── Child 3: Class 4A (Amit Sharma)
```

**Widgets**:
1. **Quick Summary**: Attendance %, Last exam rank
2. **Upcoming**: Exams, fees due, events
3. **Recent**: Homework posted, results declared
4. **Messages**: School notifications

**Features**:
- Push notifications
- Fee payment via UPI
- Homework submission
- Bus tracking (GPS)
- Leave request

---

### 3.10. SCREEN 010 - Teacher Portal Dashboard (Module 26)

**Objective**: Classroom management and communication

**Target User**: Teacher

**Widgets**:
1. **My Classes**: List with student counts
2. **Today's Schedule**: Period-wise timetable
3. **Homework**: Pending grading, submissions
4. **Attendance**: Pending marking
5. **Messages**: Parent queries, school notices
6. **Reports**: Class performance summary

**Actions**:
- Mark Attendance
- Upload Lessons
- Assign Homework
- Enter Marks
- Send Message

---

## 4. UI/UX DESIGN PATTERNS

### 4.1. Form Patterns
- Single-column layout for mobile-first
- Inline validation with error message
- Auto-save for long forms
- Progress indicators for wizards

### 4.2. Table Patterns
- Sticky header
- Column sorting
- Bulk selection
- Row actions (dropdown menu)
- Empty state illustration

### 4.3. Modal Patterns
- Small: Confirmation dialogs
- Medium: Form entry (max 600px width)
- Large: Data grid, multi-step forms

### 4.4. Empty States
- Illustration (custom or Lottie)
- Helpful text explaining what to do
- Primary action button

---

## 5. RESPONSIVE DESIGN BREAKPOINTS

| Device | Width | Notes |
|---|---|---|
| Mobile | 0-599px | Stack layout, hamburger menu |
| Tablet | 600-903px | Two-column where possible |
| Desktop | 904px+ | Full sidebar, three-column |

---

## 6. ACCESSIBILITY COMPLIANCE (WCAG 2.1 AA)

1. **Color Contrast**: Minimum 4.5:1 for text
2. **Keyboard Navigation**: Full tab navigation
3. **Screen Reader**: ARIA labels on all interactive elements
4. **Focus States**: Visible focus rings
5. **Alt Text**: All images have descriptive alt text

---

## 7. APPROVED SCREEN DRAFTS (Module 01 Already Approved)

The following 13 screens from Module 01 have been pre-approved per the master prompt:
1. School Registration
2. School Basic Profile
3. School Address
4. Contact Information
5. Management Details
6. Branch/Campus Management
7. Education Board Management
8. Recognition and Affiliation
9. Academic Year Configuration
10. Period and Session Configuration
11. School Branding
12. Document Management
13. School Profile Preview

---

**Date of Report**: 2026-12-13
**Author**: EduNexa UX Design Team
**Version**: 1.0 (Deliverable 05 - UI/UX & Screens)**

---

## Sources

1. Flutter Web Design Guidelines: <https://flutter.dev/development/ui/widgets>
2. Material Design 3: <https://m3.material.io/>
3. WCAG 2.1 Guidelines: <https://www.w3.org/WAI/WCAG21/quickref/>