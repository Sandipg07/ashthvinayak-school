import { Router } from 'express';
import { z } from 'zod';
import { withTenantDb } from '../db.js';
import { requireRoles } from '../middleware/tenant.js';

export const phase2 = Router();

function tenant(req: Express.Request) {
  if (!req.tenant) throw new Error('TENANT_CONTEXT_MISSING');
  return req.tenant;
}

phase2.get('/subjects', async (req, res, next) => {
  try {
    const current = tenant(req);
    const params = z.object({ academicYearId: z.uuid().optional() }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT subject_id, academic_year_id, name, code, category, is_active
         FROM subjects WHERE school_id = $1::uuid AND ($2::uuid IS NULL OR academic_year_id = $2::uuid)
        ORDER BY name`, [current.schoolId, params.academicYearId ?? null],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase2.post('/subjects', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({
      academicYearId: z.uuid(), name: z.string().trim().min(1).max(120),
      code: z.string().trim().max(30).optional(),
      category: z.enum(['core', 'elective', 'co_scholastic']).default('core'),
    }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO subjects (school_id, academic_year_id, name, code, category)
       VALUES ($1::uuid, $2::uuid, $3, $4, $5)
       RETURNING subject_id, academic_year_id, name, code, category, is_active`,
      [current.schoolId, input.academicYearId, input.name, input.code ?? null, input.category],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase2.post('/classes/:classId/subjects', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { classId } = z.object({ classId: z.uuid() }).parse(req.params);
    const input = z.object({ subjectId: z.uuid(), teacherFirebaseUid: z.string().trim().min(1).optional() }).parse(req.body);
    await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO class_subjects (school_id, class_id, subject_id, teacher_firebase_uid)
       VALUES ($1::uuid, $2::uuid, $3::uuid, $4)
       ON CONFLICT (school_id, class_id, subject_id)
       DO UPDATE SET teacher_firebase_uid = EXCLUDED.teacher_firebase_uid`,
      [current.schoolId, classId, input.subjectId, input.teacherFirebaseUid ?? null],
    ));
    res.status(204).end();
  } catch (error) { next(error); }
});

phase2.get('/timetable/periods', async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT period_id, label, starts_at, ends_at, period_type
         FROM timetable_periods WHERE school_id = $1::uuid ORDER BY starts_at`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase2.post('/timetable/periods', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({
      label: z.string().trim().min(1).max(60), startsAt: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/),
      endsAt: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/), periodType: z.enum(['lesson', 'break', 'assembly']).default('lesson'),
    }).refine((value) => value.endsAt > value.startsAt, { message: 'End time must follow start time.', path: ['endsAt'] }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO timetable_periods (school_id, label, starts_at, ends_at, period_type)
       VALUES ($1::uuid, $2, $3::time, $4::time, $5)
       RETURNING period_id, label, starts_at, ends_at, period_type`,
      [current.schoolId, input.label, input.startsAt, input.endsAt, input.periodType],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase2.get('/timetable', async (req, res, next) => {
  try {
    const current = tenant(req);
    const params = z.object({ classId: z.uuid().optional(), weekday: z.coerce.number().int().min(1).max(7).optional() }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT e.timetable_entry_id, e.class_id, c.name AS class_name, c.section,
              e.subject_id, s.name AS subject_name, e.period_id, p.label AS period_label,
              p.starts_at, p.ends_at, e.weekday, e.room, e.teacher_firebase_uid
         FROM timetable_entries e JOIN classes c ON c.school_id = e.school_id AND c.class_id = e.class_id
         JOIN subjects s ON s.school_id = e.school_id AND s.subject_id = e.subject_id
         JOIN timetable_periods p ON p.school_id = e.school_id AND p.period_id = e.period_id
        WHERE e.school_id = $1::uuid AND ($2::uuid IS NULL OR e.class_id = $2::uuid)
          AND ($3::smallint IS NULL OR e.weekday = $3::smallint)
        ORDER BY e.weekday, p.starts_at, c.name, c.section`,
      [current.schoolId, params.classId ?? null, params.weekday ?? null],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase2.post('/timetable', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({
      classId: z.uuid(), subjectId: z.uuid(), periodId: z.uuid(), weekday: z.number().int().min(1).max(7),
      room: z.string().trim().max(80).optional(), teacherFirebaseUid: z.string().trim().min(1).optional(),
    }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      await db.query(
        `SELECT pg_advisory_xact_lock(hashtext($1), hashtext($2))`,
        [current.schoolId, `${input.weekday}:${input.periodId}`],
      );
      const conflict = await db.query(
        `SELECT timetable_entry_id FROM timetable_entries
          WHERE school_id = $1::uuid AND weekday = $2 AND period_id = $3::uuid
            AND ((class_id = $4::uuid)
              OR ($5::text IS NOT NULL AND teacher_firebase_uid = $5)
              OR ($6::text IS NOT NULL AND room = $6))
          LIMIT 1`,
        [current.schoolId, input.weekday, input.periodId, input.classId, input.teacherFirebaseUid ?? null, input.room ?? null],
      );
      if (conflict.rowCount) return null;
      const created = await db.query(
        `INSERT INTO timetable_entries (school_id, class_id, subject_id, period_id, weekday, room, teacher_firebase_uid)
         VALUES ($1::uuid, $2::uuid, $3::uuid, $4::uuid, $5, $6, $7)
         RETURNING timetable_entry_id, class_id, subject_id, period_id, weekday, room, teacher_firebase_uid`,
        [current.schoolId, input.classId, input.subjectId, input.periodId, input.weekday, input.room ?? null, input.teacherFirebaseUid ?? null],
      );
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'timetable.entry_created', 'timetable_entry', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, created.rows[0]!.timetable_entry_id, req.requestId ?? null],
      );
      return created.rows[0];
    });
    if (!result) { res.status(409).json({ error: { code: 'TIMETABLE_CONFLICT', message: 'Class, teacher or room is already scheduled in this period.' } }); return; }
    res.status(201).json({ data: result });
  } catch (error) { next(error); }
});

