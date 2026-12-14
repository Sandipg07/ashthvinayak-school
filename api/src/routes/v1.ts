import { Router } from 'express';
import { z } from 'zod';
import { withTenantDb } from '../db.js';
import { requireIdentity } from '../middleware/auth.js';
import { requireRoles, requireTenant } from '../middleware/tenant.js';
import { phase1 } from './phase1.js';
import { phase2 } from './phase2.js';
import { phase3 } from './phase3.js';

export const v1 = Router();
v1.use(requireIdentity, requireTenant);
v1.use(phase1);
v1.use(phase2);
v1.use(phase3);

const studentInput = z.object({
  firstName: z.string().trim().min(1).max(100),
  lastName: z.string().trim().max(100).default(''),
  dateOfBirth: z.iso.date(),
  gender: z.enum(['female', 'male', 'other', 'unspecified']),
  admissionNumber: z.string().trim().max(30).optional(),
});

const admissionInput = z.object({
  childName: z.string().trim().min(1).max(200),
  guardianName: z.string().trim().min(1).max(150),
  applyingFor: z.string().trim().min(1).max(50),
  source: z.enum(['website', 'walk_in', 'referral', 'phone', 'other']).default('other'),
});

const guardianInput = z.object({
  fullName: z.string().trim().min(1).max(150),
  email: z.email().optional(),
  primaryPhone: z.string().trim().max(20).optional(),
  address: z.string().trim().max(1000).optional(),
  relationType: z.enum(['mother', 'father', 'guardian', 'other']),
  isPrimary: z.boolean().default(false),
});

const attendanceBatchInput = z.object({
  date: z.iso.date(),
  records: z.array(z.object({
    studentId: z.uuid(),
    status: z.enum(['present', 'absent', 'late', 'excused']),
    note: z.string().trim().max(500).optional(),
  })).min(1).max(200),
}).superRefine((value, context) => {
  const ids = value.records.map((record) => record.studentId);
  if (new Set(ids).size !== ids.length) {
    context.addIssue({ code: 'custom', message: 'A student can appear only once per attendance batch.', path: ['records'] });
  }
});

const feeStructureInput = z.object({
  name: z.string().trim().min(1).max(120),
  amountPaise: z.number().int().min(0).max(100_000_000_00),
  currency: z.literal('INR').default('INR'),
  dueOn: z.iso.date().optional(),
  academicYearId: z.uuid().optional(),
});

const feeAssignmentInput = z.object({
  studentId: z.uuid(),
  feeStructureId: z.uuid(),
});

const feePaymentInput = z.object({
  amountPaise: z.number().int().positive().max(100_000_000_00),
  paymentMethod: z.enum(['cash', 'bank_transfer', 'upi', 'card']),
  idempotencyKey: z.string().trim().min(8).max(100),
  providerReference: z.string().trim().max(120).optional(),
});

const branchInput = z.object({
  branchCode: z.string().trim().min(1).max(20),
  branchName: z.string().trim().min(1).max(160),
  address: z.record(z.string(), z.unknown()).default({}),
});

const academicYearInput = z.object({
  label: z.string().trim().min(1).max(40),
  startsOn: z.iso.date(),
  endsOn: z.iso.date(),
  isCurrent: z.boolean().default(false),
}).refine((value) => value.endsOn > value.startsOn, { message: 'End date must follow start date.', path: ['endsOn'] });

const classInput = z.object({
  academicYearId: z.uuid(),
  branchId: z.uuid().optional(),
  name: z.string().trim().min(1).max(80),
  section: z.string().trim().min(1).max(20).default('A'),
  capacity: z.number().int().positive().max(5000).optional(),
});

const admissionReviewInput = z.object({
  status: z.enum(['in_review', 'needs_documents', 'ready_for_review', 'approved', 'rejected', 'withdrawn', 'confirmed']),
});

const studentUpdateInput = z.object({
  classId: z.uuid().nullable().optional(),
  branchId: z.uuid().nullable().optional(),
  status: z.enum(['active', 'inactive', 'graduated', 'transferred', 'withdrawn']).optional(),
});

function tenant(req: Express.Request) {
  if (!req.tenant) throw new Error('TENANT_CONTEXT_MISSING');
  return req.tenant;
}

v1.get('/me', async (req, res, next) => {
  try {
    const current = tenant(req);
    res.json({
      firebaseUid: current.firebaseUid,
      email: req.identity?.email ?? null,
      displayName: req.identity?.name ?? null,
      schoolId: current.schoolId,
      role: current.role,
    });
  } catch (error) {
    next(error);
  }
});

