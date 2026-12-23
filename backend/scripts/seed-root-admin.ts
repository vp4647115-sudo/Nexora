import 'dotenv/config';
import * as crypto from 'crypto';
import * as admin from 'firebase-admin';
import { createClient } from '@supabase/supabase-js';

async function main() {
  const supabaseUrl = process.env.SUPABASE_URL;
  const supabaseKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  const projectId = process.env.FIREBASE_PROJECT_ID;
  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  const privateKey = (process.env.FIREBASE_PRIVATE_KEY || '').replace(/\\n/g, '\n');

  if (!supabaseUrl || !supabaseKey || supabaseKey.includes('replace-with')) {
    throw new Error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in backend/.env');
  }
  if (!projectId || !clientEmail || !privateKey || privateKey.includes('REPLACE')) {
    throw new Error('Missing FIREBASE_PROJECT_ID, FIREBASE_CLIENT_EMAIL, or FIREBASE_PRIVATE_KEY in backend/.env');
  }

  const adminEmail = process.env.ADMIN_EMAIL || 'admin@nexora.college.edu';
  const adminName = process.env.ADMIN_NAME || 'Vaibhav Patil';
  const adminId = process.env.ADMIN_ID || 'ADM01';
  const adminPhone = process.env.ADMIN_PHONE || '+919999999999';
  const generatedPassword = crypto.randomBytes(12).toString('base64url');

  const app = admin.initializeApp({
    credential: admin.credential.cert({ projectId, clientEmail, privateKey }),
  });

  let fbUser: admin.auth.UserRecord;
  try {
    fbUser = await app.auth().getUserByEmail(adminEmail);
    fbUser = await app.auth().updateUser(fbUser.uid, {
      password: generatedPassword,
      disabled: false,
      emailVerified: true,
    });
  } catch {
    fbUser = await app.auth().createUser({
      email: adminEmail,
      password: generatedPassword,
      displayName: adminName,
      emailVerified: true,
    });
  }

  await app.auth().setCustomUserClaims(fbUser.uid, {
    role: 'Admin',
    adminId,
    isRootAdmin: true,
  });

  const supabase = createClient(supabaseUrl, supabaseKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userRow, error: userErr } = await supabase
    .from('users')
    .upsert(
      {
        firebase_uid: fbUser.uid,
        username: adminId.toLowerCase(),
        email: adminEmail,
        mobile_number: adminPhone,
        email_verified: true,
        mobile_verified: true,
        role: 'Admin',
        status: 'APPROVED',
        must_change_password: true,
      },
      { onConflict: 'email' },
    )
    .select('id')
    .single();

  if (userErr || !userRow) {
    throw new Error(`Supabase users upsert failed: ${userErr?.message}`);
  }

  const { error: profileErr } = await supabase.from('admin_profiles').upsert(
    {
      user_id: userRow.id,
      admin_id: adminId,
      employee_id: adminId,
      full_name: adminName,
      is_root_admin: true,
      scope_label: 'Diploma · Computer Engineering · Years 2–3',
      designation: 'Root Administrator / HOD',
    },
    { onConflict: 'admin_id' },
  );

  if (profileErr) {
    throw new Error(`Supabase admin_profiles upsert failed: ${profileErr.message}`);
  }

  console.log('=== NEXORA ROOT ADMIN PROVISIONED ===');
  console.log(`Admin ID : ${adminId}`);
  console.log(`Username : ${adminId.toLowerCase()}`);
  console.log(`Email    : ${adminEmail}`);
  console.log(`Password : ${generatedPassword}`);
  console.log('Change this password after your first sign-in.');
}

main().catch((err) => {
  console.error('Seed failed:', err.message);
  process.exit(1);
});
