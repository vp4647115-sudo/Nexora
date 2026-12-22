# NEXORA College ERP — Production Backend

NestJS + TypeScript REST API (`api/v1`) powering the NEXORA Native Android Application (`com.nexora.erp`).

## Quick Start
1. Copy `.env.example` to `.env` and fill in Supabase, Firebase Admin, SMTP, Google OAuth, Razorpay, and Redis credentials.
2. Apply SQL migrations in `supabase/migrations/001_nexora_erp_schema.sql` and `002_nexora_rls_policies.sql` in your Supabase SQL Editor.
3. Run:
   ```bash
   npm install
   npm run typecheck
   npm test
   npm run start:dev
   ```
4. Open Swagger API docs at `http://localhost:3000/api/docs`.