v1.get('/school', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT school_id, school_code, school_name, board_affiliation, school_type, status, created_at, updated_at
         FROM schools WHERE school_id = $1::uuid`, [current.schoolId],
    ));
    res.json({ data: result.rows[0] ?? null });
  } catch (error) {
    next(error);
  }
});

v1.get('/branches', async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT branch_id, branch_code, branch_name, address, is_active, created_at
         FROM school_branches WHERE school_id = $1::uuid ORDER BY branch_name`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) {
    next(error);
  }
});

v1.post('/branches', requireRoles('school_owner', 'school_admin'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = branchInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const created = await db.query(
        `INSERT INTO school_branches (school_id, branch_code, branch_name, address)
         VALUES ($1::uuid, $2, $3, $4::jsonb)
         RETURNING branch_id, branch_code, branch_name, address, is_active, created_at`,
        [current.schoolId, input.branchCode, input.branchName, JSON.stringify(input.address)],
      );
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'school_branch.created', 'school_branch', $3::uuid)`,
        [current.schoolId, current.firebaseUid, created.rows[0]!.branch_id],
      );
      return created.rows[0];
    });
    res.status(201).json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.get('/academic-years', async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT academic_year_id, label, starts_on, ends_on, is_current
         FROM academic_years WHERE school_id = $1::uuid
        ORDER BY starts_on DESC`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) {
    next(error);
  }
});

v1.post('/academic-years', requireRoles('school_owner', 'school_admin'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = academicYearInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      if (input.isCurrent) await db.query('UPDATE academic_years SET is_current = false WHERE school_id = $1::uuid', [current.schoolId]);
      const created = await db.query(
        `INSERT INTO academic_years (school_id, label, starts_on, ends_on, is_current)
         VALUES ($1::uuid, $2, $3::date, $4::date, $5)
         RETURNING academic_year_id, label, starts_on, ends_on, is_current`,
        [current.schoolId, input.label, input.startsOn, input.endsOn, input.isCurrent],
      );
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'academic_year.created', 'academic_year', $3::uuid)`,
        [current.schoolId, current.firebaseUid, created.rows[0]!.academic_year_id],
      );
      return created.rows[0];
    });
    res.status(201).json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.get('/classes', async (req, res, next) => {
  try {
    const current = tenant(req);
    const params = z.object({ academicYearId: z.uuid().optional() }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT c.class_id, c.academic_year_id, c.branch_id, b.branch_name,
              c.name, c.section, c.capacity, c.is_active
         FROM classes c LEFT JOIN school_branches b
           ON b.school_id = c.school_id AND b.branch_id = c.branch_id
        WHERE c.school_id = $1::uuid AND ($2::uuid IS NULL OR c.academic_year_id = $2::uuid)
        ORDER BY c.name, c.section`, [current.schoolId, params.academicYearId ?? null],
    ));
    res.json({ data: result.rows });
  } catch (error) {
    next(error);
  }
});

v1.post('/classes', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = classInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const created = await db.query(
        `INSERT INTO classes (school_id, academic_year_id, branch_id, name, section, capacity)
         VALUES ($1::uuid, $2::uuid, $3::uuid, $4, $5, $6)
         RETURNING class_id, academic_year_id, branch_id, name, section, capacity, is_active`,
        [current.schoolId, input.academicYearId, input.branchId ?? null, input.name, input.section, input.capacity ?? null],
      );
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'class.created', 'class', $3::uuid)`,
        [current.schoolId, current.firebaseUid, created.rows[0]!.class_id],
      );
      return created.rows[0];
    });
    res.status(201).json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.get('/students', requireRoles('school_owner', 'school_admin', 'principal', 'admission_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const params = z.object({
      q: z.string().trim().max(100).optional(),
      limit: z.coerce.number().int().min(1).max(100).default(25),
      offset: z.coerce.number().int().min(0).default(0),
    }).parse(req.query);

    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT s.student_id, s.enrollment_number, s.admission_number,
              s.first_name, s.last_name, s.date_of_birth, s.gender, s.status,
              s.class_id, c.name AS class_name, c.section, s.branch_id,
              g.full_name AS guardian_name, s.created_at, s.updated_at
         FROM students s
         LEFT JOIN classes c ON c.school_id = s.school_id AND c.class_id = s.class_id
         LEFT JOIN LATERAL (
           SELECT gd.full_name FROM student_guardians sg
           JOIN guardians gd ON gd.school_id = sg.school_id AND gd.guardian_id = sg.guardian_id
           WHERE sg.school_id = s.school_id AND sg.student_id = s.student_id
           ORDER BY sg.is_primary DESC, gd.full_name LIMIT 1
         ) g ON true
        WHERE s.school_id = $4::uuid
          AND ($1::text IS NULL OR concat_ws(' ', s.first_name, s.last_name) ILIKE '%' || $1 || '%'
               OR s.enrollment_number ILIKE '%' || $1 || '%')
        ORDER BY s.last_name, s.first_name, s.student_id
        LIMIT $2 OFFSET $3`,
      [params.q ?? null, params.limit, params.offset, current.schoolId],
    ));

    res.json({ data: result.rows, pagination: { limit: params.limit, offset: params.offset } });
  } catch (error) {
    next(error);
  }
});