phase2.get('/exams', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT exam_id, academic_year_id, name, starts_on, ends_on, status, created_at
         FROM exams WHERE school_id = $1::uuid ORDER BY starts_on DESC`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase2.post('/exams', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({
      academicYearId: z.uuid(), name: z.string().trim().min(1).max(120),
      startsOn: z.iso.date(), endsOn: z.iso.date(),
    }).refine((value) => value.endsOn >= value.startsOn, { message: 'End date must not precede start date.', path: ['endsOn'] }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO exams (school_id, academic_year_id, name, starts_on, ends_on, created_by)
       VALUES ($1::uuid, $2::uuid, $3, $4::date, $5::date, $6)
       RETURNING exam_id, academic_year_id, name, starts_on, ends_on, status`,
      [current.schoolId, input.academicYearId, input.name, input.startsOn, input.endsOn, current.firebaseUid],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase2.patch('/exams/:examId/status', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { examId } = z.object({ examId: z.uuid() }).parse(req.params);
    const { status } = z.object({ status: z.enum(['scheduled', 'marks_entry', 'published', 'cancelled']) }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const prior = await db.query(`SELECT status FROM exams WHERE school_id = $1::uuid AND exam_id = $2::uuid FOR UPDATE`, [current.schoolId, examId]);
      const from = prior.rows[0]?.status as string | undefined;
      const valid: Record<string, string[]> = {
        draft: ['scheduled', 'cancelled'], scheduled: ['marks_entry', 'cancelled'],
        marks_entry: ['published', 'cancelled'], published: [], cancelled: [],
      };
      if (!from || !valid[from]?.includes(status)) return null;
      if (status === 'published') {
        const verification = await db.query(
          `SELECT count(*)::int AS total,
                  count(*) FILTER (WHERE marks IS NULL OR verified_by IS NULL)::int AS incomplete
             FROM exam_results WHERE school_id = $1::uuid AND exam_id = $2::uuid`,
          [current.schoolId, examId],
        );
        if (!verification.rows[0]?.total || verification.rows[0].incomplete > 0) return null;
      }
      const updated = await db.query(
        `UPDATE exams SET status = $3 WHERE school_id = $1::uuid AND exam_id = $2::uuid
         RETURNING exam_id, name, status`, [current.schoolId, examId, status],
      );
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'exam.status_changed', 'exam', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, examId, req.requestId ?? null],
      );
      return updated.rows[0];
    });
    if (!result) { res.status(404).json({ error: { code: 'NOT_FOUND_OR_INVALID_TRANSITION' } }); return; }
    res.json({ data: result });
  } catch (error) { next(error); }
});

