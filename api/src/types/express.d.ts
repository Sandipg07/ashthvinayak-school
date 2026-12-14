import type { DecodedIdToken } from 'firebase-admin/auth';

declare global {
  namespace Express {
    interface Request {
      identity?: DecodedIdToken;
      tenant?: {
        schoolId: string;
        firebaseUid: string;
        role: string;
      };
      requestId?: string;
    }
  }
}

export {};
