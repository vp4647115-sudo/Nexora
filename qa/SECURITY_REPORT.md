# NEXORA ERP — Security Assessment Report (`SECURITY_REPORT.md`)

## 1. Controls Verified
- **Authentication & RBAC**: Verified via `api_security.spec.ts` (`401` on missing token, `403` on cross-role access).
- **Input Validation**: `ValidationPipe({ whitelist: true, forbidNonWhitelisted: true })` blocks mass-assignment/parameter injection on DTOs.
- **Marks & Result Isolation**: Confirmed Students only receive their own `PUBLISHED` rows (`DRAFT` and other students' marks are filtered out).
- **Payment Integrity**: Razorpay order amounts are computed server-side from `fee_installments`/`examination_fees`; HMAC-SHA256 signatures are verified using `crypto.timingSafeEqual` for both client callbacks and webhooks (`rawBody: true`).
- **Mobile Secret Hygiene**: No Firebase Admin keys, Supabase service-role keys, Google OAuth refresh tokens, or Razorpay secrets exist inside `nexora_erp_android/`. Session tokens are stored in `FlutterSecureStorage` (Android Keystore).
- **Database RLS**: Enabled on all user, profile, financial, notification, and drive registry tables in `002_nexora_rls_policies.sql`.

## 2. Residual / Unexecuted Security Scans
- **OWASP ZAP** DAST scan and **MobSF** APK static/dynamic binary scan were not executed locally (tools not installed) and are required in CI/staging before production release.