v1.post('/students', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = studentInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const created = await db.query(
        `INSERT INTO students
           (school_id, first_name, last_name, date_of_birth, gender,
            admission_number, status, created_by)
         VALUES ($1::uuid, $2, $3, $4::date, $5, $6, 'active', $7)
         RETURNING student_id, enrollment_number, admission_number,
                   first_name, last_name, date_of_birth, gender, status,
                   created_at`,
        [current.schoolId, input.firstName, input.lastName, input.dateOfBirth, input.gender, input.admissionNumber ?? null, current.firebaseUid],
      );
      const student = created.rows[0]!;
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'student.created', 'student', $3::uuid)`,
        [current.schoolId, current.firebaseUid, student.student_id],
      );
      return student;
    });

    res.status(201).json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.get('/admissions', requireRoles('school_owner', 'school_admin', 'principal', 'admission_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT admission_id, application_number, child_name, guardian_name,
              applying_for, source, status, submitted_at, created_at
         FROM admissions
        ORDER BY submitted_at DESC, admission_id DESC
        LIMIT 100`,
    ));
    res.json({ data: result.rows });
  } catch (error) {
    next(error);
  }
});

v1.post('/admissions', requireRoles('school_owner', 'school_admin', 'admission_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = admissionInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const created = await db.query(
        `INSERT INTO admissions
           (school_id, child_name, guardian_name, applying_for, source, status, created_by)
         VALUES ($1::uuid, $2, $3, $4, $5, 'new', $6)
         RETURNING admission_id, application_number, child_name,
                   guardian_name, applying_for, source, status, submitted_at`,
        [current.schoolId, input.childName, input.guardianName, input.applyingFor, input.source, current.firebaseUid],
      );
      const application = created.rows[0]!;
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'admission.created', 'admission', $3::uuid)`,
        [current.schoolId, current.firebaseUid, application.admission_id],
      );
      return application;
    });
    res.status(201).json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.patch('/admissions/:admissionId/status', requireRoles('school_owner', 'school_admin', 'principal', 'admission_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { admissionId } = z.object({ admissionId: z.uuid() }).parse(req.params);
    const input = admissionReviewInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const existing = await db.query(
        `SELECT status FROM admissions WHERE school_id = $1::uuid AND admission_id = $2::uuid FOR UPDATE`,
        [current.schoolId, admissionId],
      );
      if (!existing.rowCount) return { error: 'not_found' as const };
      const from = existing.rows[0]!.status as string;
      const transitions: Record<string, string[]> = {
        new: ['in_review', 'withdrawn'],
        in_review: ['needs_documents', 'ready_for_review', 'rejected', 'withdrawn'],
        needs_documents: ['in_review', 'withdrawn'],
        ready_for_review: ['approved', 'rejected', 'needs_documents'],
        approved: ['confirmed', 'withdrawn'],
        rejected: [], withdrawn: [], confirmed: [],
      };
      if (!transitions[from]?.includes(input.status)) return { error: 'invalid_transition' as const };
      const updated = await db.query(
        `UPDATE admissions SET status = $3, updated_at = now()
          WHERE school_id = $1::uuid AND admission_id = $2::uuid
          RETURNING admission_id, application_number, status, updated_at`,
        [current.schoolId, admissionId, input.status],
      );
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, details, request_id)
         VALUES ($1::uuid, $2, 'admission.status_changed', 'admission', $3::uuid, $4::jsonb, $5::uuid)`,
        [current.schoolId, current.firebaseUid, admissionId, JSON.stringify({ from, to: input.status }), req.requestId ?? null],
      );
      return { data: updated.rows[0] };
    });
    if ('error' in result) {
      const notFound = result.error === 'not_found';
      res.status(notFound ? 404 : 409).json({ error: { code: notFound ? 'ADMISSION_NOT_FOUND' : 'INVALID_STATUS_TRANSITION' } });
      return;
    }
    res.json(result);
  } catch (error) { next(error); }
});

