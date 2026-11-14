import fs from 'node:fs';
import path from 'node:path';
import {
  applicationDefault,
  cert,
  getApps,
  initializeApp,
  type Credential,
} from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { env, isProduction } from './env';

export const isFirebaseConfigured = Boolean(
  env.FIREBASE_SERVICE_ACCOUNT || env.FIREBASE_SERVICE_ACCOUNT_PATH,
);

function loadCredential(): Credential {
  if (env.FIREBASE_SERVICE_ACCOUNT) {
    return cert(JSON.parse(env.FIREBASE_SERVICE_ACCOUNT));
  }

  if (env.FIREBASE_SERVICE_ACCOUNT_PATH) {
    const absolute = path.resolve(env.FIREBASE_SERVICE_ACCOUNT_PATH);
    if (!fs.existsSync(absolute)) {
      throw new Error(`Firebase service account file not found at ${absolute}`);
    }
    return cert(JSON.parse(fs.readFileSync(absolute, 'utf8')));
  }

  // Application Default Credentials (useful on Google Cloud / when
  // GOOGLE_APPLICATION_CREDENTIALS is set).
  return applicationDefault();
}

if (isProduction && !isFirebaseConfigured && !process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  throw new Error(
    'Firebase Admin credentials are required in production. Set FIREBASE_SERVICE_ACCOUNT or FIREBASE_SERVICE_ACCOUNT_PATH.',
  );
}

if (!getApps().length) {
  initializeApp({
    credential: loadCredential(),
    projectId: env.FIREBASE_PROJECT_ID || undefined,
  });
}

export const firebaseAuth = getAuth();
