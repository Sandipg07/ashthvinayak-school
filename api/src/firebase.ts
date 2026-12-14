import {
  applicationDefault,
  cert,
  getApps,
  initializeApp,
} from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { config } from './config.js';

function getFirebaseAuth() {
  if (!config.firebaseProjectId) {
    throw new Error('FIREBASE_NOT_CONFIGURED');
  }

  if (getApps().length === 0) {
    const encoded = config.firebaseServiceAccountBase64;
    const credential = encoded
      ? cert(JSON.parse(Buffer.from(encoded, 'base64').toString('utf8')))
      : applicationDefault();

    initializeApp({
      credential,
      projectId: config.firebaseProjectId,
    });
  }

  return getAuth();
}

export async function verifyFirebaseIdToken(token: string) {
  return getFirebaseAuth().verifyIdToken(token, true);
}
