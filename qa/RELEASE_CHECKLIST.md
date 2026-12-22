# NEXORA ERP — Production Release Checklist (`RELEASE_CHECKLIST.md`)

- [x] Normalized Supabase PostgreSQL schema & RLS policies (`001_nexora_erp_schema.sql`, `002_nexora_rls_policies.sql`)
- [x] NestJS `/api/v1` backend typecheck, build, and 9/9 Jest security/API/load tests passing
- [x] Flutter `flutter analyze` (0 errors) and 18/18 unit, widget, and offline sync tests passing
- [x] All 6 QA defects (`BUG-001` through `BUG-006`) resolved and regression-tested
- [ ] Populate `backend/.env` with production/staging Supabase, Firebase, Google OAuth, Razorpay, SMTP & Redis credentials
- [ ] Run live E2E verification (Firebase SMS/Email OTP, Google Sheets attendance/marks, Google Drive 25 MB upload, Razorpay Test Mode webhook)
- [ ] Execute OWASP ZAP, MobSF, and Firebase Test Lab matrix
- [ ] Configure release keystore in `nexora_erp_android/android/app/build.gradle.kts` and build signed `app-release.apk` & `app-release.aab`
- [ ] Obtain authorized stakeholder UAT sign-off before production rollout
