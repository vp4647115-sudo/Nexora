# NEXORA College ERP — Complete Native Android & Backend Suite

This repository contains the complete, unified **NEXORA ERP** software system:
- **`nexora_erp_android/`**: Native Android application (`com.nexora.erp`) built with Flutter, Dart, Riverpod, GoRouter, Dio, and SQLite.
- **`backend/`**: Production NestJS + TypeScript (`/api/v1`) backend with Supabase PostgreSQL, Firebase Auth & FCM, Google Sheets & Drive APIs, Razorpay payments, and BullMQ automation.
- **`qa/`**: Complete QA test plans, test cases, defect reports, security/performance reports, and release checklist.

## Why the Backend Runs on a Server (Not Inside the APK)
An Android `.apk` runs on students' and teachers' phones. Bundling a Node.js server or database/payment/OAuth secrets inside the APK would expose Supabase service-role keys, Razorpay secrets, and Google Drive credentials to anyone who decompiles the APK. Keeping `backend/` on your server (or Docker) and `nexora_erp_android/` on Android keeps the system secure and production-ready.

## Unified Build & Run
1. Configure `backend/.env` from `backend/.env.example` and apply `backend/supabase/migrations/*.sql` in Supabase.
2. Start the backend:
   ```powershell
   docker compose up -d --build
   ```
   *(Or locally: `cd backend; npm run start:dev`)*
3. Build and test the full suite + Android APK pointing to your backend:
   ```powershell
   .\build-and-run.ps1 -ApiUrl "https://api.your-college.edu"
   ```
   *(For Android Emulator testing against your local PC backend, use `-ApiUrl "http://10.0.2.2:3000"`.)*
