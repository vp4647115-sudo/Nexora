# System Architecture (`Architecture.md`)

```mermaid
flowchart LR
  App[NEXORA Native Flutter Android App] -->|HTTPS + Firebase ID Token| API[NestJS /api/v1 REST API]
  API --> Auth[Firebase Auth & FCM]
  API --> DB[(Supabase PostgreSQL + RLS)]
  API --> Sheets[Google Sheets API - Attendance & Marks]
  API --> Drive[Google Drive API - Private Cloud Storage]
  API --> Rzp[Razorpay Payment Gateway]
  API --> Redis[(Redis + BullMQ Queues)]
```
