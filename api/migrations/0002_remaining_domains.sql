-- Tenant-owned data foundations for the remaining EduNexa PRD modules.
-- Provider credentials and delivery/processing workers remain environment-owned.

CREATE TABLE IF NOT EXISTS leave_requests (
  leave_request_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  student_id uuid NOT NULL,
  starts_on date NOT NULL,
  ends_on date NOT NULL,
  reason text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'cancelled')),
  requested_by text NOT NULL,
  reviewed_by text,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (ends_on >= starts_on),
  UNIQUE (school_id, leave_request_id),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id)
);

CREATE TABLE IF NOT EXISTS attendance_corrections (
  correction_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  student_id uuid NOT NULL,
  attendance_date date NOT NULL,
  requested_status varchar(20) NOT NULL CHECK (requested_status IN ('present', 'absent', 'late', 'excused')),
  reason text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  requested_by text NOT NULL,
  reviewed_by text,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, correction_id),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id)
);

CREATE TABLE IF NOT EXISTS subjects (
  subject_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  academic_year_id uuid NOT NULL,
  name varchar(120) NOT NULL,
  code varchar(30),
  category varchar(30) NOT NULL DEFAULT 'core' CHECK (category IN ('core', 'elective', 'co_scholastic')),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, subject_id),
  UNIQUE (school_id, academic_year_id, name),
  FOREIGN KEY (school_id, academic_year_id) REFERENCES academic_years(school_id, academic_year_id)
);

CREATE TABLE IF NOT EXISTS class_subjects (
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  class_id uuid NOT NULL,
  subject_id uuid NOT NULL,
  teacher_firebase_uid text,
  PRIMARY KEY (school_id, class_id, subject_id),
  FOREIGN KEY (school_id, class_id) REFERENCES classes(school_id, class_id) ON DELETE CASCADE,
  FOREIGN KEY (school_id, subject_id) REFERENCES subjects(school_id, subject_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS timetable_periods (
  period_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  label varchar(60) NOT NULL,
  starts_at time NOT NULL,
  ends_at time NOT NULL,
  period_type varchar(20) NOT NULL DEFAULT 'lesson' CHECK (period_type IN ('lesson', 'break', 'assembly')),
  CHECK (ends_at > starts_at),
  UNIQUE (school_id, period_id),
  UNIQUE (school_id, label)
);

CREATE TABLE IF NOT EXISTS timetable_entries (
  timetable_entry_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  class_id uuid NOT NULL,
  subject_id uuid NOT NULL,
  period_id uuid NOT NULL,
  weekday smallint NOT NULL CHECK (weekday BETWEEN 1 AND 7),
  room varchar(80),
  teacher_firebase_uid text,
  UNIQUE (school_id, timetable_entry_id),
  UNIQUE (school_id, class_id, weekday, period_id),
  FOREIGN KEY (school_id, class_id) REFERENCES classes(school_id, class_id) ON DELETE CASCADE,
  FOREIGN KEY (school_id, subject_id) REFERENCES subjects(school_id, subject_id),
  FOREIGN KEY (school_id, period_id) REFERENCES timetable_periods(school_id, period_id)
);

CREATE TABLE IF NOT EXISTS exams (
  exam_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  academic_year_id uuid NOT NULL,
  name varchar(120) NOT NULL,
  starts_on date NOT NULL,
  ends_on date NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'scheduled', 'marks_entry', 'published', 'cancelled')),
  created_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (ends_on >= starts_on),
  UNIQUE (school_id, exam_id),
  FOREIGN KEY (school_id, academic_year_id) REFERENCES academic_years(school_id, academic_year_id)
);

CREATE TABLE IF NOT EXISTS exam_results (
  exam_result_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  exam_id uuid NOT NULL,
  student_id uuid NOT NULL,
  subject_id uuid NOT NULL,
  max_marks numeric(7,2) NOT NULL CHECK (max_marks > 0),
  marks numeric(7,2) CHECK (marks >= 0 AND marks <= max_marks),
  verified_by text,
  published_at timestamptz,
  UNIQUE (school_id, exam_result_id),
  UNIQUE (school_id, exam_id, student_id, subject_id),
  FOREIGN KEY (school_id, exam_id) REFERENCES exams(school_id, exam_id) ON DELETE CASCADE,
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id),
  FOREIGN KEY (school_id, subject_id) REFERENCES subjects(school_id, subject_id)
);