v1.patch('/students/:studentId', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { studentId } = z.object({ studentId: z.uuid() }).parse(req.params);
    const input = studentUpdateInput.parse(req.body);
    if (Object.keys(input).length === 0) {
      res.status(400).json({ error: { code: 'EMPTY_UPDATE' } });
      return;
    }
    const updated = await withTenantDb(current.schoolId, async (db) => {
      const row = await db.query(
        `UPDATE students SET
           class_id = CASE WHEN $3::boolean THEN $4::uuid ELSE class_id END,
           branch_id = CASE WHEN $5::boolean THEN $6::uuid ELSE branch_id END,
           status = COALESCE($7, status), updated_at = now()
         WHERE school_id = $1::uuid AND student_id = $2::uuid
         RETURNING student_id, enrollment_number, class_id, branch_id, status, updated_at`,
        [current.schoolId, studentId, input.classId !== undefined, input.classId ?? null,
          input.branchId !== undefined, input.branchId ?? null, input.status ?? null],
      );
      if (!row.rowCount) return null;
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, details, request_id)
         VALUES ($1::uuid, $2, 'student.updated', 'student', $3::uuid, $4::jsonb, $5::uuid)`,
        [current.schoolId, current.firebaseUid, studentId, JSON.stringify(input), req.requestId ?? null],
      );
      return row.rows[0];
    });
    if (!updated) { res.status(404).json({ error: { code: 'STUDENT_NOT_FOUND' } }); return; }
    res.json({ data: updated });
  } catch (error) { next(error); }
});

v1.get('/students/:studentId/guardians', requireRoles('school_owner', 'school_admin', 'principal', 'admission_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { studentId } = z.object({ studentId: z.uuid() }).parse(req.params);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT g.guardian_id, g.full_name, g.email, g.primary_phone, g.address,
              sg.relation_type, sg.is_primary, sg.consent_status
         FROM student_guardians sg
         JOIN guardians g ON g.school_id = sg.school_id AND g.guardian_id = sg.guardian_id
        WHERE sg.school_id = $1::uuid AND sg.student_id = $2::uuid
        ORDER BY sg.is_primary DESC, g.full_name`,
      [current.schoolId, studentId],
    ));
    res.json({ data: result.rows });
  } catch (error) {
    next(error);
  }
});

v1.post('/students/:studentId/guardians', requireRoles('school_owner', 'school_admin', 'principal', 'admission_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { studentId } = z.object({ studentId: z.uuid() }).parse(req.params);
    const input = guardianInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const created = await db.query(
        `INSERT INTO guardians (school_id, full_name, email, primary_phone, address)
         VALUES ($1::uuid, $2, $3, $4, $5)
         RETURNING guardian_id, full_name, email, primary_phone, address`,
        [current.schoolId, input.fullName, input.email ?? null, input.primaryPhone ?? null, input.address ?? null],
      );
      const guardian = created.rows[0]!;
      await db.query(
        `INSERT INTO student_guardians
           (school_id, student_id, guardian_id, relation_type, is_primary, consent_status)
         VALUES ($1::uuid, $2::uuid, $3::uuid, $4, $5, 'pending')`,
        [current.schoolId, studentId, guardian.guardian_id, input.relationType, input.isPrimary],
      );
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'guardian.linked', 'student', $3::uuid)`,
        [current.schoolId, current.firebaseUid, studentId],
      );
      return guardian;
    });
    res.status(201).json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.get('/attendance', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const params = z.object({ date: z.iso.date() }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT a.attendance_id, s.student_id, s.enrollment_number,
              s.first_name, s.last_name, s.class_id, c.name AS class_name, c.section,
              $2::date AS attendance_date, COALESCE(a.status, 'unmarked') AS status, a.note
         FROM students s
         LEFT JOIN classes c ON c.school_id = s.school_id AND c.class_id = s.class_id
         LEFT JOIN attendance_records a ON a.school_id = s.school_id
           AND a.student_id = s.student_id AND a.attendance_date = $2::date
        WHERE s.school_id = $1::uuid AND s.status = 'active'
          AND ($3::text <> 'teacher' OR EXISTS (
            SELECT 1 FROM class_subjects cs WHERE cs.school_id = s.school_id
              AND cs.class_id = s.class_id AND cs.teacher_firebase_uid = $4
          ))
        ORDER BY c.name NULLS LAST, c.section NULLS LAST, s.last_name, s.first_name`,
      [current.schoolId, params.date, current.role, current.firebaseUid],
    ));
    res.json({ data: result.rows });
  } catch (error) {
    next(error);
  }
});

