CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS schools (
  school_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_code varchar(20) NOT NULL UNIQUE,
  school_name varchar(200) NOT NULL,
  board_affiliation varchar(40) NOT NULL DEFAULT 'unconfigured',
  school_type varchar(40),
  status varchar(24) NOT NULL DEFAULT 'pending_approval'
    CHECK (status IN ('pending_approval', 'active', 'suspended', 'closed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- This table is the identity-to-tenant lookup source. API queries require both
-- the verified Firebase UID and the selected school ID; it contains no student data.
CREATE TABLE IF NOT EXISTS school_memberships (
  membership_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  firebase_uid text NOT NULL,
  role varchar(40) NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'active'
    CHECK (status IN ('invited', 'active', 'suspended', 'removed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, firebase_uid)
);
CREATE INDEX IF NOT EXISTS school_memberships_user_idx
  ON school_memberships (firebase_uid, school_id) WHERE status = 'active';

CREATE TABLE IF NOT EXISTS school_branches (
  branch_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  branch_code varchar(20) NOT NULL,
  branch_name varchar(160) NOT NULL,
  address jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, branch_id),
  UNIQUE (school_id, branch_code)
);

CREATE TABLE IF NOT EXISTS academic_years (
  academic_year_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  label varchar(40) NOT NULL,
  starts_on date NOT NULL,
  ends_on date NOT NULL,
  is_current boolean NOT NULL DEFAULT false,
  CHECK (ends_on > starts_on),
  UNIQUE (school_id, academic_year_id),
  UNIQUE (school_id, label)
);

CREATE TABLE IF NOT EXISTS classes (
  class_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  academic_year_id uuid NOT NULL,
  branch_id uuid,
  name varchar(80) NOT NULL,
  section varchar(20) NOT NULL DEFAULT 'A',
  capacity integer CHECK (capacity IS NULL OR capacity > 0),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, class_id),
  UNIQUE (school_id, academic_year_id, name, section),
  FOREIGN KEY (school_id, academic_year_id) REFERENCES academic_years(school_id, academic_year_id),
  FOREIGN KEY (school_id, branch_id) REFERENCES school_branches(school_id, branch_id)
);

CREATE TABLE IF NOT EXISTS students (
  student_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  branch_id uuid,
  class_id uuid,
  enrollment_number varchar(30) GENERATED ALWAYS AS ('EN-' || upper(substr(replace(student_id::text, '-', ''), 1, 12))) STORED,
  admission_number varchar(30),
  first_name varchar(100) NOT NULL,
  last_name varchar(100) NOT NULL DEFAULT '',
  date_of_birth date NOT NULL,
  gender varchar(20) NOT NULL CHECK (gender IN ('female', 'male', 'other', 'unspecified')),
  status varchar(20) NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'inactive', 'graduated', 'transferred', 'withdrawn')),
  created_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, student_id),
  UNIQUE (school_id, enrollment_number),
  UNIQUE (school_id, admission_number),
  FOREIGN KEY (school_id, branch_id) REFERENCES school_branches(school_id, branch_id),
  FOREIGN KEY (school_id, class_id) REFERENCES classes(school_id, class_id)
);
CREATE INDEX IF NOT EXISTS students_school_name_idx ON students(school_id, last_name, first_name);

CREATE TABLE IF NOT EXISTS guardians (
  guardian_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  full_name varchar(150) NOT NULL,
  email varchar(255),
  primary_phone varchar(20),
  address text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, guardian_id)
);

CREATE TABLE IF NOT EXISTS student_guardians (
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  student_id uuid NOT NULL,
  guardian_id uuid NOT NULL,
  relation_type varchar(30) NOT NULL,
  is_primary boolean NOT NULL DEFAULT false,
  consent_status varchar(20) NOT NULL DEFAULT 'pending'
    CHECK (consent_status IN ('pending', 'verified', 'revoked', 'not_required')),
  consent_recorded_at timestamptz,
  PRIMARY KEY (school_id, student_id, guardian_id),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id) ON DELETE CASCADE,
  FOREIGN KEY (school_id, guardian_id) REFERENCES guardians(school_id, guardian_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS admissions (
  admission_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  application_number varchar(20) GENERATED ALWAYS AS ('ADM-' || upper(substr(replace(admission_id::text, '-', ''), 1, 10))) STORED,
  child_name varchar(200) NOT NULL,
  guardian_name varchar(150) NOT NULL,
  applying_for varchar(50) NOT NULL,
  source varchar(30) NOT NULL DEFAULT 'other'
    CHECK (source IN ('website', 'walk_in', 'referral', 'phone', 'other')),
  status varchar(30) NOT NULL DEFAULT 'new'
    CHECK (status IN ('new', 'in_review', 'needs_documents', 'ready_for_review', 'approved', 'rejected', 'withdrawn', 'confirmed')),
  student_id uuid,
  created_by text NOT NULL,
  submitted_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, admission_id),
  UNIQUE (school_id, application_number),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id)
);
CREATE INDEX IF NOT EXISTS admissions_school_status_idx ON admissions(school_id, status, submitted_at DESC);