CREATE TABLE IF NOT EXISTS assignments (
  assignment_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  class_id uuid NOT NULL,
  subject_id uuid NOT NULL,
  title varchar(200) NOT NULL,
  instructions text,
  due_at timestamptz,
  created_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, assignment_id),
  FOREIGN KEY (school_id, class_id) REFERENCES classes(school_id, class_id),
  FOREIGN KEY (school_id, subject_id) REFERENCES subjects(school_id, subject_id)
);

CREATE TABLE IF NOT EXISTS assignment_submissions (
  submission_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  assignment_id uuid NOT NULL,
  student_id uuid NOT NULL,
  submission_text text,
  storage_path text,
  score numeric(7,2),
  feedback text,
  submitted_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, assignment_id, student_id),
  FOREIGN KEY (school_id, assignment_id) REFERENCES assignments(school_id, assignment_id) ON DELETE CASCADE,
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id)
);

CREATE TABLE IF NOT EXISTS staff (
  staff_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  firebase_uid text,
  employee_number varchar(40),
  full_name varchar(160) NOT NULL,
  email varchar(255),
  primary_phone varchar(20),
  designation varchar(100),
  status varchar(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'on_leave', 'exited')),
  joined_on date,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, staff_id),
  UNIQUE (school_id, employee_number)
);

CREATE TABLE IF NOT EXISTS staff_leave_requests (
  staff_leave_request_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  staff_id uuid NOT NULL,
  starts_on date NOT NULL,
  ends_on date NOT NULL,
  reason text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'cancelled')),
  reviewed_by text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (ends_on >= starts_on),
  UNIQUE (school_id, staff_leave_request_id),
  FOREIGN KEY (school_id, staff_id) REFERENCES staff(school_id, staff_id)
);

CREATE TABLE IF NOT EXISTS salary_structures (
  salary_structure_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  staff_id uuid NOT NULL,
  base_salary_paise bigint NOT NULL CHECK (base_salary_paise >= 0),
  allowances jsonb NOT NULL DEFAULT '{}'::jsonb,
  deductions jsonb NOT NULL DEFAULT '{}'::jsonb,
  effective_from date NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  UNIQUE (school_id, salary_structure_id),
  FOREIGN KEY (school_id, staff_id) REFERENCES staff(school_id, staff_id)
);

CREATE TABLE IF NOT EXISTS payroll_runs (
  payroll_run_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  period_start date NOT NULL,
  period_end date NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'approved', 'paid', 'cancelled')),
  created_by text NOT NULL,
  approved_by text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (period_end >= period_start),
  UNIQUE (school_id, payroll_run_id),
  UNIQUE (school_id, period_start, period_end)
);

CREATE TABLE IF NOT EXISTS payroll_entries (
  payroll_entry_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  payroll_run_id uuid NOT NULL,
  staff_id uuid NOT NULL,
  gross_paise bigint NOT NULL CHECK (gross_paise >= 0),
  deductions_paise bigint NOT NULL DEFAULT 0 CHECK (deductions_paise >= 0),
  net_paise bigint NOT NULL CHECK (net_paise >= 0),
  status varchar(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'paid', 'held')),
  UNIQUE (school_id, payroll_run_id, staff_id),
  FOREIGN KEY (school_id, payroll_run_id) REFERENCES payroll_runs(school_id, payroll_run_id) ON DELETE CASCADE,
  FOREIGN KEY (school_id, staff_id) REFERENCES staff(school_id, staff_id)
);

CREATE TABLE IF NOT EXISTS books (
  book_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  isbn varchar(20),
  title varchar(240) NOT NULL,
  author varchar(160),
  category varchar(100),
  total_copies integer NOT NULL DEFAULT 1 CHECK (total_copies >= 0),
  available_copies integer NOT NULL DEFAULT 1 CHECK (available_copies >= 0 AND available_copies <= total_copies),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, book_id)
);

