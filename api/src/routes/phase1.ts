import { Router } from 'express';
import { z } from 'zod';
import { withTenantDb } from '../db.js';
import { requireRoles } from '../middleware/tenant.js';

export const phase1 = Router();

function tenant(req: Express.Request) {
  if (!req.tenant) throw new Error('TENANT_CONTEXT_MISSING');
  return req.tenant;
}

const leaveInput = z.object({
  studentId: z.uuid(),
  startsOn: z.iso.date(),
  endsOn: z.iso.date(),
  reason: z.string().trim().min(1).max(1000),
}).refine((value) => value.endsOn >= value.startsOn, { message: 'End date must not precede start date.', path: ['endsOn'] });

const correctionInput = z.object({
  studentId: z.uuid(),
  attendanceDate: z.iso.date(),
  requestedStatus: z.enum(['present', 'absent', 'late', 'excused']),
  reason: z.string().trim().min(1).max(1000),
});

const reviewInput = z.object({ decision: z.enum(['approved', 'rejected']) });

const noticeInput = z.object({
  title: z.string().trim().min(1).max(180),
  body: z.string().trim().min(1).max(10000),
  audience: z.enum(['all', 'parents', 'students', 'staff', 'class']),
  classId: z.uuid().optional(),
  publishAt: z.iso.datetime().optional(),
});

const settingsKeys = [
  'general.timezone', 'general.date_format', 'general.currency',
  'attendance.late_after_minutes', 'attendance.allow_corrections',
  'fees.grace_days', 'admissions.application_open',
  'notifications.parent_absence_alerts',
] as const;

phase1.post('/students/:studentId/leave-requests', requireRoles('school_owner', 'school_admin', 'principal', 'admission_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { studentId } = z.object({ studentId: z.uuid() }).parse(req.params);
    const input = leaveInput.omit({ studentId: true }).parse({ ...req.body, studentId });
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO leave_requests (school_id, student_id, starts_on, ends_on, reason, requested_by)
       VALUES ($1::uuid, $2::uuid, $3::date, $4::date, $5, $6)
       RETURNING leave_request_id, student_id, starts_on, ends_on, reason, status, created_at`,
      [current.schoolId, studentId, input.startsOn, input.endsOn, input.reason, current.firebaseUid],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase1.get('/leave-requests', requireRoles('school_owner', 'school_admin', 'principal', 'teacher', 'admission_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const params = z.object({ status: z.enum(['pending', 'approved', 'rejected', 'cancelled']).optional() }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT lr.leave_request_id, lr.student_id, s.enrollment_number,
              s.first_name, s.last_name, lr.starts_on, lr.ends_on,
              lr.reason, lr.status, lr.requested_by, lr.reviewed_by, lr.reviewed_at
         FROM leave_requests lr JOIN students s
           ON s.school_id = lr.school_id AND s.student_id = lr.student_id
        WHERE lr.school_id = $1::uuid AND ($2::text IS NULL OR lr.status = $2)
        ORDER BY lr.created_at DESC LIMIT 200`, [current.schoolId, params.status ?? null],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase1.patch('/leave-requests/:leaveRequestId', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { leaveRequestId } = z.object({ leaveRequestId: z.uuid() }).parse(req.params);
    const { decision } = reviewInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const updated = await db.query(
        `UPDATE leave_requests SET status = $3, reviewed_by = $4, reviewed_at = now()
          WHERE school_id = $1::uuid AND leave_request_id = $2::uuid AND status = 'pending'
          RETURNING leave_request_id, student_id, starts_on, ends_on, status, reviewed_at`,
        [current.schoolId, leaveRequestId, decision, current.firebaseUid],
      );
      if (!updated.rowCount) return null;
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'attendance.leave_reviewed', 'leave_request', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, leaveRequestId, req.requestId ?? null],
      );
      return updated.rows[0];
    });
    if (!result) { res.status(404).json({ error: { code: 'NOT_FOUND_OR_REVIEWED' } }); return; }
    res.json({ data: result });
  } catch (error) { next(error); }
});

