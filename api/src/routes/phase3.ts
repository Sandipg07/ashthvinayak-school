import { Router } from 'express';
import { z } from 'zod';
import { withTenantDb } from '../db.js';
import { requireRoles } from '../middleware/tenant.js';

export const phase3 = Router();

function tenant(req: Express.Request) {
  if (!req.tenant) throw new Error('TENANT_CONTEXT_MISSING');
  return req.tenant;
}

phase3.get('/staff', requireRoles('school_owner', 'school_admin', 'principal', 'hr_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT staff_id, employee_number, full_name, email, primary_phone, designation, status, joined_on
         FROM staff WHERE school_id = $1::uuid ORDER BY full_name`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/staff', requireRoles('school_owner', 'school_admin', 'principal', 'hr_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({
      employeeNumber: z.string().trim().max(40).optional(), fullName: z.string().trim().min(1).max(160),
      email: z.email().optional(), primaryPhone: z.string().trim().max(20).optional(),
      designation: z.string().trim().max(100).optional(), joinedOn: z.iso.date().optional(), firebaseUid: z.string().trim().max(128).optional(),
    }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const created = await db.query(
        `INSERT INTO staff (school_id, firebase_uid, employee_number, full_name, email, primary_phone, designation, joined_on)
         VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8::date)
         RETURNING staff_id, employee_number, full_name, email, primary_phone, designation, status, joined_on`,
        [current.schoolId, input.firebaseUid ?? null, input.employeeNumber ?? null, input.fullName, input.email ?? null, input.primaryPhone ?? null, input.designation ?? null, input.joinedOn ?? null],
      );
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'hr.staff_created', 'staff', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, created.rows[0]!.staff_id, req.requestId ?? null],
      );
      return created.rows[0];
    });
    res.status(201).json({ data: result });
  } catch (error) { next(error); }
});

phase3.post('/staff/:staffId/leave-requests', requireRoles('school_owner', 'school_admin', 'principal', 'hr_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { staffId } = z.object({ staffId: z.uuid() }).parse(req.params);
    const input = z.object({ startsOn: z.iso.date(), endsOn: z.iso.date(), reason: z.string().trim().min(1).max(1000) })
      .refine((value) => value.endsOn >= value.startsOn, { path: ['endsOn'], message: 'End date must not precede start date.' }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO staff_leave_requests (school_id, staff_id, starts_on, ends_on, reason)
       VALUES ($1::uuid, $2::uuid, $3::date, $4::date, $5)
       RETURNING staff_leave_request_id, staff_id, starts_on, ends_on, reason, status, created_at`,
      [current.schoolId, staffId, input.startsOn, input.endsOn, input.reason],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase3.get('/library/books', requireRoles('school_owner', 'school_admin', 'principal', 'librarian'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT book_id, isbn, title, author, category, total_copies, available_copies
         FROM books WHERE school_id = $1::uuid ORDER BY title`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/library/books', requireRoles('school_owner', 'school_admin', 'librarian'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({
      isbn: z.string().trim().max(20).optional(), title: z.string().trim().min(1).max(240),
      author: z.string().trim().max(160).optional(), category: z.string().trim().max(100).optional(),
      copies: z.number().int().min(0).max(100000).default(1),
    }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO books (school_id, isbn, title, author, category, total_copies, available_copies)
       VALUES ($1::uuid, $2, $3, $4, $5, $6, $6)
       RETURNING book_id, isbn, title, author, category, total_copies, available_copies`,
      [current.schoolId, input.isbn ?? null, input.title, input.author ?? null, input.category ?? null, input.copies],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase3.get('/library/loans', requireRoles('school_owner', 'school_admin', 'principal', 'librarian'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { status } = z.object({ status: z.enum(['active', 'returned', 'all']).default('all') }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT l.library_loan_id, l.book_id, b.title AS book_title, l.student_id, l.staff_id,
              COALESCE(NULLIF(TRIM(s.first_name || ' ' || s.last_name), ''), st.full_name) AS borrower_name,
              l.issued_at, l.due_on, l.returned_at, l.fine_paise,
              (l.returned_at IS NULL AND l.due_on < CURRENT_DATE) AS overdue
         FROM library_loans l
         JOIN books b ON b.school_id = l.school_id AND b.book_id = l.book_id
         LEFT JOIN students s ON s.school_id = l.school_id AND s.student_id = l.student_id
         LEFT JOIN staff st ON st.school_id = l.school_id AND st.staff_id = l.staff_id
        WHERE l.school_id = $1::uuid
          AND ($2 = 'all'
               OR ($2 = 'active' AND l.returned_at IS NULL)
               OR ($2 = 'returned' AND l.returned_at IS NOT NULL))
        ORDER BY l.issued_at DESC
        LIMIT 200`, [current.schoolId, status],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/library/loans', requireRoles('school_owner', 'school_admin', 'librarian'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({ bookId: z.uuid(), studentId: z.uuid().optional(), staffId: z.uuid().optional(), dueOn: z.iso.date() })
      .refine((value) => Boolean(value.studentId) !== Boolean(value.staffId), { message: 'Choose exactly one student or staff borrower.' }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const book = await db.query(`SELECT available_copies FROM books WHERE school_id = $1::uuid AND book_id = $2::uuid FOR UPDATE`, [current.schoolId, input.bookId]);
      if (!book.rows[0] || Number(book.rows[0].available_copies) < 1) return null;
      const loan = await db.query(
        `INSERT INTO library_loans (school_id, book_id, student_id, staff_id, due_on)
         VALUES ($1::uuid, $2::uuid, $3::uuid, $4::uuid, $5::date)
         RETURNING library_loan_id, book_id, student_id, staff_id, issued_at, due_on`,
        [current.schoolId, input.bookId, input.studentId ?? null, input.staffId ?? null, input.dueOn],
      );
      await db.query(`UPDATE books SET available_copies = available_copies - 1 WHERE school_id = $1::uuid AND book_id = $2::uuid`, [current.schoolId, input.bookId]);
      return loan.rows[0];
    });
    if (!result) { res.status(409).json({ error: { code: 'BOOK_UNAVAILABLE' } }); return; }
    res.status(201).json({ data: result });
  } catch (error) { next(error); }
});

phase3.get('/staff/leave-requests', requireRoles('school_owner', 'school_admin', 'principal', 'hr_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { status } = z.object({ status: z.enum(['pending', 'approved', 'rejected', 'cancelled', 'all']).default('all') }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT l.staff_leave_request_id, l.staff_id, st.full_name AS staff_name, l.starts_on, l.ends_on,
              l.reason, l.status, l.reviewed_by, l.created_at
         FROM staff_leave_requests l
         JOIN staff st ON st.school_id = l.school_id AND st.staff_id = l.staff_id
        WHERE l.school_id = $1::uuid AND ($2 = 'all' OR l.status = $2)
        ORDER BY l.created_at DESC
        LIMIT 200`, [current.schoolId, status],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/library/loans/:loanId/return', requireRoles('school_owner', 'school_admin', 'librarian'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { loanId } = z.object({ loanId: z.uuid() }).parse(req.params);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const loan = await db.query(`SELECT book_id FROM library_loans WHERE school_id = $1::uuid AND library_loan_id = $2::uuid AND returned_at IS NULL FOR UPDATE`, [current.schoolId, loanId]);
      if (!loan.rows[0]) return null;
      const returned = await db.query(`UPDATE library_loans SET returned_at = now() WHERE school_id = $1::uuid AND library_loan_id = $2::uuid RETURNING library_loan_id, book_id, returned_at`, [current.schoolId, loanId]);
      await db.query(`UPDATE books SET available_copies = LEAST(total_copies, available_copies + 1) WHERE school_id = $1::uuid AND book_id = $2::uuid`, [current.schoolId, loan.rows[0].book_id]);
      return returned.rows[0];
    });
    if (!result) { res.status(404).json({ error: { code: 'ACTIVE_LOAN_NOT_FOUND' } }); return; }
    res.json({ data: result });
  } catch (error) { next(error); }
});

phase3.get('/transport/vehicles', requireRoles('school_owner', 'school_admin', 'principal', 'transport_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT vehicle_id, registration_number, capacity, insurance_expires_on, fitness_expires_on, status
         FROM vehicles WHERE school_id = $1::uuid ORDER BY registration_number`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/transport/vehicles', requireRoles('school_owner', 'school_admin', 'transport_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({
      registrationNumber: z.string().trim().min(1).max(30), capacity: z.number().int().positive().max(500),
      insuranceExpiresOn: z.iso.date().optional(), fitnessExpiresOn: z.iso.date().optional(),
    }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO vehicles (school_id, registration_number, capacity, insurance_expires_on, fitness_expires_on)
       VALUES ($1::uuid, $2, $3, $4::date, $5::date)
       RETURNING vehicle_id, registration_number, capacity, insurance_expires_on, fitness_expires_on, status`,
      [current.schoolId, input.registrationNumber, input.capacity, input.insuranceExpiresOn ?? null, input.fitnessExpiresOn ?? null],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase3.get('/transport/routes', requireRoles('school_owner', 'school_admin', 'principal', 'transport_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT r.route_id, r.name, r.is_active, r.vehicle_id, v.registration_number,
              COALESCE(
                json_agg(
                  json_build_object('stop_id', s.stop_id, 'name', s.name, 'sequence', s.sequence, 'arrival_time', s.arrival_time)
                  ORDER BY s.sequence
                ) FILTER (WHERE s.stop_id IS NOT NULL),
                '[]'::json
              ) AS stops
         FROM transport_routes r
         LEFT JOIN vehicles v ON v.school_id = r.school_id AND v.vehicle_id = r.vehicle_id
         LEFT JOIN transport_stops s ON s.school_id = r.school_id AND s.route_id = r.route_id
        WHERE r.school_id = $1::uuid
        GROUP BY r.route_id, r.name, r.is_active, r.vehicle_id, v.registration_number
        ORDER BY r.name`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/transport/routes', requireRoles('school_owner', 'school_admin', 'transport_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({ name: z.string().trim().min(1).max(120), vehicleId: z.uuid().optional() }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO transport_routes (school_id, vehicle_id, name)
       VALUES ($1::uuid, $2::uuid, $3) RETURNING route_id, vehicle_id, name, is_active`,
      [current.schoolId, input.vehicleId ?? null, input.name],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase3.post('/transport/routes/:routeId/stops', requireRoles('school_owner', 'school_admin', 'transport_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { routeId } = z.object({ routeId: z.uuid() }).parse(req.params);
    const input = z.object({ name: z.string().trim().min(1).max(140), sequence: z.number().int().positive(), arrivalTime: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/).optional() }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO transport_stops (school_id, route_id, name, sequence, arrival_time)
       VALUES ($1::uuid, $2::uuid, $3, $4, $5::time)
       RETURNING stop_id, route_id, name, sequence, arrival_time`,
      [current.schoolId, routeId, input.name, input.sequence, input.arrivalTime ?? null],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase3.get('/transport/assignments', requireRoles('school_owner', 'school_admin', 'principal', 'transport_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT a.student_id, NULLIF(TRIM(s.first_name || ' ' || s.last_name), '') AS student_name,
              a.route_id, r.name AS route_name, a.stop_id, st.name AS stop_name, a.starts_on, a.ends_on
         FROM transport_assignments a
         JOIN students s ON s.school_id = a.school_id AND s.student_id = a.student_id
         JOIN transport_routes r ON r.school_id = a.school_id AND r.route_id = a.route_id
         JOIN transport_stops st ON st.school_id = a.school_id AND st.stop_id = a.stop_id
        WHERE a.school_id = $1::uuid AND (a.ends_on IS NULL OR a.ends_on >= CURRENT_DATE)
        ORDER BY student_name`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/transport/assignments', requireRoles('school_owner', 'school_admin', 'transport_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({ studentId: z.uuid(), routeId: z.uuid(), stopId: z.uuid(), startsOn: z.iso.date().optional(), endsOn: z.iso.date().optional() }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const stop = await db.query(`SELECT 1 FROM transport_stops WHERE school_id = $1::uuid AND stop_id = $2::uuid AND route_id = $3::uuid`, [current.schoolId, input.stopId, input.routeId]);
      if (!stop.rowCount) return null;
      const saved = await db.query(
        `INSERT INTO transport_assignments (school_id, student_id, route_id, stop_id, starts_on, ends_on)
         VALUES ($1::uuid, $2::uuid, $3::uuid, $4::uuid, COALESCE($5::date, CURRENT_DATE), $6::date)
         ON CONFLICT (school_id, student_id) DO UPDATE SET route_id = EXCLUDED.route_id,
           stop_id = EXCLUDED.stop_id, starts_on = EXCLUDED.starts_on, ends_on = EXCLUDED.ends_on
         RETURNING student_id, route_id, stop_id, starts_on, ends_on`,
        [current.schoolId, input.studentId, input.routeId, input.stopId, input.startsOn ?? null, input.endsOn ?? null],
      );
      return saved.rows[0];
    });
    if (!result) { res.status(400).json({ error: { code: 'INVALID_ROUTE_STOP' } }); return; }
    res.json({ data: result });
  } catch (error) { next(error); }
});

phase3.get('/inventory/items', requireRoles('school_owner', 'school_admin', 'principal', 'inventory_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT item_id, sku, name, category, unit, quantity, reorder_level,
              quantity <= reorder_level AS low_stock, updated_at
         FROM inventory_items WHERE school_id = $1::uuid ORDER BY name`, [current.schoolId],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/inventory/items', requireRoles('school_owner', 'school_admin', 'inventory_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({ sku: z.string().trim().max(60).optional(), name: z.string().trim().min(1).max(180), category: z.string().trim().max(100).optional(), unit: z.string().trim().min(1).max(30).default('unit'), quantity: z.number().min(0).default(0), reorderLevel: z.number().min(0).default(0) }).parse(req.body);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `INSERT INTO inventory_items (school_id, sku, name, category, unit, quantity, reorder_level)
       VALUES ($1::uuid, $2, $3, $4, $5, $6, $7)
       RETURNING item_id, sku, name, category, unit, quantity, reorder_level`,
      [current.schoolId, input.sku ?? null, input.name, input.category ?? null, input.unit, input.quantity, input.reorderLevel],
    ));
    res.status(201).json({ data: result.rows[0] });
  } catch (error) { next(error); }
});

phase3.post('/inventory/items/:itemId/stock-transactions', requireRoles('school_owner', 'school_admin', 'inventory_manager'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { itemId } = z.object({ itemId: z.uuid() }).parse(req.params);
    const input = z.object({ quantityDelta: z.number().refine((value) => value !== 0), reason: z.enum(['received', 'issued', 'adjustment', 'return']), reference: z.string().trim().max(200).optional() }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const update = await db.query(
        `UPDATE inventory_items SET quantity = quantity + $3, updated_at = now()
          WHERE school_id = $1::uuid AND item_id = $2::uuid AND quantity + $3 >= 0
          RETURNING item_id, quantity`, [current.schoolId, itemId, input.quantityDelta],
      );
      if (!update.rowCount) return null;
      const movement = await db.query(
        `INSERT INTO stock_transactions (school_id, item_id, quantity_delta, reason, reference, recorded_by)
         VALUES ($1::uuid, $2::uuid, $3, $4, $5, $6)
         RETURNING stock_transaction_id, item_id, quantity_delta, reason, reference, created_at`,
        [current.schoolId, itemId, input.quantityDelta, input.reason, input.reference ?? null, current.firebaseUid],
      );
      return { movement: movement.rows[0], currentQuantity: update.rows[0]!.quantity };
    });
    if (!result) { res.status(409).json({ error: { code: 'ITEM_NOT_FOUND_OR_STOCK_NEGATIVE' } }); return; }
    res.status(201).json({ data: result });
  } catch (error) { next(error); }
});

phase3.get('/visitors', requireRoles('school_owner', 'school_admin', 'principal', 'receptionist'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { status } = z.object({ status: z.enum(['open', 'closed', 'all']).default('all') }).parse(req.query);
    const result = await withTenantDb(current.schoolId, (db) => db.query(
      `SELECT v.visit_id, vt.visitor_id, vt.full_name, vt.phone, vt.organization,
              v.host_name, v.purpose, v.status, v.checked_in_at, v.checked_out_at
         FROM visits v
         JOIN visitors vt ON vt.school_id = v.school_id AND vt.visitor_id = v.visitor_id
        WHERE v.school_id = $1::uuid
          AND ($2 = 'all'
               OR ($2 = 'open' AND v.status IN ('expected', 'checked_in'))
               OR ($2 = 'closed' AND v.status IN ('checked_out', 'cancelled')))
        ORDER BY v.checked_in_at DESC NULLS LAST
        LIMIT 200`, [current.schoolId, status],
    ));
    res.json({ data: result.rows });
  } catch (error) { next(error); }
});

phase3.post('/visitors', requireRoles('school_owner', 'school_admin', 'principal', 'receptionist'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const input = z.object({ fullName: z.string().trim().min(1).max(160), phone: z.string().trim().max(20).optional(), organization: z.string().trim().max(160).optional(), hostName: z.string().trim().max(160).optional(), purpose: z.string().trim().min(1).max(1000) }).parse(req.body);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const visitor = await db.query(
        `INSERT INTO visitors (school_id, full_name, phone, organization)
         VALUES ($1::uuid, $2, $3, $4) RETURNING visitor_id, full_name, phone, organization`,
        [current.schoolId, input.fullName, input.phone ?? null, input.organization ?? null],
      );
      const visit = await db.query(
        `INSERT INTO visits (school_id, visitor_id, host_name, purpose, status, checked_in_at, recorded_by)
         VALUES ($1::uuid, $2::uuid, $3, $4, 'checked_in', now(), $5)
         RETURNING visit_id, visitor_id, host_name, purpose, status, checked_in_at`,
        [current.schoolId, visitor.rows[0]!.visitor_id, input.hostName ?? null, input.purpose, current.firebaseUid],
      );
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'visitor.checked_in', 'visit', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, visit.rows[0]!.visit_id, req.requestId ?? null],
      );
      return { visitor: visitor.rows[0], visit: visit.rows[0] };
    });
    res.status(201).json({ data: result });
  } catch (error) { next(error); }
});

phase3.post('/visits/:visitId/check-out', requireRoles('school_owner', 'school_admin', 'principal', 'receptionist'), async (req, res, next) => {
  try {
    const current = tenant(req);
    const { visitId } = z.object({ visitId: z.uuid() }).parse(req.params);
    const result = await withTenantDb(current.schoolId, async (db) => {
      const updated = await db.query(
        `UPDATE visits SET status = 'checked_out', checked_out_at = now()
          WHERE school_id = $1::uuid AND visit_id = $2::uuid AND status = 'checked_in'
          RETURNING visit_id, visitor_id, status, checked_in_at, checked_out_at`, [current.schoolId, visitId],
      );
      if (!updated.rowCount) return null;
      await db.query(
        `INSERT INTO audit_events (school_id, actor_firebase_uid, action, entity_type, entity_id, request_id)
         VALUES ($1::uuid, $2, 'visitor.checked_out', 'visit', $3::uuid, $4::uuid)`,
        [current.schoolId, current.firebaseUid, visitId, req.requestId ?? null],
      );
      return updated.rows[0];
    });
    if (!result) { res.status(404).json({ error: { code: 'ACTIVE_VISIT_NOT_FOUND' } }); return; }
    res.json({ data: result });
  } catch (error) { next(error); }
});