CREATE TABLE IF NOT EXISTS library_loans (
  library_loan_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  book_id uuid NOT NULL,
  student_id uuid,
  staff_id uuid,
  issued_at timestamptz NOT NULL DEFAULT now(),
  due_on date NOT NULL,
  returned_at timestamptz,
  fine_paise bigint NOT NULL DEFAULT 0 CHECK (fine_paise >= 0),
  CHECK ((student_id IS NOT NULL)::int + (staff_id IS NOT NULL)::int = 1),
  UNIQUE (school_id, library_loan_id),
  FOREIGN KEY (school_id, book_id) REFERENCES books(school_id, book_id),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id),
  FOREIGN KEY (school_id, staff_id) REFERENCES staff(school_id, staff_id)
);

CREATE TABLE IF NOT EXISTS vehicles (
  vehicle_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  registration_number varchar(30) NOT NULL,
  capacity integer NOT NULL CHECK (capacity > 0),
  insurance_expires_on date,
  fitness_expires_on date,
  status varchar(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'maintenance', 'retired')),
  UNIQUE (school_id, vehicle_id),
  UNIQUE (school_id, registration_number)
);

CREATE TABLE IF NOT EXISTS transport_routes (
  route_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  vehicle_id uuid,
  name varchar(120) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  UNIQUE (school_id, route_id),
  FOREIGN KEY (school_id, vehicle_id) REFERENCES vehicles(school_id, vehicle_id)
);

CREATE TABLE IF NOT EXISTS transport_stops (
  stop_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  route_id uuid NOT NULL,
  name varchar(140) NOT NULL,
  sequence integer NOT NULL CHECK (sequence > 0),
  arrival_time time,
  UNIQUE (school_id, stop_id),
  UNIQUE (school_id, route_id, sequence),
  FOREIGN KEY (school_id, route_id) REFERENCES transport_routes(school_id, route_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS transport_assignments (
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  student_id uuid NOT NULL,
  route_id uuid NOT NULL,
  stop_id uuid NOT NULL,
  starts_on date NOT NULL DEFAULT CURRENT_DATE,
  ends_on date,
  PRIMARY KEY (school_id, student_id),
  CHECK (ends_on IS NULL OR ends_on >= starts_on),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id),
  FOREIGN KEY (school_id, route_id) REFERENCES transport_routes(school_id, route_id),
  FOREIGN KEY (school_id, stop_id) REFERENCES transport_stops(school_id, stop_id)
);

CREATE TABLE IF NOT EXISTS inventory_items (
  item_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  sku varchar(60),
  name varchar(180) NOT NULL,
  category varchar(100),
  unit varchar(30) NOT NULL DEFAULT 'unit',
  quantity numeric(12,2) NOT NULL DEFAULT 0 CHECK (quantity >= 0),
  reorder_level numeric(12,2) NOT NULL DEFAULT 0 CHECK (reorder_level >= 0),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, item_id),
  UNIQUE (school_id, sku)
);

CREATE TABLE IF NOT EXISTS stock_transactions (
  stock_transaction_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  item_id uuid NOT NULL,
  quantity_delta numeric(12,2) NOT NULL CHECK (quantity_delta <> 0),
  reason varchar(40) NOT NULL,
  reference text,
  recorded_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, stock_transaction_id),
  FOREIGN KEY (school_id, item_id) REFERENCES inventory_items(school_id, item_id)
);

CREATE TABLE IF NOT EXISTS visitors (
  visitor_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  full_name varchar(160) NOT NULL,
  phone varchar(20),
  organization varchar(160),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, visitor_id)
);

CREATE TABLE IF NOT EXISTS visits (
  visit_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  visitor_id uuid NOT NULL,
  host_name varchar(160),
  purpose text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'expected' CHECK (status IN ('expected', 'checked_in', 'checked_out', 'cancelled')),
  checked_in_at timestamptz,
  checked_out_at timestamptz,
  recorded_by text NOT NULL,
  UNIQUE (school_id, visit_id),
  FOREIGN KEY (school_id, visitor_id) REFERENCES visitors(school_id, visitor_id)
);

CREATE TABLE IF NOT EXISTS notifications (
  notification_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  title varchar(180) NOT NULL,
  body text NOT NULL,
  audience varchar(30) NOT NULL CHECK (audience IN ('all', 'parents', 'students', 'staff', 'class')),
  class_id uuid,
  created_by text NOT NULL,
  publish_at timestamptz,
  status varchar(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'scheduled', 'published', 'cancelled')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, notification_id),
  FOREIGN KEY (school_id, class_id) REFERENCES classes(school_id, class_id)
);

