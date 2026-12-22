# Security Controls (`Security.md`)

- **Authentication**: Firebase ID tokens verified server-side (`verifyIdToken(token, true)`). No plaintext passwords stored.
- **Authorization**: `FirebaseAuthGuard` + `RolesGuard` enforce `APPROVED` status and role-based access (`Student`, `Teacher`, `Admin`, `Parent`).
- **Database**: Supabase PostgreSQL Row Level Security (RLS) enabled on all user/financial/private tables.
- **Payments**: Server-side fee calculation, idempotency keys, HMAC-SHA256 Razorpay signature and webhook verification.
- **Secrets**: Firebase Admin keys, Supabase service-role key, Google OAuth refresh token, and Razorpay secrets stay strictly on the server (`.env`), never inside the Android APK.
- **Hardening**: `helmet`, `ThrottlerGuard` rate limiting, strict `ValidationPipe`, and `audit_logs`.