v1.put('/attendance', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = attendanceBatchInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const saved = [];
      for (const record of input.records) {
        if (current.role === 'teacher') {
          const allowed = await db.query(
            `SELECT 1 FROM students s JOIN class_subjects cs
               ON cs.school_id = s.school_id AND cs.class_id = s.class_id
              WHERE s.school_id = $1::uuid AND s.student_id = $2::uuid
                AND cs.teacher_firebase_uid = $3 LIMIT 1`,
            [current.schoolId, record.studentId, current.firebaseUid],
          );
          if (!allowed.rowCount) throw new Error('ATTENDANCE_STUDENT_FORBIDDEN');
        }
        const row = await db.query(
          `INSERT INTO attendance_records
             (school_id, student_id, attendance_date, status, marked_by, note)
           VALUES ($1::uuid, $2::uuid, $3::date, $4, $5, $6)
           ON CONFLICT (school_id, student_id, attendance_date)
           DO UPDATE SET status = EXCLUDED.status, note = EXCLUDED.note, marked_by = EXCLUDED.marked_by
           RETURNING attendance_id, student_id, attendance_date, status, note`,
          [current.schoolId, record.studentId, input.date, record.status, current.firebaseUid, record.note ?? null],
        );
        saved.push(row.rows[0]);
      }
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type)
         VALUES ($1::uuid, $2, 'attendance.batch_marked', 'attendance')`,
        [current.schoolId, current.firebaseUid],
      );
      return saved;
    });
    res.json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.get('/fees/structures', requireRoles('school_owner', 'school_admin', 'principal', 'finance_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT fee_structure_id, name, amount_paise, currency, due_on, academic_year_id, is_active
         FROM fee_structures WHERE school_id = $1::uuid AND is_active = true
        ORDER BY name`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) {
    next(error);
  }
});

v1.post('/fees/structures', requireRoles('school_owner', 'school_admin', 'finance_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = feeStructureInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const created = await db.query(
        `INSERT INTO fee_structures (school_id, name, amount_paise, currency, due_on, academic_year_id)
         VALUES ($1::uuid, $2, $3, $4, $5::date, $6::uuid)
         RETURNING fee_structure_id, name, amount_paise, currency, due_on, academic_year_id, is_active`,
        [current.schoolId, input.name, input.amountPaise, input.currency, input.dueOn ?? null, input.academicYearId ?? null],
      );
      const structure = created.rows[0]!;
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'fee_structure.created', 'fee_structure', $3::uuid)`,
        [current.schoolId, current.firebaseUid, structure.fee_structure_id],
      );
      return structure;
    });
    res.status(201).json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.post('/fees/accounts', requireRoles('school_owner', 'school_admin', 'finance_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = feeAssignmentInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const created = await db.query(
        `INSERT INTO fee_accounts (school_id, student_id, fee_structure_id, amount_due_paise)
         SELECT $1::uuid, $2::uuid, fs.fee_structure_id, fs.amount_paise
           FROM fee_structures fs
          WHERE fs.school_id = $1::uuid AND fs.fee_structure_id = $3::uuid AND fs.is_active = true
         RETURNING fee_account_id, student_id, fee_structure_id, amount_due_paise, amount_paid_paise, status`,
        [current.schoolId, input.studentId, input.feeStructureId],
      );
      if (!created.rowCount) throw new Error('FEE_ASSIGNMENT_REFERENCE_NOT_FOUND');
      const account = created.rows[0]!;
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'fee_account.created', 'fee_account', $3::uuid)`,
        [current.schoolId, current.firebaseUid, account.fee_account_id],
      );
      return account;
    });
    res.status(201).json({ data: result });
  } catch (error) {
    next(error);
  }
});