CREATE TABLE IF NOT EXISTS communication_logs (
  communication_log_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  notification_id uuid,
  channel varchar(20) NOT NULL CHECK (channel IN ('in_app', 'email', 'sms', 'whatsapp', 'push')),
  recipient_reference text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'sent', 'failed', 'delivered')),
  provider_reference text,
  error_code text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, communication_log_id),
  FOREIGN KEY (school_id, notification_id) REFERENCES notifications(school_id, notification_id)
);

CREATE TABLE IF NOT EXISTS document_templates (
  document_template_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  name varchar(140) NOT NULL,
  document_type varchar(50) NOT NULL,
  template_body jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_active boolean NOT NULL DEFAULT true,
  created_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, document_template_id)
);

CREATE TABLE IF NOT EXISTS generated_documents (
  generated_document_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  document_template_id uuid,
  student_id uuid,
  document_type varchar(50) NOT NULL,
  storage_path text NOT NULL,
  verification_code varchar(40) NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'issued' CHECK (status IN ('issued', 'revoked')),
  generated_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, generated_document_id),
  UNIQUE (verification_code),
  FOREIGN KEY (school_id, document_template_id) REFERENCES document_templates(school_id, document_template_id),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id)
);

CREATE TABLE IF NOT EXISTS system_settings (
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  setting_key varchar(100) NOT NULL,
  value jsonb NOT NULL,
  updated_by text NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (school_id, setting_key)
);

CREATE TABLE IF NOT EXISTS integration_configs (
  integration_config_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  provider varchar(80) NOT NULL,
  purpose varchar(80) NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'unconfigured' CHECK (status IN ('unconfigured', 'configured', 'paused', 'error')),
  public_config jsonb NOT NULL DEFAULT '{}'::jsonb,
  secret_reference text,
  last_checked_at timestamptz,
  last_error_code text,
  updated_by text NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, integration_config_id),
  UNIQUE (school_id, provider, purpose)
);

CREATE TABLE IF NOT EXISTS reports_cache (
  report_cache_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  report_type varchar(80) NOT NULL,
  filters jsonb NOT NULL DEFAULT '{}'::jsonb,
  result jsonb NOT NULL DEFAULT '{}'::jsonb,
  generated_by text NOT NULL,
  generated_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz,
  UNIQUE (school_id, report_cache_id)
);

CREATE TABLE IF NOT EXISTS audit_events (
  audit_event_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  actor_firebase_uid text NOT NULL,
  action varchar(100) NOT NULL,
  entity_type varchar(60) NOT NULL,
  entity_id uuid,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  request_id uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);

DO $$
DECLARE tenant_table text;
BEGIN
  FOREACH tenant_table IN ARRAY ARRAY[
    'leave_requests', 'attendance_corrections', 'subjects', 'class_subjects',
    'timetable_periods', 'timetable_entries', 'exams', 'exam_results',
    'assignments', 'assignment_submissions', 'staff', 'staff_leave_requests',
    'salary_structures', 'payroll_runs', 'payroll_entries', 'books', 'library_loans',
    'vehicles', 'transport_routes', 'transport_stops', 'transport_assignments',
    'inventory_items', 'stock_transactions', 'visitors', 'visits', 'notifications',
    'communication_logs', 'document_templates', 'generated_documents',
    'system_settings', 'integration_configs', 'reports_cache', 'audit_events'
  ] LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', tenant_table);
    EXECUTE format('ALTER TABLE %I FORCE ROW LEVEL SECURITY', tenant_table);
    EXECUTE format(
      'CREATE POLICY tenant_isolation ON %I USING (school_id = NULLIF(current_setting(''app.current_school_id'', true), '''')::uuid) WITH CHECK (school_id = NULLIF(current_setting(''app.current_school_id'', true), '''')::uuid)',
      tenant_table
    );
  END LOOP;
END $$;

CREATE INDEX IF NOT EXISTS notifications_school_status_idx ON notifications(school_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS visits_school_status_idx ON visits(school_id, status, checked_in_at DESC);
CREATE INDEX IF NOT EXISTS audit_events_school_created_idx ON audit_events(school_id, created_at DESC);