phase1.post('/attendance/corrections', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = correctionInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      if (current.role === 'teacher') {
        const allowed = await db.query(
          `SELECT 1 FROM students s JOIN class_subjects cs
             ON cs.school_id = s.school_id AND cs.class_id = s.class_id
            WHERE s.school_id = $1::uuid AND s.student_id = $2::uuid
              AND cs.teacher_firebase_uid = $3 LIMIT 1`,
          [current.schoolId, input.studentId, current.firebaseUid],
        );
        if (!allowed.rowCount) throw new Error('ATTENDANCE_STUDENT_FORBIDDEN');
      }
      const created = await db.query(
        `INSERT INTO attendance_corrections
           (school_id, student_id, attendance_date, requested_status, reason, requested_by)
         VALUES ($1::uuid, $2::uuid, $3::date, $4, $5, $6)
         RETURNING correction_id, student_id, attendance_date, requested_status, reason, status, created_at`,
        [current.schoolId, input.studentId, input.attendanceDate, input.requestedStatus, input.reason, current.firebaseUid],
      );
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'attendance.correction_requested', 'attendance_correction', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, created.rows[0]!.correction_id, req.requestId ?? null],
      );
      return created.rows[0];
    });
    res.status(201).json({ data: result });
  } catch (error) { next(error); }
});

phase1.get('/attendance/corrections', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT c.correction_id, c.student_id, s.enrollment_number, s.first_name, s.last_name,
              c.attendance_date, c.requested_status, c.reason, c.status,
              c.requested_by, c.reviewed_by, c.reviewed_at
         FROM attendance_corrections c JOIN students s
           ON s.school_id = c.school_id AND s.student_id = c.student_id
        WHERE c.school_id = $1::uuid AND ($2::text <> 'teacher' OR EXISTS (
          SELECT 1 FROM class_subjects cs WHERE cs.school_id = s.school_id
            AND cs.class_id = s.class_id AND cs.teacher_firebase_uid = $3
        )) ORDER BY c.created_at DESC LIMIT 200`, [current.schoolId, current.role, current.firebaseUid],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase1.patch('/attendance/corrections/:correctionId', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { correctionId } = z.object({ correctionId: z.uuid() }).parse(req.params);
    const { decision } = reviewInput.parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const correction = await db.query(
        `UPDATE attendance_corrections SET status = $3, reviewed_by = $4, reviewed_at = now()
          WHERE school_id = $1::uuid AND correction_id = $2::uuid AND status = 'pending'
          RETURNING correction_id, student_id, attendance_date, requested_status, status`,
        [current.schoolId, correctionId, decision, current.firebaseUid],
      );
      const row = correction.rows[0];
      if (!row) return null;
      if (decision === 'approved') {
        await db.query(
          `INSERT INTO attendance_records (school_id, student_id, attendance_date, status, marked_by, note)
           VALUES ($1::uuid, $2::uuid, $3::date, $4, $5, 'Approved attendance correction')
           ON CONFLICT (school_id, student_id, attendance_date)
           DO UPDATE SET status = EXCLUDED.status, marked_by = EXCLUDED.marked_by, note = EXCLUDED.note`,
          [current.schoolId, row.student_id, row.attendance_date, row.requested_status, current.firebaseUid],
        );
      }
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, $3, 'attendance_correction', $4::uuid, $5::uuid)`,
        [current.schoolId, current.firebaseUid, `attendance.correction_${decision}`, correctionId, req.requestId ?? null],
      );
      return row;
    });
    if (!result) { res.status(404).json({ error: { code: 'NOT_FOUND_OR_REVIEWED' } }); return; }
    res.json({ data: result });
  } catch (error) { next(error); }
});

