import { randomUUID } from 'node:crypto';
import cors from 'cors';
import express, { type ErrorRequestHandler } from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import { ZodError } from 'zod';
import { config } from './config.js';
import { pool } from './db.js';
import { requestId } from './middleware/request-id.js';
import { v1 } from './routes/v1.js';

export const app = express();
if (config.trustProxy) app.set('trust proxy', 1);
app.disable('x-powered-by');
app.use(helmet());
app.use(cors({
  origin(origin, callback) {
    if (!origin || config.corsOrigins.includes(origin)) {
      callback(null, true);
      return;
    }
    callback(new Error('CORS_ORIGIN_DENIED'));
  },
  credentials: true,
}));
app.use(requestId);
app.use(express.json({ limit: '1mb', strict: true }));
app.use(rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 300,
  standardHeaders: 'draft-8',
  legacyHeaders: false,
  handler(_req, res) {
    res.status(429).json({ error: { code: 'RATE_LIMITED', message: 'Too many requests. Try again later.' } });
  },
}));

app.get('/health/live', (_req, res) => res.json({ status: 'ok' }));
app.get('/health/ready', async (_req, res) => {
  if (!process.env.DATABASE_URL) {
    res.status(503).json({ status: 'not_ready', database: 'not_configured' });
    return;
  }
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ready', database: 'connected' });
  } catch {
    res.status(503).json({ status: 'not_ready', database: 'unavailable' });
  }
});

app.use('/api/v1', v1);

app.use((_req, res) => {
  res.status(404).json({ error: { code: 'NOT_FOUND', message: 'Route not found.' } });
});

const errorHandler: ErrorRequestHandler = (error, req, res, _next) => {
  if (error instanceof ZodError) {
    res.status(400).json({
      error: {
        code: 'VALIDATION_ERROR',
        message: 'Check the submitted fields and try again.',
        details: error.issues.map((issue) => ({ field: issue.path.join('.'), message: issue.message })),
      },
      requestId: req.requestId,
    });
    return;
  }
  if (error instanceof Error && error.message === 'DATABASE_NOT_CONFIGURED') {
    res.status(503).json({ error: { code: 'DATABASE_NOT_CONFIGURED', message: 'The school data service is not configured.' }, requestId: req.requestId });
    return;
  }
  if (error instanceof Error && error.message === 'FEE_ASSIGNMENT_REFERENCE_NOT_FOUND') {
    res.status(404).json({ error: { code: 'FEE_ASSIGNMENT_REFERENCE_NOT_FOUND', message: 'Student or active fee structure was not found.' }, requestId: req.requestId });
    return;
  }
  if (error instanceof Error && error.message === 'FEE_ACCOUNT_NOT_FOUND') {
    res.status(404).json({ error: { code: 'FEE_ACCOUNT_NOT_FOUND', message: 'Fee account was not found.' }, requestId: req.requestId });
    return;
  }
  if (error instanceof Error && ['PAYMENT_EXCEEDS_BALANCE', 'IDEMPOTENCY_KEY_REUSED'].includes(error.message)) {
    const reusedKey = error.message === 'IDEMPOTENCY_KEY_REUSED';
    res.status(409).json({
      error: {
        code: error.message,
        message: reusedKey ? 'This idempotency key was already used for a different payment.' : 'The payment amount exceeds the outstanding balance.',
      },
      requestId: req.requestId,
    });
    return;
  }
  if (error instanceof Error && error.message === 'ATTENDANCE_STUDENT_FORBIDDEN') {
    res.status(403).json({ error: { code: 'ATTENDANCE_STUDENT_FORBIDDEN', message: 'You can only mark attendance for your assigned classes.' }, requestId: req.requestId });
    return;
  }
  if (error instanceof Error && ['EXAM_RESULT_FORBIDDEN', 'ASSIGNMENT_SCOPE_FORBIDDEN'].includes(error.message)) {
    res.status(403).json({ error: { code: error.message, message: 'You can only work with your assigned classes and subjects.' }, requestId: req.requestId });
    return;
  }
  const databaseCode = error && typeof error === 'object' && 'code' in error
    ? String((error as { code: unknown }).code)
    : '';
  if (['23505', '23503', '23514'].includes(databaseCode)) {
    res.status(databaseCode === '23505' ? 409 : 400).json({
      error: {
        code: databaseCode === '23505' ? 'CONFLICT' : 'INVALID_REFERENCE',
        message: databaseCode === '23505'
          ? 'A record with these unique values already exists.'
          : 'One or more referenced values are invalid for this school.',
      },
      requestId: req.requestId,
    });
    return;
  }
  const requestIdValue = req.requestId ?? randomUUID();
  console.error(JSON.stringify({ level: 'error', requestId: requestIdValue, errorName: error instanceof Error ? error.name : 'UnknownError' }));
  res.status(500).json({ error: { code: 'INTERNAL_ERROR', message: 'The request could not be completed.' }, requestId: requestIdValue });
};
app.use(errorHandler);