v1.get('/fees/accounts', requireRoles('school_owner', 'school_admin', 'principal', 'finance_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const params = z.object({ studentId: z.uuid().optional() }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT fa.fee_account_id, fa.student_id, s.enrollment_number,
              s.first_name, s.last_name, fs.name AS fee_name,
              fa.amount_due_paise, fa.amount_paid_paise, fa.status, fa.updated_at
         FROM fee_accounts fa
         JOIN students s ON s.school_id = fa.school_id AND s.student_id = fa.student_id
         JOIN fee_structures fs ON fs.school_id = fa.school_id AND fs.fee_structure_id = fa.fee_structure_id
        WHERE fa.school_id = $1::uuid AND ($2::uuid IS NULL OR fa.student_id = $2::uuid)
        ORDER BY s.last_name, s.first_name, fs.name`,
      [current.schoolId, params.studentId ?? null],
    ));
    res.json({ data: result.rows });
  } catch (error) {
    next(error);
  }
});

v1.post('/fees/accounts/:accountId/payments', requireRoles('school_owner', 'school_admin', 'finance_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { accountId } = z.object({ accountId: z.uuid() }).parse(req.params);
    const input = feePaymentInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const prior = await db.query(
        `SELECT fee_transaction_id, fee_account_id, amount_paise, currency, payment_method, status
           FROM fee_transactions WHERE school_id = $1::uuid AND idempotency_key = $2`,
        [current.schoolId, input.idempotencyKey],
      );
      if (prior.rows[0]) {
        if (prior.rows[0].fee_account_id !== accountId || Number(prior.rows[0].amount_paise) !== input.amountPaise) {
          throw new Error('IDEMPOTENCY_KEY_REUSED');
        }
        return { transaction: prior.rows[0], duplicate: true };
      }

      const locked = await db.query(
        `SELECT fee_account_id, amount_due_paise, amount_paid_paise, status
           FROM fee_accounts WHERE school_id = $1::uuid AND fee_account_id = $2::uuid
           FOR UPDATE`, [current.schoolId, accountId],
      );
      const account = locked.rows[0];
      if (!account) throw new Error('FEE_ACCOUNT_NOT_FOUND');
      const due = Number(account.amount_due_paise) - Number(account.amount_paid_paise);
      if (input.amountPaise > due) throw new Error('PAYMENT_EXCEEDS_BALANCE');

      const recorded = await db.query(
        `INSERT INTO fee_transactions
           (school_id, fee_account_id, amount_paise, payment_method, provider_reference,
            idempotency_key, status, recorded_by)
         VALUES ($1::uuid, $2::uuid, $3, $4, $5, $6, 'recorded', $7)
         ON CONFLICT (school_id, idempotency_key) DO NOTHING
         RETURNING fee_transaction_id, fee_account_id, amount_paise, currency, payment_method, status, recorded_at`,
        [current.schoolId, accountId, input.amountPaise, input.paymentMethod, input.providerReference ?? null, input.idempotencyKey, current.firebaseUid],
      );
      if (!recorded.rowCount) {
        const duplicate = await db.query(
          `SELECT fee_transaction_id, fee_account_id, amount_paise, currency, payment_method, status
             FROM fee_transactions WHERE school_id = $1::uuid AND idempotency_key = $2`,
          [current.schoolId, input.idempotencyKey],
        );
        const existing = duplicate.rows[0];
        if (!existing || existing.fee_account_id !== accountId || Number(existing.amount_paise) !== input.amountPaise) {
          throw new Error('IDEMPOTENCY_KEY_REUSED');
        }
        return { transaction: existing, duplicate: true };
      }
      const newPaid = Number(account.amount_paid_paise) + input.amountPaise;
      await db.query(
        `UPDATE fee_accounts SET amount_paid_paise = $3, status = $4, updated_at = now()
          WHERE school_id = $1::uuid AND fee_account_id = $2::uuid`,
        [current.schoolId, accountId, newPaid, newPaid === Number(account.amount_due_paise) ? 'paid' : 'partial'],
      );
      await db.query(
        `INSERT INTO audit_logs (school_id, actor_firebase_uid, action, entity_type, entity_id)
         VALUES ($1::uuid, $2, 'fee_payment.recorded', 'fee_transaction', $3::uuid)`,
        [current.schoolId, current.firebaseUid, recorded.rows[0]!.fee_transaction_id],
      );
      return { transaction: recorded.rows[0], duplicate: false };
    });
    res.status(result.duplicate ? 200 : 201).json({ data: result.transaction, duplicate: result.duplicate });
  } catch (error) {
    next(error);
  }
});
