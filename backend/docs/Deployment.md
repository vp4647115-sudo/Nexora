# Deployment Guide (`Deployment.md`)

## Docker Deployment
1. Configure `backend/.env` from `.env.example`.
2. Apply `supabase/migrations/001_nexora_erp_schema.sql` and `002_nexora_rls_policies.sql` in Supabase.
3. Run `docker compose up -d --build`.

## Mobile App Connection
Build the Flutter APK pointing to your deployed backend:
```bash
flutter build apk --release --dart-define=NEXORA_API_URL=https://api.your-college.edu
```
