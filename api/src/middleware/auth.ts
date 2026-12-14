import type { NextFunction, Request, Response } from 'express';
import { verifyFirebaseIdToken } from '../firebase.js';

export async function requireIdentity(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  const header = req.header('authorization');
  const match = header?.match(/^Bearer\s+(.+)$/i);
  if (!match) {
    res.status(401).json({ error: { code: 'UNAUTHENTICATED', message: 'Sign in is required.' }, requestId: req.requestId });
    return;
  }

  try {
    req.identity = await verifyFirebaseIdToken(match[1]!);
    next();
  } catch (error) {
    if (error instanceof Error && error.message === 'FIREBASE_NOT_CONFIGURED') {
      res.status(503).json({ error: { code: 'AUTH_NOT_CONFIGURED', message: 'Authentication service is not configured.' }, requestId: req.requestId });
      return;
    }
    res.status(401).json({ error: { code: 'INVALID_TOKEN', message: 'The session token is invalid or expired.' }, requestId: req.requestId });
  }
}