CREATE TABLE IF NOT EXISTS admission_documents (
  admission_document_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  admission_id uuid NOT NULL,
  document_type varchar(50) NOT NULL,
  storage_path text,
  status varchar(20) NOT NULL DEFAULT 'requested'
    CHECK (status IN ('requested', 'received', 'verified', 'rejected')),
  reviewed_by text,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (school_id, admission_id) REFERENCES admissions(school_id, admission_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS attendance_records (
  attendance_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  student_id uuid NOT NULL,
  attendance_date date NOT NULL,
  status varchar(20) NOT NULL CHECK (status IN ('present', 'absent', 'late', 'excused')),
  marked_by text NOT NULL,
  note text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, student_id, attendance_date),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS attendance_school_date_idx ON attendance_records(school_id, attendance_date DESC);

CREATE TABLE IF NOT EXISTS fee_structures (
  fee_structure_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  academic_year_id uuid,
  name varchar(120) NOT NULL,
  amount_paise bigint NOT NULL CHECK (amount_paise >= 0),
  currency char(3) NOT NULL DEFAULT 'INR',
  due_on date,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, fee_structure_id),
  FOREIGN KEY (school_id, academic_year_id) REFERENCES academic_years(school_id, academic_year_id)
);

CREATE TABLE IF NOT EXISTS fee_accounts (
  fee_account_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  student_id uuid NOT NULL,
  fee_structure_id uuid NOT NULL,
  amount_due_paise bigint NOT NULL CHECK (amount_due_paise >= 0),
  amount_paid_paise bigint NOT NULL DEFAULT 0 CHECK (amount_paid_paise >= 0),
  status varchar(20) NOT NULL DEFAULT 'due' CHECK (status IN ('due', 'partial', 'paid', 'waived')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, fee_account_id),
  CHECK (amount_paid_paise <= amount_due_paise OR status = 'waived'),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id),
  FOREIGN KEY (school_id, fee_structure_id) REFERENCES fee_structures(school_id, fee_structure_id)
);

CREATE TABLE IF NOT EXISTS fee_transactions (
  fee_transaction_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  fee_account_id uuid NOT NULL,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  currency char(3) NOT NULL DEFAULT 'INR',
  payment_method varchar(30) NOT NULL CHECK (payment_method IN ('cash', 'bank_transfer', 'upi', 'card', 'gateway')),
  provider_reference text,
  idempotency_key text,
  status varchar(20) NOT NULL DEFAULT 'recorded' CHECK (status IN ('pending', 'recorded', 'failed', 'refunded', 'reversed')),
  recorded_by text NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, fee_transaction_id),
  UNIQUE (school_id, idempotency_key),
  FOREIGN KEY (school_id, fee_account_id) REFERENCES fee_accounts(school_id, fee_account_id)
);

CREATE TABLE IF NOT EXISTS audit_logs (
  audit_log_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  actor_firebase_uid text NOT NULL,
  action varchar(100) NOT NULL,
  entity_type varchar(60) NOT NULL,
  entity_id uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS audit_school_created_idx ON audit_logs(school_id, created_at DESC);

DO $$
DECLARE
  tenant_table text;
BEGIN
  FOREACH tenant_table IN ARRAY ARRAY[
    'schools', 'school_branches', 'academic_years', 'classes', 'students',
    'guardians', 'student_guardians', 'admissions', 'admission_documents',
    'attendance_records', 'fee_structures', 'fee_accounts', 'fee_transactions',
    'audit_logs'
  ] LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', tenant_table);
    EXECUTE format('ALTER TABLE %I FORCE ROW LEVEL SECURITY', tenant_table);
    EXECUTE format(
      'CREATE POLICY tenant_isolation ON %I USING (school_id = NULLIF(current_setting(''app.current_school_id'', true), '''')::uuid) WITH CHECK (school_id = NULLIF(current_setting(''app.current_school_id'', true), '''')::uuid)',
      tenant_table
    );
  END LOOP;
END $$;