phase2.post('/exams/:examId/verify-results', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { examId } = z.object({ examId: z.uuid() }).parse(req.params);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const exam = await db.query(`SELECT status FROM exams WHERE school_id = $1::uuid AND exam_id = $2::uuid FOR UPDATE`, [current.schoolId, examId]);
      if (exam.rows[0]?.status !== 'marks_entry') return null;
      const updated = await db.query(
        `UPDATE exam_results SET verified_by = $3
          WHERE school_id = $1::uuid AND exam_id = $2::uuid AND marks IS NOT NULL
          RETURNING exam_result_id`, [current.schoolId, examId, current.firebaseUid],
      );
      if (!updated.rowCount) return null;
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, details, request_id)
         VALUES ($1::uuid, $2, 'exam.results_verified', 'exam', $3::uuid, $4::jsonb, $5::uuid)`,
        [current.schoolId, current.firebaseUid, examId, JSON.stringify({ count: updated.rowCount }), req.requestId ?? null],
      );
      return { verifiedCount: updated.rowCount };
    });
    if (!result) { res.status(409).json({ error: { code: 'EXAM_NOT_READY_FOR_VERIFICATION' } }); return; }
    res.json({ data: result });
  } catch (error) { next(error); }
});

phase2.put('/exams/:examId/results', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { examId } = z.object({ examId: z.uuid() }).parse(req.params);
    const input = z.object({ results: z.array(z.object({
      studentId: z.uuid(), subjectId: z.uuid(), maxMarks: z.number().positive().max(100000), marks: z.number().min(0).max(100000),
    }).refine((row) => row.marks <= row.maxMarks, { message: 'Marks cannot exceed maximum marks.' })).min(1).max(500) }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const exam = await db.query(`SELECT status FROM exams WHERE school_id = $1::uuid AND exam_id = $2::uuid FOR UPDATE`, [current.schoolId, examId]);
      if (exam.rows[0]?.status !== 'marks_entry') return null;
      const saved = [];
      for (const mark of input.results) {
        if (current.role === 'teacher') {
          const allowed = await db.query(
            `SELECT 1 FROM students st JOIN class_subjects cs
               ON cs.school_id = st.school_id AND cs.class_id = st.class_id
              WHERE st.school_id = $1::uuid AND st.student_id = $2::uuid
                AND cs.subject_id = $3::uuid AND cs.teacher_firebase_uid = $4 LIMIT 1`,
            [current.schoolId, mark.studentId, mark.subjectId, current.firebaseUid],
          );
          if (!allowed.rowCount) throw new Error('EXAM_RESULT_FORBIDDEN');
        }
        const row = await db.query(
          `INSERT INTO exam_results (school_id, exam_id, student_id, subject_id, max_marks, marks)
           VALUES ($1::uuid, $2::uuid, $3::uuid, $4::uuid, $5, $6)
           ON CONFLICT (school_id, exam_id, student_id, subject_id)
           DO UPDATE SET max_marks = EXCLUDED.max_marks, marks = EXCLUDED.marks, verified_by = NULL
           RETURNING exam_result_id, student_id, subject_id, max_marks, marks`,
          [current.schoolId, examId, mark.studentId, mark.subjectId, mark.maxMarks, mark.marks],
        );
        saved.push(row.rows[0]);
      }
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, details, request_id)
         VALUES ($1::uuid, $2, 'exam.marks_saved', 'exam', $3::uuid, $4::jsonb, $5::uuid)`,
        [current.schoolId, current.firebaseUid, examId, JSON.stringify({ count: saved.length }), req.requestId ?? null],
      );
      return saved;
    });
    if (!result) { res.status(409).json({ error: { code: 'EXAM_NOT_IN_MARKS_ENTRY' } }); return; }
    res.json({ data: result });
  } catch (error) { next(error); }
});

