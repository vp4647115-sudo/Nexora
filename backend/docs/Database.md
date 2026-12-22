# Database Schema & ER Diagram (`Database.md`)

Normalized PostgreSQL schema defined in `supabase/migrations/001_nexora_erp_schema.sql` and `002_nexora_rls_policies.sql`.

```mermaid
erDiagram
  users ||--o| student_profiles : has
  users ||--o| teacher_profiles : has
  users ||--o| admin_profiles : has
  users ||--o| registration_requests : submits
  users ||--o{ user_devices : registers
  departments ||--o{ branches : contains
  programmes ||--o{ branches : offers
  academic_years ||--o{ classes : scopes
  branches ||--o{ classes : has
  student_profiles ||--o{ student_enrollments : enrolls
  classes ||--o{ student_enrollments : includes
  student_profiles ||--o{ student_fee_plans : owns
  student_fee_plans ||--o{ fee_installments : splits
  student_profiles ||--o{ payment_orders : creates
  payment_orders ||--o{ payment_transactions : settles
  payment_transactions ||--o| payment_receipts : issues
```
