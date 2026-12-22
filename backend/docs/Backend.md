# Backend Architecture (`Backend.md`)

The backend is built with **NestJS**, **TypeScript**, **Supabase PostgreSQL**, **Firebase Admin**, **Google Sheets & Drive APIs**, **Razorpay**, **Redis**, and **BullMQ**.

## Modules
- `auth` & `registration`: Identifier resolution (`DENID`, `SIP ID`, `Admin ID`, `username`), Firebase ID token verification, SMS + Email OTP binding, Admin approval workflow, device registration, token revocation.
- `students`, `teachers`, `admin`, `erp`: Role-scoped dashboards, directories, assignments, timetables, examinations, reports, integration health.
- `attendance` & `marks`: Google Sheets primary storage with monthly division spreadsheets and 10-question/30-mark validation.
- `resources`: Authorized Google Drive cloud storage (`NEXORA ERP/` folder tree).
- `payments`: Razorpay order creation, HMAC-SHA256 signature & webhook verification, PDFKit receipt generation, Drive archival, and ledger updates.
- `notifications`: FCM multicast push notifications + Supabase read/unread history.
- `extensions`: Digital Library, Secure Chat, Hostel, Transport, Guardian Access, and non-punitive Attendance Projection Assistant.