phase1.get('/notifications', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT notification_id, title, body, audience, class_id, publish_at, status, created_at
         FROM notifications WHERE school_id = $1::uuid ORDER BY created_at DESC LIMIT 100`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase1.post('/notifications', requireRoles('school_owner', 'school_admin', 'principal', 'teacher'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = noticeInput.parse(req.body);
    if (input.audience === 'class' && !input.classId) {
      res.status(400).json({ error: { code: 'CLASS_REQUIRED', message: 'Choose a class for a class announcement.' } }); return;
    }
    const created = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO notifications (school_id, title, body, audience, class_id, created_by, publish_at, status)
       VALUES ($1::uuid, $2, $3, $4, $5::uuid, $6, $7::timestamptz, $8)
       RETURNING notification_id, title, body, audience, class_id, publish_at, status, created_at`,
      [current.schoolId, input.title, input.body, input.audience, input.classId ?? null, current.firebaseUid, input.publishAt ?? null, input.publishAt ? 'scheduled' : 'draft'],
    ));
    res.status(201).json({ data: created.rows[0] });
  } catch (error) { next(error); }
});

phase1.post('/notifications/:notificationId/publish', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { notificationId } = z.object({ notificationId: z.uuid() }).parse(req.params);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const published = await db.query(
        `UPDATE notifications SET status = 'published', publish_at = now()
          WHERE school_id = $1::uuid AND notification_id = $2::uuid AND status IN ('draft', 'scheduled')
          RETURNING notification_id, title, audience, status, publish_at`, [current.schoolId, notificationId],
      );
      if (!published.rowCount) return null;
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'notification.published', 'notification', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, notificationId, req.requestId ?? null],
      );
      return published.rows[0];
    });
    if (!result) { res.status(404).json({ error: { code: 'NOT_FOUND_OR_PUBLISHED' } }); return; }
    res.json({ data: result, delivery: 'in_app_feed_only' });
  } catch (error) { next(error); }
});

phase1.get('/settings', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT setting_key, value, updated_by, updated_at FROM system_settings
        WHERE school_id = $1::uuid ORDER BY setting_key`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase1.put('/settings/:key', requireRoles('school_owner', 'school_admin'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { key } = z.object({ key: z.enum(settingsKeys) }).parse(req.params);
    const value = z.json().parse(req.body?.value);
    const saved = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO system_settings (school_id, setting_key, value, updated_by)
       VALUES ($1::uuid, $2, $3::jsonb, $4)
       ON CONFLICT (school_id, setting_key) DO UPDATE
         SET value = EXCLUDED.value, updated_by = EXCLUDED.updated_by, updated_at = now()
       RETURNING setting_key, value, updated_by, updated_at`,
      [current.schoolId, key, JSON.stringify(value), current.firebaseUid],
    ));
    res.json({ data: saved.rows[0] });
  } catch (error) { next(error); }
});

phase1.get('/reports/overview', requireRoles('school_owner', 'school_admin', 'principal', 'finance_officer'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const [students, admissions, attendance, fees] = await Promise.all([
        db.query(`SELECT status, count(*)::int AS count FROM students WHERE school_id = $1::uuid GROUP BY status`, [current.schoolId]),
        db.query(`SELECT status, count(*)::int AS count FROM admissions WHERE school_id = $1::uuid GROUP BY status`, [current.schoolId]),
        db.query(`SELECT status, count(*)::int AS count FROM attendance_records WHERE school_id = $1::uuid AND attendance_date = CURRENT_DATE GROUP BY status`, [current.schoolId]),
        db.query(`SELECT COALESCE(sum(amount_due_paise), 0)::text AS due_paise, COALESCE(sum(amount_paid_paise), 0)::text AS paid_paise FROM fee_accounts WHERE school_id = $1::uuid`, [current.schoolId]),
      ]);
      return { students: students.rows, admissions: admissions.rows, attendanceToday: attendance.rows, fees: fees.rows[0] };
    });
    res.json({ data: result, generatedAt: new Date().toISOString() });
  } catch (error) { next(error); }
});

phase1.get('/audit/events', requireRoles('school_owner', 'school_admin', 'principal'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const params = z.object({ limit: z.coerce.number().int().min(1).max(100).default(50) }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT audit_event_id, actor_firebase_uid, action, entity_type, entity_id, details, request_id, created_at
         FROM audit_events WHERE school_id = $1::uuid ORDER BY created_at DESC LIMIT $2`,
      [current.schoolId, params.limit],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});
