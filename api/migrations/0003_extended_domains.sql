-- Additional entity foundations from the PRD. These tables require domain APIs and
-- school-specific policy before the corresponding modules can be called complete.

CREATE TABLE IF NOT EXISTS fee_receipts (
  fee_receipt_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  fee_transaction_id uuid NOT NULL,
  receipt_number varchar(40) NOT NULL,
  issued_at timestamptz NOT NULL DEFAULT now(),
  issued_by text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'issued' CHECK (status IN ('issued', 'voided')),
  UNIQUE (school_id, fee_receipt_id), UNIQUE (school_id, receipt_number),
  FOREIGN KEY (school_id, fee_transaction_id) REFERENCES fee_transactions(school_id, fee_transaction_id)
);

CREATE TABLE IF NOT EXISTS financial_accounts (
  financial_account_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  code varchar(40) NOT NULL,
  name varchar(160) NOT NULL,
  account_type varchar(30) NOT NULL CHECK (account_type IN ('asset', 'liability', 'equity', 'income', 'expense')),
  parent_account_id uuid,
  is_active boolean NOT NULL DEFAULT true,
  UNIQUE (school_id, financial_account_id), UNIQUE (school_id, code),
  FOREIGN KEY (school_id, parent_account_id) REFERENCES financial_accounts(school_id, financial_account_id)
);

CREATE TABLE IF NOT EXISTS financial_transactions (
  financial_transaction_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  financial_account_id uuid NOT NULL,
  transaction_date date NOT NULL DEFAULT CURRENT_DATE,
  direction varchar(10) NOT NULL CHECK (direction IN ('debit', 'credit')),
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  description text NOT NULL,
  reference text,
  recorded_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, financial_transaction_id),
  FOREIGN KEY (school_id, financial_account_id) REFERENCES financial_accounts(school_id, financial_account_id)
);

CREATE TABLE IF NOT EXISTS bank_reconciliations (
  bank_reconciliation_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  financial_account_id uuid NOT NULL,
  period_start date NOT NULL,
  period_end date NOT NULL,
  statement_balance_paise bigint NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'reviewed', 'reconciled')),
  reviewed_by text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (period_end >= period_start),
  UNIQUE (school_id, bank_reconciliation_id),
  FOREIGN KEY (school_id, financial_account_id) REFERENCES financial_accounts(school_id, financial_account_id)
);

CREATE TABLE IF NOT EXISTS question_bank_items (
  question_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  subject_id uuid NOT NULL,
  prompt text NOT NULL,
  question_type varchar(20) NOT NULL CHECK (question_type IN ('mcq', 'short', 'long', 'numerical')),
  difficulty varchar(20) NOT NULL CHECK (difficulty IN ('beginner', 'intermediate', 'advanced')),
  marks numeric(7,2) NOT NULL CHECK (marks > 0),
  answer_key jsonb,
  created_by text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'approved', 'archived')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, question_id),
  FOREIGN KEY (school_id, subject_id) REFERENCES subjects(school_id, subject_id)
);

CREATE TABLE IF NOT EXISTS paper_templates (
  paper_template_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  subject_id uuid NOT NULL,
  name varchar(140) NOT NULL,
  total_marks numeric(7,2) NOT NULL CHECK (total_marks > 0),
  blueprint jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_by text NOT NULL,
  UNIQUE (school_id, paper_template_id),
  FOREIGN KEY (school_id, subject_id) REFERENCES subjects(school_id, subject_id)
);

CREATE TABLE IF NOT EXISTS exam_papers (
  exam_paper_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  exam_id uuid NOT NULL,
  paper_template_id uuid,
  title varchar(180) NOT NULL,
  question_ids uuid[] NOT NULL DEFAULT '{}',
  status varchar(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'review', 'approved', 'released')),
  created_by text NOT NULL,
  approved_by text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, exam_paper_id),
  FOREIGN KEY (school_id, exam_id) REFERENCES exams(school_id, exam_id),
  FOREIGN KEY (school_id, paper_template_id) REFERENCES paper_templates(school_id, paper_template_id)
);

CREATE TABLE IF NOT EXISTS lesson_plans (
  lesson_plan_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  class_id uuid NOT NULL,
  subject_id uuid NOT NULL,
  title varchar(180) NOT NULL,
  content jsonb NOT NULL DEFAULT '{}'::jsonb,
  planned_for date,
  created_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, lesson_plan_id),
  FOREIGN KEY (school_id, class_id) REFERENCES classes(school_id, class_id),
  FOREIGN KEY (school_id, subject_id) REFERENCES subjects(school_id, subject_id)
);

CREATE TABLE IF NOT EXISTS learning_materials (
  learning_material_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  class_id uuid NOT NULL,
  subject_id uuid NOT NULL,
  title varchar(180) NOT NULL,
  material_type varchar(20) NOT NULL CHECK (material_type IN ('file', 'video', 'link')),
  storage_path text,
  external_url text,
  published_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, learning_material_id),
  FOREIGN KEY (school_id, class_id) REFERENCES classes(school_id, class_id),
  FOREIGN KEY (school_id, subject_id) REFERENCES subjects(school_id, subject_id)
);

