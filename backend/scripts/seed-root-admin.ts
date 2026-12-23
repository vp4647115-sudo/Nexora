import * as crypto from 'crypto';
import * as fs from 'fs';
import * as path from 'path';
import { createClient } from '@supabase/supabase-js';
import * as admin from 'firebase-admin';

function loadEnv(envPath: string): Record<string, string> {
  const out: Record<string, string> = {};
  if (!fs.existsSync(envPath)) return out;
  for (const line of fs.readFileSync(envPath, 'utf8').split(/\r?\n/)) {
    const m = line.match(/^([^#=]+)=(.*)$/);
    if (m) {
      out[m[1].trim()] = m[2].trim().replace(/^['"]|['"]$/g, '');
    }
  }
  return out;
}

async function main() {
  const env = { ...loadEnv(path.resolve(__dirname, '../.env')), ...process.env };
  const supabaseUrl = env.SUPABASE_URL;
  const supabaseKey = env.SUPABASE_SERVICE_ROLE_KEY;
  if (!supabaseUrl || !supabaseKey) {
    throw new Error('SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required in backend/.env');
  }

  // Initialize Firebase Admin
  if (!admin.apps.length) {
    if (env.FIREBASE_SERVICE_ACCOUNT_JSON) {
      const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
      admin.initializeApp({ credential: admin.credential.cert(sa) });
    } else if (env.GOOGLE_APPLICATION_CREDENTIALS_PATH) {
      const sa = JSON.parse(fs.readFileSync(env.GOOGLE_APPLICATION_CREDENTIALS_PATH, 'utf8'));
      admin.initializeApp({ credential: admin.credential.cert(sa) });
    } else {
      throw new Error('FIREBASE_SERVICE_ACCOUNT_JSON or GOOGLE_APPLICATION_CREDENTIALS_PATH is required.');
    }
  }

  const adminId = env.ADMIN_SEED_ID || 'ADM-001';
  const username = (env.ADMIN_SEED_USERNAME || 'nexora_admin').toLowerCase();
  const email = (env.ADMIN_SEED_EMAIL || (env.ADMIN_EMAILS || '').split(',')[0] || 'admin@nexora.edu').trim().toLowerCase();
  const fullName = env.ADMIN_SEED_NAME || 'NEXORA Root Administrator';
  const mobile = env.ADMIN_SEED_MOBILE || '9999999999';
  const password = env.ADMIN_SEED_PASSWORD || `Nexora#${crypto.randomBytes(6).toString('base64url')}9!`;

  // 1. Create or update Firebase Auth user
  let fbUser: admin.auth.UserRecord;
  try {
    fbUser = await admin.auth().getUserByEmail(email);
    fbUser = await admin.auth().updateUser(fbUser.uid, {
      password,
      emailVerified: true,
      displayName: fullName,
      disabled: false,
    });
  } catch (err: unknown) {
    const code = (err as { code?: string })?.code;
    if (code !== 'auth/user-not-found') throw err;
    fbUser = await admin.auth().createUser({
      email,
      password,
      emailVerified: true,
      displayName: fullName,
    });
  }

  await admin.auth().setCustomUserClaims(fbUser.uid, {
    role: 'Admin',
    status: 'APPROVED',
  });

  // 2. Upsert into Supabase users & admin_profiles
  const sb = createClient(supabaseUrl, supabaseKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userRow, error: userErr } = await sb
    .from('users')
    .upsert(
      {
        firebase_uid: fbUser.uid,
        username,
        email,
        mobile,
        full_name: fullName,
        role: 'Admin',
        status: 'APPROVED',
        email_verified: true,
        mobile_verified: true,
      },
      { onConflict: 'email' },
    )
    .select('id')
    .single();

  if (userErr || !userRow) {
    throw new Error(`Failed to upsert Supabase user: ${userErr?.message || 'unknown error'}`);
  }

  const { error: adminErr } = await sb.from('admin_profiles').upsert(
    {
      user_id: userRow.id,
      admin_id: adminId,
      is_root_admin: true,
    },
    { onConflict: 'admin_id' },
  );

  if (adminErr) {
    throw new Error(`Failed to upsert admin_profiles: ${adminErr.message}`);
  }

  console.log('=== NEXORA Root Admin Ready ===');
  console.log(`Admin ID : ${adminId}`);
  console.log(`Username : ${username}`);
  console.log(`Email    : ${email}`);
  console.log(`Password : ${password}`);
}

main().catch((e) => {
  console.error('Seed failed:', e instanceof Error ? e.message : e);
  process.exit(1);
});