phase2.get('/exams/:examId/results', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { examId } = z.object({ examId: z.uuid() }).parse(req.params);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT er.exam_result_id, er.student_id, s.enrollment_number, s.first_name, s.last_name,
              er.subject_id, sub.name AS subject_name, er.max_marks, er.marks, er.verified_by, er.published_at
         FROM exam_results er JOIN students s ON s.school_id = er.school_id AND s.student_id = er.student_id
         JOIN subjects sub ON sub.school_id = er.school_id AND sub.subject_id = er.subject_id
        WHERE er.school_id = $1::uuid AND er.exam_id = $2::uuid
          AND ($3::text <> 'teacher' OR EXISTS (
            SELECT 1 FROM class_subjects cs WHERE cs.school_id = er.school_id
              AND cs.class_id = s.class_id AND cs.subject_id = er.subject_id
              AND cs.teacher_firebase_uid = $4
          ))
        ORDER BY s.last_name, s.first_name, sub.name`, [current.schoolId, examId, current.role, current.firebaseUid],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase2.get('/assignments', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT a.assignment_id, a.class_id, c.name AS class_name, c.section,
              a.subject_id, s.name AS subject_name, a.title, a.instructions, a.due_at, a.created_by, a.created_at
         FROM assignments a JOIN classes c ON c.school_id = a.school_id AND c.class_id = a.class_id
         JOIN subjects s ON s.school_id = a.school_id AND s.subject_id = a.subject_id
        WHERE a.school_id = $1::uuid AND ($2::text <> 'teacher' OR EXISTS (
          SELECT 1 FROM class_subjects cs WHERE cs.school_id = a.school_id
            AND cs.class_id = a.class_id AND cs.subject_id = a.subject_id
            AND cs.teacher_firebase_uid = $3
        )) ORDER BY a.due_at NULLS LAST, a.created_at DESC LIMIT 200`, [current.schoolId, current.role, current.firebaseUid],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase2.post('/assignments', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({
      classId: z.uuid(), subjectId: z.uuid(), title: z.string().trim().min(1).max(200),
      instructions: z.string().trim().max(10000).optional(), dueAt: z.iso.datetime().optional(),
    }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      if (current.role === 'teacher') {
        const allowed = await db.query(
          `SELECT 1 FROM class_subjects WHERE school_id = $1::uuid AND class_id = $2::uuid
            AND subject_id = $3::uuid AND teacher_firebase_uid = $4 LIMIT 1`,
          [current.schoolId, input.classId, input.subjectId, current.firebaseUid],
        );
        if (!allowed.rowCount) throw new Error('ASSIGNMENT_SCOPE_FORBIDDEN');
      }
      const created = await db.query(
        `INSERT INTO assignments (school_id, class_id, subject_id, title, instructions, due_at, created_by)
         VALUES ($1::uuid, $2::uuid, $3::uuid, $4, $5, $6::timestamptz, $7)
         RETURNING assignment_id, class_id, subject_id, title, instructions, due_at, created_at`,
        [current.schoolId, input.classId, input.subjectId, input.title, input.instructions ?? null, input.dueAt ?? null, current.firebaseUid],
      );
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'lms.assignment_created', 'assignment', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, created.rows[0]!.assignment_id, req.requestId ?? null],
      );
      return created.rows[0];
    });
    res.status(201).json({ data: result });
  } catch (error) { next(error); }
});