CREATE TABLE IF NOT EXISTS website_pages (
  website_page_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  slug varchar(100) NOT NULL,
  title varchar(180) NOT NULL,
  content jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_published boolean NOT NULL DEFAULT false,
  updated_by text NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, website_page_id), UNIQUE (school_id, slug)
);

CREATE TABLE IF NOT EXISTS media_gallery (
  media_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  title varchar(180),
  storage_path text NOT NULL,
  media_type varchar(20) NOT NULL CHECK (media_type IN ('image', 'video')),
  is_public boolean NOT NULL DEFAULT false,
  uploaded_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, media_id)
);

CREATE TABLE IF NOT EXISTS student_portal_sessions (
  student_portal_session_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  student_id uuid NOT NULL,
  firebase_uid text NOT NULL,
  verified_at timestamptz NOT NULL DEFAULT now(),
  status varchar(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked')),
  UNIQUE (school_id, student_portal_session_id), UNIQUE (school_id, firebase_uid),
  FOREIGN KEY (school_id, student_id) REFERENCES students(school_id, student_id)
);

CREATE TABLE IF NOT EXISTS teacher_portal_sessions (
  teacher_portal_session_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  staff_id uuid NOT NULL,
  firebase_uid text NOT NULL,
  verified_at timestamptz NOT NULL DEFAULT now(),
  status varchar(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked')),
  UNIQUE (school_id, teacher_portal_session_id), UNIQUE (school_id, firebase_uid),
  FOREIGN KEY (school_id, staff_id) REFERENCES staff(school_id, staff_id)
);

CREATE TABLE IF NOT EXISTS parent_portal_sessions (
  parent_portal_session_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  guardian_id uuid NOT NULL,
  firebase_uid text NOT NULL,
  verified_at timestamptz NOT NULL DEFAULT now(),
  status varchar(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked')),
  UNIQUE (school_id, parent_portal_session_id), UNIQUE (school_id, firebase_uid),
  FOREIGN KEY (school_id, guardian_id) REFERENCES guardians(school_id, guardian_id)
);

CREATE TABLE IF NOT EXISTS suppliers (
  supplier_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  name varchar(180) NOT NULL,
  email varchar(255),
  phone varchar(20),
  tax_reference varchar(40),
  is_active boolean NOT NULL DEFAULT true,
  UNIQUE (school_id, supplier_id)
);

CREATE TABLE IF NOT EXISTS purchase_requests (
  purchase_request_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  supplier_id uuid,
  description text NOT NULL,
  amount_paise bigint NOT NULL CHECK (amount_paise >= 0),
  status varchar(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'ordered', 'received')),
  requested_by text NOT NULL,
  reviewed_by text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, purchase_request_id),
  FOREIGN KEY (school_id, supplier_id) REFERENCES suppliers(school_id, supplier_id)
);

CREATE TABLE IF NOT EXISTS assets (
  asset_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  asset_tag varchar(60) NOT NULL,
  name varchar(180) NOT NULL,
  assigned_to_staff_id uuid,
  status varchar(20) NOT NULL DEFAULT 'available' CHECK (status IN ('available', 'assigned', 'maintenance', 'retired')),
  acquired_on date,
  UNIQUE (school_id, asset_id), UNIQUE (school_id, asset_tag),
  FOREIGN KEY (school_id, assigned_to_staff_id) REFERENCES staff(school_id, staff_id)
);

CREATE TABLE IF NOT EXISTS message_templates (
  message_template_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  channel varchar(20) NOT NULL CHECK (channel IN ('in_app', 'email', 'sms', 'whatsapp', 'push')),
  template_key varchar(80) NOT NULL,
  content text NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  updated_by text NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, message_template_id), UNIQUE (school_id, channel, template_key)
);

CREATE TABLE IF NOT EXISTS security_logs (
  security_log_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  school_id uuid NOT NULL REFERENCES schools(school_id) ON DELETE CASCADE,
  firebase_uid text,
  event_type varchar(80) NOT NULL,
  severity varchar(20) NOT NULL DEFAULT 'info' CHECK (severity IN ('info', 'warning', 'high')),
  source_ip inet,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (school_id, security_log_id)
);

DO $$
DECLARE tenant_table text;
BEGIN
  FOREACH tenant_table IN ARRAY ARRAY[
    'fee_receipts', 'financial_accounts', 'financial_transactions', 'bank_reconciliations',
    'question_bank_items', 'paper_templates', 'exam_papers', 'lesson_plans', 'learning_materials',
    'website_pages', 'media_gallery', 'student_portal_sessions', 'teacher_portal_sessions',
    'parent_portal_sessions', 'suppliers', 'purchase_requests', 'assets', 'message_templates', 'security_logs'
  ] LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', tenant_table);
    EXECUTE format('ALTER TABLE %I FORCE ROW LEVEL SECURITY', tenant_table);
    EXECUTE format(
      'CREATE POLICY tenant_isolation ON %I USING (school_id = NULLIF(current_setting(''app.current_school_id'', true), '''')::uuid) WITH CHECK (school_id = NULLIF(current_setting(''app.current_school_id'', true), '''')::uuid)',
      tenant_table
    );
  END LOOP;
END $$;
