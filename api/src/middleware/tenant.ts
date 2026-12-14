import type { NextFunction, Request, Response } from 'express';
import { z } from 'zod';
import { pool } from '../db.js';

const schoolIdSchema = z.string().uuid();

export async function requireTenant(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  const identity = req.identity;
  const requestedSchoolId = req.header('x-school-id');

  if (!identity) {
    res.status(401).json({ error: { code: 'UNAUTHENTICATED', message: 'Sign in is required.' }, requestId: req.requestId });
    return;
  }
  if (!requestedSchoolId || !schoolIdSchema.safeParse(requestedSchoolId).success) {
    res.status(400).json({ error: { code: 'SCHOOL_CONTEXT_REQUIRED', message: 'Select an active school workspace.' }, requestId: req.requestId });
    return;
  }
  if (!process.env.DATABASE_URL) {
    res.status(503).json({ error: { code: 'DATABASE_NOT_CONFIGURED', message: 'The school data service is not configured.' }, requestId: req.requestId });
    return;
  }

  try {
    const membership = await pool.query<{ school_id: string; role: string }>(
      `SELECT school_id::text, role
         FROM school_memberships
        WHERE firebase_uid = $1
          AND school_id = $2::uuid
          AND status = 'active'
        LIMIT 1`,
      [identity.uid, requestedSchoolId],
    );

    const row = membership.rows[0];
    if (!row) {
      res.status(403).json({ error: { code: 'SCHOOL_ACCESS_DENIED', message: 'You do not have access to this school workspace.' }, requestId: req.requestId });
      return;
    }

    req.tenant = {
      schoolId: row.school_id,
      firebaseUid: identity.uid,
      role: row.role,
    };
    next();
  } catch (error) {
    next(error);
  }
}

export function requireRoles(...roles: string[]) {
  return (req: Request, res: Response, next: NextFunction) => {
    if (!req.tenant || !roles.includes(req.tenant.role)) {
      res.status(403).json({ error: { code: 'FORBIDDEN', message: 'Your role cannot perform this action.' }, requestId: req.requestId });
      return;
    }
    next();
  };
}
